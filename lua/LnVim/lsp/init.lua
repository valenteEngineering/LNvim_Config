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
		"rust_analyzer", -- from rustup (`rustup component add rust-analyzer`), not Mason
	}

	-- Servers that come from somewhere other than Mason (toolchain-matched binaries)
	local not_from_mason = { rust_analyzer = true }
	local mason_servers = vim.tbl_filter(function(s)
		return not not_from_mason[s]
	end, servers)

	-- 4. Setup Mason to DOWNLOAD the servers
	require("mason").setup()
	require("mason-lspconfig").setup({
		ensure_installed = mason_servers,
		-- We enable servers ourselves below; don't auto-enable everything Mason has installed
		-- (e.g. jdtls / kotlin_language_server pulled in by mason-tool-installer).
		automatic_enable = false,
	})

	-- 5. Load the configurations and Enable the servers
	for _, server in ipairs(servers) do
		-- Try to load a custom config file (e.g., lua/LnVim/lsp/config/clangd.lua)
		local has_config, cfg = pcall(require, "LnVim.lsp.config." .. server)

		if has_config and type(cfg) == "table" then
			-- The config file returned a table (e.g. jsonnet_ls.lua): register it
			vim.lsp.config(server, cfg)
		elseif not has_config then
			-- Surface real load errors; a missing file just means "use nvim-lspconfig defaults"
			if type(cfg) == "string" and not cfg:find("module '.-' not found") then
				vim.notify("LSP config for " .. server .. " failed to load:\n" .. cfg, vim.log.levels.ERROR)
			end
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
