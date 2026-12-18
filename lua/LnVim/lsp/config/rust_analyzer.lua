-- ~/.config/nvim/lua/LnVim/lsp/config/rust_analyzer.lua
-- Binary comes from rustup so it always matches the active toolchain.
return {
	cmd = { vim.fn.expand("~/.cargo/bin/rust-analyzer") },
	settings = {
		["rust-analyzer"] = {
			cargo = { allFeatures = true },
			check = { command = "clippy" }, -- clippy diagnostics on save
			procMacro = { enable = true },
			inlayHints = {
				typeHints = { enable = true },
				parameterHints = { enable = true },
				chainingHints = { enable = true },
			},
		},
	},
}
