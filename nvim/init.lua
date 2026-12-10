vim.opt.nu = true
vim.opt.relativenumber = true
vim.opt.tabstop = 4
vim.opt.softtabstop = 4
vim.opt.shiftwidth = 4
vim.opt.expandtab = true
vim.opt.guicursor = ""
vim.opt.clipboard:append("unnamedplus")
vim.o.wrap = false
vim.opt.smartindent = true
vim.opt.scrolloff = 8
vim.opt.updatetime = 50
vim.opt.termguicolors = true
vim.opt.colorcolumn = "80"
vim.opt.signcolumn = "no"
vim.opt.winborder = "rounded"

vim.pack.add({
    { src = 'https://github.com/nvim-treesitter/nvim-treesitter' },
    { src = 'https://github.com/nvim-lua/plenary.nvim' },
    { src = 'https://github.com/nvim-telescope/telescope.nvim' },
    { src = 'https://github.com/folke/tokyonight.nvim' },
    { src = 'https://github.com/kylechui/nvim-surround' },
    { src = 'https://github.com/stevearc/oil.nvim' },
    { src = 'https://github.com/windwp/nvim-autopairs' },
    { src = 'https://github.com/windwp/nvim-ts-autotag' },
    { src = 'https://github.com/theprimeagen/harpoon' },
    { src = 'https://github.com/mbbill/undotree' },
    { src = 'https://github.com/neovim/nvim-lspconfig' },
    { src = 'https://github.com/williamboman/mason.nvim' },
    { src = 'https://github.com/williamboman/mason-lspconfig.nvim' },
    { src = 'https://github.com/hrsh7th/nvim-cmp' },
    { src = 'https://github.com/hrsh7th/cmp-nvim-lsp' },
    { src = 'https://github.com/hrsh7th/cmp-buffer' },
    { src = 'https://github.com/hrsh7th/cmp-path' },
    { src = 'https://github.com/saadparwaiz1/cmp_luasnip' },
    { src = 'https://github.com/L3MON4D3/LuaSnip' },
    { src = 'https://github.com/rafamadriz/friendly-snippets' },
    { src = 'https://github.com/chomosuke/typst-preview.nvim' },
    { src = 'https://github.com/kdheepak/lazygit.nvim' },
    { src = 'https://github.com/vyfor/cord.nvim' },
    { src = 'https://github.com/mfussenegger/nvim-dap' },
    { src = 'https://github.com/theHamsta/nvim-dap-virtual-text' },
    { src = 'https://github.com/nvim-neotest/nvim-nio' },
    { src = 'https://github.com/rcarriga/nvim-dap-ui' },
    { src = 'https://github.com/leoluz/nvim-dap-go' },
    { src = 'https://github.com/esmuellert/codediff.nvim' },
})

vim.g.mapleader =  " "
vim.g.lazygit_floating_window_scaling_factor = 1.0

vim.keymap.set("n", "<leader>pv", function()
    require("oil").open()
end, { desc = "Open parent directory in Oil" })
vim.keymap.set("n", "<leader>/", vim.cmd.nohlsearch)
vim.keymap.set("n", "<leader>sa", "G<S-v>gg", { noremap = true, silent = true })
vim.keymap.set('n', '<C-d>', '<C-d>zz', { noremap = true, silent = true })
vim.keymap.set('n', '<C-u>', '<C-u>zz', { noremap = true, silent = true })
vim.keymap.set('n', 'n', 'nzzzv', { noremap = true, silent = true })
vim.keymap.set('n', 'N', 'Nzzzv', { noremap = true, silent = true })
vim.keymap.set('n', '<leader>o', 'm`o<Esc>``', { noremap = true, silent = true })
vim.keymap.set('n', '<leader>O', 'm`O<Esc>``', { noremap = true, silent = true })
vim.keymap.set('n', '<leader>lg', '<cmd>LazyGit<cr>', { noremap = true, silent = true })

-- Push the whole buffer into the focused NeetCode editor in Zen:
-- copy to the Wayland clipboard, focus Zen, then select-all + paste.
vim.keymap.set("n", "<leader>nc", function()
    -- Prefer the Zen window whose title mentions NeetCode, else any Zen window.
    local ok, clients = pcall(vim.json.decode, vim.fn.system({ "hyprctl", "clients", "-j" }))
    local addr
    for _, c in ipairs(ok and clients or {}) do
        if c.class:lower():find("zen") then
            if c.title:find("NeetCode") then addr = c.address break end
            addr = addr or c.address
        end
    end
    if not addr then
        vim.notify("No Zen window found", vim.log.levels.WARN)
        return
    end

    local text = table.concat(vim.api.nvim_buf_get_lines(0, 0, -1, false), "\n")
    -- stdout/stderr off: wl-copy forks a daemon that would otherwise hold
    -- the pipes open and the exit callback would never fire.
    vim.system({ "wl-copy" }, { stdin = text, stdout = false, stderr = false }, function()
        vim.system({ "sh", "-c", string.format(
            [[hyprctl dispatch 'hl.dsp.focus({ window = "address:%s" })' >/dev/null && sleep 0.15 && wtype -M ctrl a -m ctrl -M ctrl v -m ctrl]],
            addr) })
    end)
end, { desc = "Push buffer to NeetCode" })
