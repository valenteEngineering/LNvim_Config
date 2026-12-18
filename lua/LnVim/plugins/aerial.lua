-- ~/.config/nvim/lua/LnVim/plugins/aerial.lua

require("aerial").setup({
    backends = { "treesitter", "lsp", "markdown", "man" },
    layout = {
        max_width = { 40, 0.2 },
        min_width = 25,
    },
    show_guides = true,
})

vim.keymap.set("n", "<leader>st", "<cmd>AerialToggle!<CR>", { desc = "Symbols: Toggle outline" })
vim.keymap.set("n", "<leader>sf", "<cmd>AerialFocus<CR>", { desc = "Symbols: Focus outline" })
