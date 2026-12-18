-- ~/.config/nvim/lua/LnVim/plugins/conform.lua

local M = {}

require("conform").setup({
	formatters_by_ft = {
		lua = { "stylua" },
		-- Match your pre-commit hooks exactly:
		python = { "reorder-python-imports", "black" },
		jsonnet = { "jsonnetfmt" },
		cpp = { "clang-format" },
		c = { "clang-format" },
		rust = { "rustfmt" },
	},

	-- RECOMMENDED: Disable format_on_save for large codebases
	-- to prevent unwanted massive diffs.
	format_on_save = {
		timeout_ms = 500,
		lsp_fallback = true,
	},
})

-- KEYMAP: Now supports Range Formatting (Visual Mode)
-- Highlighting a few lines and hitting <leader>f will only format those lines.
vim.keymap.set({ "n", "v" }, "<leader>f", function()
	require("conform").format({
		lsp_fallback = true,
		async = false,
		timeout_ms = 1000, -- Black can be slow on huge files
	})
end, { desc = "Format buffer or range" })

return M
