require("codediff").setup({
    diff = {
        layout = "side-by-side", -- press `t` in a diff to toggle inline
    },
})

-- Repo changes (explorer + diff)
vim.keymap.set("n", "<leader>gd", "<cmd>CodeDiff<cr>", { desc = "CodeDiff: repo changes" })
-- Current file vs HEAD
vim.keymap.set("n", "<leader>gf", "<cmd>CodeDiff file HEAD<cr>", { desc = "CodeDiff: file vs HEAD" })
-- Commit history for current file / whole repo
vim.keymap.set("n", "<leader>gh", "<cmd>CodeDiff history %<cr>", { desc = "CodeDiff: file history" })
vim.keymap.set("n", "<leader>gH", "<cmd>CodeDiff history<cr>", { desc = "CodeDiff: repo history" })
