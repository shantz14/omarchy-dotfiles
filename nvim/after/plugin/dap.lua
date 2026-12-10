local dap = require('dap')
local dapui = require('dapui')

local mason_bin = vim.fn.stdpath('data') .. '/mason/bin/'
local function adapter_bin(name)
  local path = mason_bin .. name
  return vim.fn.executable(path) == 1 and path or name
end

-- UI -------------------------------------------------------------------------

dapui.setup()
require('nvim-dap-virtual-text').setup({})

dap.listeners.before.attach.dapui_config = function() dapui.open() end
dap.listeners.before.launch.dapui_config = function() dapui.open() end
dap.listeners.before.event_terminated.dapui_config = function() dapui.close() end
dap.listeners.before.event_exited.dapui_config = function() dapui.close() end

-- signcolumn is off, so mark breakpoints and the current line by colouring
-- the line number / line instead of using sign text.
local function set_highlights()
  vim.api.nvim_set_hl(0, 'DapBreakpointNr', { link = 'DiagnosticError' })
  vim.api.nvim_set_hl(0, 'DapBreakpointConditionNr', { link = 'DiagnosticWarn' })
  vim.api.nvim_set_hl(0, 'DapBreakpointRejectedNr', { link = 'Comment' })
  vim.api.nvim_set_hl(0, 'DapStoppedNr', { link = 'DiagnosticOk' })
  vim.api.nvim_set_hl(0, 'DapStoppedLine', { link = 'Visual' })
end
set_highlights()
vim.api.nvim_create_autocmd('ColorScheme', {
  group = vim.api.nvim_create_augroup('user_dap_hl', { clear = true }),
  callback = set_highlights,
})

vim.fn.sign_define('DapBreakpoint', { text = '', numhl = 'DapBreakpointNr' })
vim.fn.sign_define('DapBreakpointCondition', { text = '', numhl = 'DapBreakpointConditionNr' })
vim.fn.sign_define('DapLogPoint', { text = '', numhl = 'DapBreakpointConditionNr' })
vim.fn.sign_define('DapBreakpointRejected', { text = '', numhl = 'DapBreakpointRejectedNr' })
vim.fn.sign_define('DapStopped', { text = '', numhl = 'DapStoppedNr', linehl = 'DapStoppedLine' })

-- Go -------------------------------------------------------------------------

require('dap-go').setup({
  delve = { path = adapter_bin('dlv') },
})

-- Rust -----------------------------------------------------------------------

dap.adapters.codelldb = {
  type = 'server',
  port = '${port}',
  executable = {
    command = adapter_bin('codelldb'),
    args = { '--port', '${port}' },
  },
}

-- Build with cargo and return the executable to debug. If the build produces
-- more than one (several bins, or several test binaries), ask which.
local function cargo_executable(cargo_args, want_tests)
  local root = vim.fs.root(0, 'Cargo.toml')
  if not root then
    vim.notify('dap: no Cargo.toml found', vim.log.levels.ERROR)
    return dap.ABORT
  end

  local cmd = vim.list_extend({ 'cargo' }, cargo_args)
  table.insert(cmd, '--message-format=json')
  vim.notify('dap: ' .. table.concat(cmd, ' '))
  vim.cmd.redraw()
  local result = vim.system(cmd, { cwd = root, text = true }):wait()
  if result.code ~= 0 then
    vim.notify('dap: cargo build failed\n' .. (result.stderr or ''), vim.log.levels.ERROR)
    return dap.ABORT
  end

  local executables = {}
  for line in vim.gsplit(result.stdout or '', '\n', { trimempty = true }) do
    local ok, msg = pcall(vim.json.decode, line)
    if ok and type(msg) == 'table' and msg.reason == 'compiler-artifact'
        and type(msg.executable) == 'string'
        and (msg.profile and msg.profile.test or false) == want_tests then
      table.insert(executables, msg.executable)
    end
  end

  if #executables == 0 then
    vim.notify('dap: cargo produced no executable', vim.log.levels.ERROR)
    return dap.ABORT
  elseif #executables == 1 then
    return executables[1]
  end
  return require('dap.ui').pick_one(executables, 'Debug which binary? ', function(path)
    return vim.fn.fnamemodify(path, ':t')
  end) or dap.ABORT
end

local function prompt_args()
  local input = vim.fn.input('Args: ')
  return input == '' and {} or vim.split(input, '%s+', { trimempty = true })
end

dap.configurations.rust = {
  {
    name = 'Debug binary',
    type = 'codelldb',
    request = 'launch',
    program = function() return cargo_executable({ 'build' }, false) end,
    cwd = '${workspaceFolder}',
    sourceLanguages = { 'rust' },
  },
  {
    name = 'Debug binary (with args)',
    type = 'codelldb',
    request = 'launch',
    program = function() return cargo_executable({ 'build' }, false) end,
    args = prompt_args,
    cwd = '${workspaceFolder}',
    sourceLanguages = { 'rust' },
  },
  {
    name = 'Debug tests',
    type = 'codelldb',
    request = 'launch',
    program = function() return cargo_executable({ 'test', '--no-run' }, true) end,
    args = function()
      local filter = vim.fn.input('Test filter (empty for all): ')
      return filter == '' and {} or { filter }
    end,
    cwd = '${workspaceFolder}',
    sourceLanguages = { 'rust' },
  },
}

-- Keymaps --------------------------------------------------------------------

local map = function(lhs, rhs, desc)
  vim.keymap.set('n', lhs, rhs, { desc = 'DAP: ' .. desc })
end

map('<leader>db', dap.toggle_breakpoint, 'toggle breakpoint')
map('<leader>dB', function()
  dap.set_breakpoint(vim.fn.input('Breakpoint condition: '))
end, 'conditional breakpoint')
map('<leader>dc', dap.continue, 'start / continue')
map('<leader>dC', dap.run_to_cursor, 'run to cursor')
map('<leader>do', dap.step_over, 'step over')
map('<leader>di', dap.step_into, 'step into')
map('<leader>dO', dap.step_out, 'step out')
map('<leader>dl', dap.run_last, 'run last')
map('<leader>dq', dap.terminate, 'terminate')
map('<leader>du', dapui.toggle, 'toggle UI')
map('<leader>dk', function() dapui.eval(nil, { enter = true }) end, 'eval under cursor')
map('<leader>dt', function()
  if vim.bo.filetype == 'go' then
    require('dap-go').debug_test()
  else
    vim.notify('dap: nearest-test debugging is Go only; use <leader>dc and pick "Debug tests"')
  end
end, 'debug nearest test (Go)')

map('<F5>', dap.continue, 'start / continue')
map('<F10>', dap.step_over, 'step over')
map('<F11>', dap.step_into, 'step into')
map('<F12>', dap.step_out, 'step out')
