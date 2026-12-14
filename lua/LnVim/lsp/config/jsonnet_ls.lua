-- This table is what vim.lsp.config("jsonnet_ls", ...) will use
return {
	filetypes = { "jsonnet" }, -- .libsonnet files already get filetype "jsonnet"
	root_markers = { ".git", "jsonnetfile.json" },
	settings = {
		ext_vars = {},
		-- If your project has a 'vendor' folder or custom libs,
		-- you can add them to the search path here:
		-- jpath = { "./vendor", "./lib" },
	},
}
