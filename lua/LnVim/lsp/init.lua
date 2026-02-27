local M = {}

function M.setup()
	-- 1. Load your keymaps and auto-complete capabilities
	local on_attach = require("LnVim.lsp.attach").on_attach
	local capabilities = require("LnVim.lsp.capabilities")

	-- 2. Set Global Defaults using the Native API
	-- The '*' config applies to ALL LSPs. This removes the need to pass
	-- on_attach/capabilities to every single server file.
	vim.lsp.config("*", {
		root_markers = { ".git" }, -- Fallback root marker
		capabilities = capabilities,
		on_attach = on_attach,
	})

	-- 3. Define the list of servers you want
	local servers = {
		"clangd",
		-- "jdtls", -- Commented out as requested
		"lua_ls",
		"pyright",
		"jsonnet_ls",
	}

	-- 4. Setup Mason to DOWNLOAD the servers
	require("mason").setup()
	require("mason-lspconfig").setup({
		ensure_installed = servers,
		automatic_installation = true,
	})

	-- 5. Load the configurations and Enable the servers
	for _, server in ipairs(servers) do
		-- Try to load a custom config file (e.g., lua/LnVim/lsp/config/clangd.lua)
		local has_config, _ = pcall(require, "LnVim.lsp.config." .. server)

		-- If no custom config exists, we create a basic one so `enable` works
		if not has_config then
			vim.lsp.config(server, {})
		end

		-- ENABLE the server. This is the 0.11+ way.
		-- It checks if the current buffer matches the filetypes/root_markers
		-- defined in the config and starts the LSP.
		vim.lsp.enable(server)
	end

	local function goto_definition_other_window()
		local wins = vim.api.nvim_tabpage_list_wins(0)
		if #wins > 1 then
			-- Jump to the previous window
			vim.cmd("wincmd p")
			vim.lsp.buf.definition()
		else
			-- Only one window? Create a vertical split
			vim.cmd("vsplit")
			vim.lsp.buf.definition()
		end
	end

	-- Map it to your leader key
	vim.keymap.set("n", "<leader>gd", goto_definition_other_window, { desc = "Goto Definition (Other Window)" })
end

return M
