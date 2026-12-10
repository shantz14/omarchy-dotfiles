local telescope = require('telescope')
local builtin = require('telescope.builtin')
local actions = require('telescope.actions')

local nav = {
	['<C-j>'] = actions.move_selection_next,
	['<C-k>'] = actions.move_selection_previous,
	['<C-y>'] = actions.select_default,
}

telescope.setup({
	defaults = {
		mappings = { i = nav, n = nav },
	},
})

-- picker name -> list of keys bound to it (shown in the <leader>pp picker)
local bound = {}

local function map(lhs, picker, desc, rhs)
	bound[picker] = bound[picker] or {}
	table.insert(bound[picker], lhs)
	vim.keymap.set('n', lhs, rhs or builtin[picker], { desc = 'Telescope: ' .. desc })
end

-- Picker of pickers: every builtin + extension, with its keybind if it has one
local function all_pickers()
	local pickers = require('telescope.pickers')
	local finders = require('telescope.finders')
	local conf = require('telescope.config').values
	local entry_display = require('telescope.pickers.entry_display')
	local action_state = require('telescope.actions.state')

	local items = {}
	for name, fn in pairs(builtin) do
		if type(fn) == 'function' and not name:match('^_') then
			table.insert(items, { name = name, run = fn })
		end
	end
	for ext, ext_pickers in pairs(telescope.extensions) do
		for name, fn in pairs(ext_pickers) do
			if type(fn) == 'function' and not name:match('^_') then
				table.insert(items, { name = ext .. '.' .. name, run = fn })
			end
		end
	end
	for _, item in ipairs(items) do
		item.keys = bound[item.name] and table.concat(bound[item.name], ', ') or ''
	end
	-- bound pickers first, then alphabetical
	table.sort(items, function(a, b)
		if (a.keys ~= '') ~= (b.keys ~= '') then return a.keys ~= '' end
		return a.name < b.name
	end)

	local displayer = entry_display.create({
		separator = ' ',
		items = { { width = 36 }, { remaining = true } },
	})

	pickers.new({}, {
		prompt_title = 'Pickers',
		finder = finders.new_table({
			results = items,
			entry_maker = function(item)
				return {
					value = item,
					ordinal = item.name .. ' ' .. item.keys,
					display = function(e)
						return displayer({ e.value.name, { e.value.keys, 'TelescopeResultsComment' } })
					end,
				}
			end,
		}),
		sorter = conf.generic_sorter({}),
		attach_mappings = function(prompt_bufnr)
			actions.select_default:replace(function()
				local entry = action_state.get_selected_entry()
				actions.close(prompt_bufnr)
				if entry then vim.schedule(entry.value.run) end
			end)
			return true
		end,
	}):find()
end

map('<leader>pp', 'all_pickers', 'all pickers', all_pickers)

-- Files
map('<leader>pf', 'find_files', 'find files')
map('<C-p>', 'git_files', 'git files')

-- Search
map('<leader>ps', 'grep_string', 'grep (prompted)', function()
	builtin.grep_string({ search = vim.fn.input("Grep > ") });
end)
map('<leader>pg', 'live_grep', 'live grep')
map('<leader>pw', 'grep_string', 'grep word under cursor')
map('<leader>p/', 'current_buffer_fuzzy_find', 'fuzzy find in buffer')
map('<leader>pR', 'resume', 'resume last picker')

-- Vim state
map('<leader>pb', 'buffers', 'buffers')
map('<leader>po', 'oldfiles', 'recent files')
map('<leader>ph', 'help_tags', 'help tags')
map('<leader>pk', 'keymaps', 'keymaps')
map('<leader>pc', 'commands', 'commands')
map('<leader>p:', 'command_history', 'command history')
map('<leader>pm', 'marks', 'marks')
map('<leader>p"', 'registers', 'registers')
map('<leader>pq', 'quickfix', 'quickfix list')
map('<leader>pj', 'jumplist', 'jumplist')

-- LSP / diagnostics
map('<leader>pd', 'diagnostics', 'diagnostics')
map('<leader>pt', 'lsp_document_symbols', 'document symbols')
map('<leader>pT', 'lsp_dynamic_workspace_symbols', 'workspace symbols')
map('<leader>pr', 'lsp_references', 'references')

-- Git
map('<leader>pG', 'git_status', 'git status')
map('<leader>pB', 'git_branches', 'git branches')
-- Pick a commit -> open the current file as it was at that commit in a vsplit
-- (read-only scratch buffer; never touches your checkout)
map('<leader>pC', 'git_commits', 'git commits (view file at commit)', function()
	local path = vim.api.nvim_buf_get_name(0)
	local ft = vim.bo.filetype
	local action_state = require('telescope.actions.state')

	builtin.git_commits({
		attach_mappings = function(prompt_bufnr)
			actions.select_default:replace(function()
				local entry = action_state.get_selected_entry()
				actions.close(prompt_bufnr)
				if not entry then return end
				if path == '' then
					vim.notify('No file in current buffer', vim.log.levels.WARN)
					return
				end

				local hash = entry.value
				local dir, file = vim.fn.fnamemodify(path, ':h'), vim.fn.fnamemodify(path, ':t')
				local out = vim.system({ 'git', '-C', dir, 'show', hash .. ':./' .. file }, { text = true }):wait()
				if out.code ~= 0 then
					vim.notify(file .. ' does not exist at ' .. hash:sub(1, 7), vim.log.levels.WARN)
					return
				end

				vim.cmd('rightbelow vsplit')
				local buf = vim.api.nvim_create_buf(false, true)
				vim.api.nvim_win_set_buf(0, buf)
				local lines = vim.split(out.stdout, '\n', { plain = true })
				if lines[#lines] == '' then table.remove(lines) end
				vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
				vim.api.nvim_buf_set_name(buf, file .. ' @ ' .. hash:sub(1, 7))
				vim.bo[buf].bufhidden = 'wipe'
				vim.bo[buf].modifiable = false
				vim.bo[buf].filetype = ft
			end)
			return true
		end,
	})
end)
