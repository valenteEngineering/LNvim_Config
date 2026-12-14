-- ~/.config/nvim/lua/LnVim/lsp/config/jdtls.lua
-- Native Neovim 0.11+ LSP config. Loaded by lsp/init.lua when "jdtls" is in the servers list.
-- Requires a JDK on PATH (Homebrew: /opt/homebrew/opt/openjdk/bin) and the Mason "jdtls" package.

local os_name = vim.uv.os_uname().sysname
local mason_jdtls = vim.fn.stdpath("data") .. "/mason/packages/jdtls"
local project_name = vim.fn.fnamemodify(vim.fn.getcwd(), ":p:h:t")

-- Per-project workspace directory
local data_dir
if os_name == "Darwin" then
	data_dir = vim.fn.stdpath("cache") .. "/jdtls-workspace/" .. project_name
else
	data_dir = vim.fn.stdpath("data") .. "/jdtls/" .. project_name
end

local config_dir = mason_jdtls
	.. "/config_"
	.. (os_name == "Linux" and "linux" or (os_name == "Darwin" and "mac" or "win"))

vim.lsp.config("jdtls", {
	cmd = {
		"java",
		"-Declipse.application=org.eclipse.jdt.ls.core.id1",
		"-Dosgi.bundles.defaultStartLevel=4",
		"-Declipse.product=org.eclipse.jdt.ls.core.product",
		"-Dlog.protocol=true",
		"-Dlog.level=ALL",
		"-Xms1g",
		"--add-modules=ALL-SYSTEM",
		"--add-opens",
		"java.base/java.util=ALL-UNNAMED",
		"--add-opens",
		"java.base/java.lang=ALL-UNNAMED",
		"-jar",
		vim.fn.glob(mason_jdtls .. "/plugins/org.eclipse.equinox.launcher_*.jar"),
		"-configuration",
		config_dir,
		"-data",
		data_dir,
	},
	filetypes = { "java", "kotlin", "gradle" },
	root_markers = { "gradlew", "mvnw", ".git" },
	init_options = { bundles = {} },
})

-- kotlin_language_server: nvim-lspconfig defaults are fine. Add "kotlin_language_server"
-- to the servers list in lsp/init.lua to enable it.
vim.lsp.config("kotlin_language_server", {})
