-- ~/.config/nvim/lua/LnVim/lazy.lua

-- This is the bootstrap script for lazy.nvim.
-- It will automatically install lazy.nvim if it's not already present.
local lazypath = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"
if not vim.loop.fs_stat(lazypath) then
	vim.fn.system({
		"git",
		"clone",
		"--filter=blob:none",
		"https://github.com/folke/lazy.nvim.git",
		"--branch=stable", -- Use the stable branch for reliability
		lazypath,
	})
end
vim.opt.rtp:prepend(lazypath)

-- This is the main setup call for lazy.nvim.
require("lazy").setup({

	-- TELESCOPE, fuzzy finding for files + more
	{
		"nvim-telescope/telescope.nvim",
		dependencies = {
			"nvim-lua/plenary.nvim",
			"nvim-telescope/telescope-ui-select.nvim",
			"nvim-tree/nvim-tree.lua",
			"ahmedkhalf/project.nvim",
		},
		config = function()
			require("telescope").load_extension("projects")
			require("LnVim.plugins.telescope")
		end,
	},

	-- TreeSitter
	{
		"nvim-treesitter/nvim-treesitter",
		build = ":TSUpdate",
		lazy = false, -- plugin does not support lazy loading
		config = function()
			-- Optional: only needed if you want a custom install dir
			require("nvim-treesitter").setup({})

			-- Install parsers
			require("nvim-treesitter").install({
				"lua",
				"python",
				"json",
				"bash",
				"markdown",
				"markdown_inline",
			})

			-- Enable features per filetype
			vim.api.nvim_create_autocmd("FileType", {
				pattern = { "lua", "python", "json", "bash", "markdown" },
				callback = function()
					vim.treesitter.start() -- highlighting
					vim.bo.indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()" -- indentation
				end,
			})
		end,
	},

	{
		"nvim-treesitter/nvim-treesitter-textobjects",
		branch = "main",
		dependencies = { "nvim-treesitter/nvim-treesitter" },
		config = function()
			require("nvim-treesitter-textobjects").setup({
				select = {
					lookahead = true, -- jump forward to textobj if not on one
					selection_modes = {
						["@function.outer"] = "V", -- linewise for full function
						["@function.inner"] = "V",
						["@class.outer"] = "V",
						["@class.inner"] = "V",
					},
					include_surrounding_whitespace = false,
				},
			})

			local select = require("nvim-treesitter-textobjects.select")

			-- vif / dif / cif  →  inside function body
			vim.keymap.set({ "x", "o" }, "if", function()
				select.select_textobject("@function.inner", "textobjects")
			end, { desc = "TreeSitter: inner function" })

			-- vaf / daf / caf  →  whole function including signature
			vim.keymap.set({ "x", "o" }, "af", function()
				select.select_textobject("@function.outer", "textobjects")
			end, { desc = "TreeSitter: outer function" })

			-- vic / dic / cic  →  inside class body
			vim.keymap.set({ "x", "o" }, "ic", function()
				select.select_textobject("@class.inner", "textobjects")
			end, { desc = "TreeSitter: inner class" })

			-- vac / dac / cac  →  whole class
			vim.keymap.set({ "x", "o" }, "ac", function()
				select.select_textobject("@class.outer", "textobjects")
			end, { desc = "TreeSitter: outer class" })
		end,
	},

	-- Manager for ssh
	{
		"epheien/conn-manager.nvim",
		cmd = "ConnManager",
		config = function()
			require("conn-manager").setup({
				config_file = vim.fs.joinpath(vim.fn.stdpath("config") --[[@as string]], "conn-manager.json"),
				window_config = {
					width = 36,
					split = "left",
					vertical = true,
					win = -1,
				},
				on_window_open = function(win)
					vim.api.nvim_set_option_value("fillchars", vim.o.fillchars .. ",eob: ", { win = win })
				end,
			})
		end,
	},

	-- Huez Theme Manager - todo!
	{
		"scottmckendry/cyberdream.nvim",
		lazy = false,
		priority = 1000,
		config = function()
			require("cyberdream").setup({
				-- optional configuration
				transparent = false,
				italic_comments = true,
				hide_fillchars = true,
				borderless_telescope = true,
			})
		end,
	},

	{
		"vague2k/huez.nvim",
		-- if you want registry related features, uncomment this
		import = "huez-manager.import",
		branch = "stable",
		lazy = false,
		priority = 1000,
		config = function()
			require("LnVim.plugins.huez")
		end,
	},

	-- Harpoon
	{
		"ThePrimeagen/harpoon",
		branch = "harpoon2",
		dependencies = {
			"nvim-lua/plenary.nvim",
			"nvim-telescope/telescope.nvim",
		},
		config = function()
			require("LnVim.plugins.harpoon")
		end,
	},

	-- UndoTree
	{
		"mbbill/undotree",
		event = "VeryLazy",
		config = function()
			require("LnVim.plugins.undotree")
		end,
	},

	--NVimTRee for File Traversal
	{
		"nvim-tree/nvim-tree.lua",
		version = "*",
		lazy = false,
		dependencies = {
			"nvim-tree/nvim-web-devicons",
		},
		config = function()
			require("LnVim.plugins.nvimtree")
		end,
		hijack_directories = {
			enable = false,
		},
	},

	-- LSP Support
	-- NOTE: We have broken this into three separate plugin definitions
	-- to ensure they load and configure in the correct order.

	-- 1. MASON: Manages our LSPs, DAP, Linters, etc.
	--	{
	--		"williamboman/mason.nvim",
	--		config = function()
	--			require("mason").setup({
	--		end,
	--	},

	-- 1. MASON: Manages our LSPs, DAP, Linters, etc.
	{
		"williamboman/mason.nvim",
		dependencies = {
			"WhoIsSethDaniel/mason-tool-installer.nvim",
		},
		config = function()
			require("mason").setup() -- Standard setup

			require("mason-tool-installer").setup({
				ensure_installed = {
					-- Python Tools
					"pyright",
					"ruff",
					"debugpy",
					"black",
					"reorder-python-imports",

					-- jsonnet
					"jsonnet-language-server", -- The LSP for go-to-definition
					"jsonnetfmt", -- The formatter

					-- Lua Tools
					"lua_ls",
					"stylua",

					-- C/C++ Tools
					"clangd",
					"clang-format",

					-- Android/Java
					"kotlin-language-server",
					"jdtls",
					"java-debug-adapter",
					"java-test",
				},
			})
		end,
	},

	-- 2. MASON-LSPCONFIG: The bridge between Mason and lspconfig.
	{
		"williamboman/mason-lspconfig.nvim",
		lazy = false,
		dependencies = { "williamboman/mason.nvim", "neovim/nvim-lspconfig" },
		config = function()
			require("LnVim.lsp").setup() -- This calls your lsp/init.lua file
		end,
	},

	-- 3. NVIM-LSPCONFIG: The core LSP configuration library.
	{
		"neovim/nvim-lspconfig",
	},

	-- LINTING
	{
		"mfussenegger/nvim-lint",
		event = "VeryLazy", -- Load it when needed
		config = function()
			-- We will create this file in the next step
			require("LnVim.lsp.lint")
		end,
	},

	-- FORMATTING
	{
		"stevearc/conform.nvim",
		event = "VeryLazy", -- Load it when needed
		config = function()
			-- We will create this file in the next step
			require("LnVim.lsp.conform")
		end,
	},

	-- Which key to view option after hitting leader key
	{
		"folke/which-key.nvim",
		event = "VeryLazy",
		config = function()
			require("LnVim.plugins.whichkey")
		end,
	},

	-- Window Split Manager, auto resize
	{
		"anuvyklack/windows.nvim",
		dependencies = {
			"anuvyklack/middleclass",
			"anuvyklack/animation.nvim",
		},
		keys = {
			{
				"<C-w>v",
				function()
					-- Load windows.nvim if not already loaded
					require("lazy").load({ plugins = { "windows.nvim" } })
					-- Perform the original split
					vim.cmd("wincmd v")
				end,
				desc = "Vertical Split (with windows.nvim)",
			},
			{
				"<C-w>s",
				function()
					require("lazy").load({ plugins = { "windows.nvim" } })
					vim.cmd("wincmd s")
				end,
				desc = "Horizontal Split (with windows.nvim)",
			},
		},
		config = function()
			require("LnVim.plugins.windows")
		end,
	},

	-- Window picker for fast changing
	{
		"s1n7ax/nvim-window-picker",
		name = "window-picker",
		version = "2.*",
		-- Use 'keys' to lazy-load the plugin on the first keypress.
		keys = {
			{
				"<leader>p",
				function()
					-- This function calls the specific picker from our config file.
					require("LnVim.plugins.windowpicker").pick_window_with_big_letter()
				end,
				desc = "Window Picker: Pick window",
			},
		},
		-- The config function runs after the plugin is loaded (triggered by the keypress).
		config = function()
			require("LnVim.plugins.windowpicker")
		end,
	},

	-- LazyGit Intigration
	{
		"kdheepak/lazygit.nvim",
		lazy = true,
		cmd = {
			"LazyGit",
			"LazyGitConfig",
			"LazyGitCurrentFile",
			"LazyGitFilter",
			"LazyGitFilterCurrentFile",
		},
		dependencies = {
			"nvim-lua/plenary.nvim",
		},
		-- Need to move keymap here as this will lazyload the plugin when called
		keys = {
			{ "<leader>gg", "<cmd>LazyGit<CR>", desc = "LazyGit: Open" },
		},
	},

	-- status line plugin to make it look better
	{
		"nvim-lualine/lualine.nvim",
		dependencies = { "nvim-tree/nvim-web-devicons" },
		config = function()
			require("LnVim.plugins.lualine")
		end,
	},

	-- Terminal Layout Tool toggleterm
	{
		"akinsho/toggleterm.nvim",
		version = "*",
		config = function()
			require("LnVim.plugins.toggleterm")
		end,
	},

	-- Terminal manager
	{
		"ryanmsnyder/toggleterm-manager.nvim",
		dependencies = {
			"akinsho/nvim-toggleterm.lua",
			"nvim-telescope/telescope.nvim",
			"nvim-lua/plenary.nvim", -- only needed because it's a dependency of telescope
		},
		config = true,
	},

	-- SSHFS Manager
	{
		"nosduco/remote-sshfs.nvim",
		dependencies = { "nvim-telescope/telescope.nvim", "nvim-lua/plenary.nvim" },
		config = function()
			require("LnVim.plugins.sshfs")
		end,
	},

	-- Session manager
	{
		"Shatur/neovim-session-manager",
		dependencies = { "nvim-lua/plenary.nvim" },
		config = function()
			require("LnVim.plugins.sessionmanager")
		end,
	},

	-- Project manager
	{
		"ahmedkhalf/project.nvim",
		config = function()
			require("LnVim.plugins.project").setup()
		end,
	},

	-- Used to auto do things when entering projcet folder (setup venv)
	{
		"nvim-treesitter/nvim-treesitter-context",
		dependencies = {
			{
				"direnv/direnv.vim",
				-- Or if you prefer the Lua version:
				-- "https://github.com/piersolenski/direnv.nvim"
			},
		},
		config = function()
			-- No real config needed for direnv.vim, it works out of the box
		end,
	},

	-- Markdown Terminal viewer
	{
		"ellisonleao/glow.nvim",
		config = true,
		cmd = "Glow",
	},

	-- Markdown web viewer
	-- in your plugins.lua or similar file
	{
		"iamcco/markdown-preview.nvim",
		cmd = { "MarkdownPreviewToggle", "MarkdownPreview", "MarkdownPreviewStop" },
		build = "cd app && npm install",
		init = function()
			vim.g.mkdp_filetypes = { "markdown" }
		end,
		ft = { "markdown" },
	},

	-- Autocompletion (blink.cmp)
	{
		"saghen/blink.cmp",
		dependencies = {
			"rafamadriz/friendly-snippets",
			"supermaven-inc/supermaven-nvim", -- add this
		},
		version = "*",
		opts = {
			keymap = { preset = "super-tab" },
			appearance = {
				use_nvim_cmp_as_default = true,
				nerd_font_variant = "mono",
			},
			completion = {
				ghost_text = { enabled = false },
				documentation = { auto_show = true, window = { border = "single" } },
				menu = { border = "single" },
			},
			signature = { enabled = true },
			sources = {
				default = { "lsp", "path", "snippets", "buffer", "supermaven" },
				providers = {
					supermaven = {
						name = "supermaven",
						module = "blink.compat.source",
						score_offset = 100, -- prioritize it at the top
					},
				},
			},
		},
		opts_extend = { "sources.default" },
	},

	{
		"saghen/blink.compat",
		version = "*",
		lazy = true,
		opts = {},
	},

	-- Python Debug
	{
		import = "LnVim.plugins.dap",
	},

	-- lazyDocker
	{
		"mgierada/lazydocker.nvim",
		dependencies = { "akinsho/toggleterm.nvim" },
		config = function()
			-- You can leave this empty or add specific logic
			require("lazydocker").setup({})
		end,
		keys = {
			{ "<leader>ld", "<cmd>Lazydocker<CR>", desc = "Docker: Dashboard (Lazydocker)" },
		},
	},

	-- 1. The Kernel Runner
	{
		import = "LnVim.plugins.molten",
	},

	-- 2. Markdown/IPYNB conversion
	{
		"GCBallesteros/jupytext.nvim",
		config = true,
	},

	-- 3. LSP support for code cells
	{
		"quarto-dev/quarto-nvim",
		dependencies = {
			"jmbuhr/otter.nvim",
			"nvim-treesitter/nvim-treesitter",
		},
		opts = {
			lspFeatures = {
				languages = { "python" },
				chunks = "all",
				diagnostics = { enabled = true },
				completion = { enabled = true },
			},
		},
	},

	-- 4. Image Rendering (Requires ImageMagick)
	{
		"3rd/image.nvim",
		-- We disable the automated rocks installation because it's failing
		build = false,
		opts = {
			backend = "kitty", -- or "ueberzug" / "wezterm"
			integrations = {
				markdown = {
					enabled = true,
					clear_in_insert_mode = false,
					download_remote_images = true,
					only_render_image_at_cursor = false,
					filetypes = { "markdown", "vimwiki", "quarto" }, -- Add quarto here
				},
			},
			max_width = 100,
			max_height = 1000,
			max_height_window_percentage = math.huge,
			window_overlap_clear_enabled = true,
			window_overlap_clear_ft_ignore = { "cmp_menu", "cmp_docs", "" },
		},
	},

	-- Gutter marker indicator
	{
		"kshenoy/vim-signature",
		event = "VeryLazy",
		init = function()
			-- REQUIRED: ensure sign column is visible
			vim.opt.signcolumn = "yes:2"

			-- Enable signature
			vim.g.SignatureEnabledAtStartup = 1

			-- Highlight marks dynamically
			vim.g.SignatureMarkTextHLDynamic = 1

			-- Mark symbols (Nerd Font recommended)
			vim.g.SignatureMarkText = "󰧞"
			vim.g.SignatureMarkerText = "󰧞"
		end,
	},

	-- Supermaven for ai Autocompletion
	{
		"supermaven-inc/supermaven-nvim",
		lazy = false,
		config = function()
			require("supermaven-nvim").setup({
				keymaps = {
					accept_suggestion = "<Tab>",
					clear_suggestion = "<C-]>",
					accept_word = "<C-j>",
				},
				ignore_filetypes = { "TelescopePrompt" },
				color = {
					suggestion_color = "#888888",
					cterm = 244,
				},
				disable_inline_completion = false, -- keep ghost text on
			})
		end,
	},

	-- Claude Code
	-- Snacks.nvim (required by claudecode.nvim)
	{
		"folke/snacks.nvim",
		lazy = false,
		opts = {},
	},

	-- Claude Code integration
	{
		"coder/claudecode.nvim",
		dependencies = { "folke/snacks.nvim" },
		config = true,
		keys = {
			{ "<leader>a", nil, desc = "AI/Claude Code" },
			{ "<leader>ac", "<cmd>ClaudeCode<cr>", desc = "Toggle Claude" },
			{ "<leader>af", "<cmd>ClaudeCodeFocus<cr>", desc = "Focus Claude" },
			{ "<leader>ar", "<cmd>ClaudeCode --resume<cr>", desc = "Resume Claude" },
			{ "<leader>aC", "<cmd>ClaudeCode --continue<cr>", desc = "Continue Claude" },
			{ "<leader>ab", "<cmd>ClaudeCodeAdd %<cr>", desc = "Add current buffer" },
			{ "<leader>as", "<cmd>ClaudeCodeSend<cr>", mode = "v", desc = "Send to Claude" },
			{
				"<leader>as",
				"<cmd>ClaudeCodeTreeAdd<cr>",
				desc = "Add file",
				ft = { "NvimTree", "neo-tree", "oil", "minifiles", "netrw" },
			},
			{ "<leader>aa", "<cmd>ClaudeCodeDiffAccept<cr>", desc = "Accept diff" },
			{ "<leader>ad", "<cmd>ClaudeCodeDiffDeny<cr>", desc = "Deny diff" },
		},
	},

	-- Peek: live markdown + mermaid preview
	{
		"toppair/peek.nvim",
		event = { "VeryLazy" },
		build = "deno task --quiet build:fast",
		config = function()
			require("peek").setup({
				auto_load = true,
				close_on_bdelete = true,
				syntax = true,
				theme = "dark",
				update_on_change = true,
				app = "browser",
				filetype = { "markdown", "mermaid" },
			})
			vim.api.nvim_create_user_command("PeekOpen", require("peek").open, {})
			vim.api.nvim_create_user_command("PeekClose", require("peek").close, {})

			-- Render standalone .mmd files to PNG via mmdc + image.nvim
			vim.api.nvim_create_user_command("MermaidPreview", function()
				local file = vim.fn.expand("%:p")
				if not file:match("%.mmd$") then
					vim.notify("Not a .mmd file", vim.log.levels.WARN)
					return
				end
				local out = "/tmp/mermaid_preview.png"
				local dir = vim.fn.fnamemodify(file, ":h")
				local pconf = vim.fn.findfile("puppeteer-config.json", dir .. ";")
				local pflag = pconf ~= "" and (" -p " .. vim.fn.shellescape(pconf)) or ""
				local cmd =
					string.format("mmdc -i %s -o %s -t dark -b transparent%s", vim.fn.shellescape(file), out, pflag)
				local result = vim.fn.system(cmd)
				if vim.v.shell_error ~= 0 then
					vim.notify("mmdc failed: " .. result, vim.log.levels.ERROR)
					return
				end
				vim.schedule(function()
					vim.cmd("vsplit " .. out)
					vim.notify("Mermaid rendered to " .. out)
				end)
			end, { desc = "Render .mmd to PNG and preview via image.nvim" })
		end,
	},

	-- GitSigns: add git blame to the gutter
	{
		"lewis6991/gitsigns.nvim",
		event = { "BufReadPre", "BufNewFile" },
		opts = {
			signcolumn = true,
			current_line_blame = false,
			current_line_blame_opts = {
				virt_text = true,
				virt_text_pos = "eol",
				delay = 300,
				ignore_whitespace = false,
			},
			current_line_blame_formatter = function(name, blame_info)
				if blame_info.author == "Not Committed Yet" then
					return { { " uncommitted ", "GitSignsCurrentLineBlame" } }
				end
				local author = blame_info.author or ""
				local parts = vim.split(author, "%s+")
				local short
				if #parts >= 2 then
					short = parts[1] .. " " .. parts[#parts]:sub(1, 1) .. "."
				else
					short = parts[1] or ""
				end
				return { { " " .. short .. " ", "GitSignsCurrentLineBlame" } }
			end,
		},
		keys = {
			{
				"<leader>gb",
				function()
					require("gitsigns").toggle_current_line_blame()
				end,
				desc = "Toggle git blame (gutter)",
			},
		},
	},
})
