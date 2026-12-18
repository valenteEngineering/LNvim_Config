-- ~/.config/nvim/lua/LnVim/lazy.lua

-- This is the bootstrap script for lazy.nvim.
-- It will automatically install lazy.nvim if it's not already present.
local lazypath = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"
if not vim.uv.fs_stat(lazypath) then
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
				"rust",
				"toml",
				"c",
				"cpp",
				"jsonnet",
			})

			-- Enable features per filetype
			vim.api.nvim_create_autocmd("FileType", {
				pattern = { "lua", "python", "json", "bash", "markdown", "rust", "toml", "c", "cpp", "jsonnet" },
				callback = function()
					-- pcall: parser may still be installing on a fresh machine
					if pcall(vim.treesitter.start) then -- highlighting
						vim.bo.indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()" -- indentation
					end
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

	-- Structure/symbol outline navigator
	{
		"stevearc/aerial.nvim",
		branch = "nvim-0.11",
		dependencies = {
			"nvim-treesitter/nvim-treesitter",
			"nvim-tree/nvim-web-devicons",
		},
		config = function()
			require("LnVim.plugins.aerial")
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

	-- Everforest: the default colorscheme applied in LnVim/init.lua
	{
		"sainnhe/everforest",
		lazy = false,
		priority = 1000,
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

	-- PR review inside nvim (GitHub Enterprise via gh CLI auth)
	-- In a review buffer: <localleader>ca comment, <localleader>sa suggest,
	-- ]q / [q next/prev file, <localleader>vm mark viewed
	{
		"pwntester/octo.nvim",
		cmd = "Octo",
		dependencies = {
			"nvim-lua/plenary.nvim",
			"nvim-telescope/telescope.nvim",
			"nvim-tree/nvim-web-devicons",
		},
		-- Two GHE instances: chaosinc.ghe.com + ghe-gov.chaosinc.com.
		-- octo's github_hostname beats the git remote, so derive it from cwd's
		-- origin, re-derive on :cd, and allow :OctoHost <host> to force one.
		opts = function()
			local ghe_hosts = { ["chaosinc.ghe.com"] = true, ["ghe-gov.chaosinc.com"] = true }
			local default_host = "chaosinc.ghe.com"
			local function host_for_cwd()
				local url = vim.fn.systemlist({ "git", "remote", "get-url", "origin" })[1] or ""
				local host = url:match("^https?://([^/]+)") or url:match("@([^:/]+)[:/]")
				return (host and ghe_hosts[host]) and host or default_host
			end
			local function set_host(host)
				require("octo.config").values.github_hostname = host
			end
			vim.api.nvim_create_autocmd("DirChanged", {
				callback = function()
					set_host(host_for_cwd())
				end,
			})
			vim.api.nvim_create_user_command("OctoHost", function(o)
				local host = o.args ~= "" and o.args or host_for_cwd()
				set_host(host)
				vim.notify("Octo host: " .. host)
			end, {
				nargs = "?",
				complete = function()
					return vim.tbl_keys(ghe_hosts)
				end,
			})
			return {
				github_hostname = host_for_cwd(),
				picker = "telescope",
				enable_builtin = true,
				default_to_projects_v2 = false,
				-- movement: ` = forward, ~ = back (instead of ] / [)
				mappings = (function()
					local nav = {
						next_comment = "`c", prev_comment = "~c",
						-- threads: looping versions live in LnVim/tools/octo_threads.lua
						next_thread = "<Plug>(octo-next-thread)", prev_thread = "<Plug>(octo-prev-thread)",
						select_next_entry = "`q", select_prev_entry = "~q",
						select_last_entry = "`Q", select_first_entry = "~Q",
						select_next_unviewed_entry = "`u", select_prev_unviewed_entry = "~u",
						stack_up = "`s", stack_down = "~s",
						next_step = "`s", prev_step = "~s",
						next_job = "`j", prev_job = "~j",
					}
					local sections = {
						discussion = { "next_comment", "prev_comment" },
						issue = { "next_comment", "prev_comment" },
						runs = { "next_step", "prev_step", "next_job", "prev_job" },
						pull_request = { "next_comment", "prev_comment", "stack_up", "stack_down" },
						review_thread = { "next_comment", "prev_comment", "select_next_entry", "select_prev_entry",
							"select_first_entry", "select_last_entry", "select_next_unviewed_entry", "select_prev_unviewed_entry" },
						review_diff = { "next_thread", "prev_thread", "select_next_entry", "select_prev_entry",
							"select_first_entry", "select_last_entry", "select_next_unviewed_entry", "select_prev_unviewed_entry" },
						file_panel = { "select_next_entry", "select_prev_entry", "select_first_entry",
							"select_last_entry", "select_next_unviewed_entry", "select_prev_unviewed_entry" },
					}
					local m = {}
					for sec, names in pairs(sections) do
						m[sec] = {}
						for _, n in ipairs(names) do
							m[sec][n] = { lhs = nav[n] }
						end
					end
					-- octo leaves these out of the comment/thread window, so \vs fell
					-- through to visual mode right after writing a comment
					m.review_thread.submit_review = { lhs = "<localleader>vs", desc = "submit review" }
					m.review_thread.discard_review = { lhs = "<localleader>vd", desc = "discard review" }
					m.review_thread.focus_files = { lhs = "<localleader>e", desc = "move focus to changed file panel" }
					return m
				end)(),
			}
		end,
		config = function(_, opts)
			require("octo").setup(opts)
			-- octo only finds a comment when the cursor is strictly inside its region
			-- (one line below the start, two above the end), so short comments have
			-- no line that counts and \cd / reply / edit say "not located at any
			-- comment". Fall back to any line of the region.
			local OB = require("octo.model.octo-buffer").OctoBuffer
			local constants = require("octo.constants")
			local strict = OB.get_comment_at_line
			OB.get_comment_at_line = function(self, line)
				local c = strict(self, line)
				if c then
					return c
				end
				for _, comment in ipairs(self.commentsMetadata or {}) do
					local ok, mark = pcall(
						vim.api.nvim_buf_get_extmark_by_id,
						self.bufnr,
						constants.OCTO_COMMENT_NS,
						comment.extmark,
						{ details = true }
					)
					if ok and mark and mark[1] and mark[3] then
						local s, e = mark[1] + 1, mark[3].end_row + 1
						if line >= s and line <= e then
							comment.bufferStartLine, comment.bufferEndLine = s, e
							return comment
						end
					end
				end
			end
		end,
		keys = {
			{ "<leader>gcl", "<cmd>Octo pr list<CR>", desc = "PR: List" },
			{ "<leader>gcs", "<cmd>Octo search is:pr is:open review-requested:@me<CR>", desc = "PR: Review requested" },
			{ "<leader>gcc", "<cmd>Octo pr checkout<CR>", desc = "PR: Checkout" },
			{ "<leader>gco", "<cmd>Octo review browse<CR>", desc = "PR: Open diff + threads (no review)" },
			{ "<leader>gcr", "<cmd>Octo review start<CR>", desc = "PR: Start review" },
			{ "<leader>gcR", "<cmd>Octo review resume<CR>", desc = "PR: Resume review" },
			{ "<leader>gcS", "<cmd>Octo review submit<CR>", desc = "PR: Submit review" },
			{ "<leader>gcd", "<cmd>Octo review discard<CR>", desc = "PR: Discard review" },
			{ "<leader>gcb", "<cmd>Octo pr browser<CR>", desc = "PR: Open in browser" },
		},
	},

	-- Branch diff viewer (whole-PR side-by-side with file tree)
	{
		"sindrets/diffview.nvim",
		cmd = { "DiffviewOpen", "DiffviewClose", "DiffviewFileHistory" },
		-- movement: ` = forward, ~ = back for conflicts (hunks: LnVim/tools/diffnav.lua)
		opts = function()
			local a = require("diffview.actions")
			local conflict = {
				{ "n", "]x", false },
				{ "n", "[x", false },
				{ "n", "`x", a.next_conflict, { desc = "Next conflict" } },
				{ "n", "~x", a.prev_conflict, { desc = "Prev conflict" } },
			}
			return { keymaps = { view = conflict, file_panel = conflict } }
		end,
		keys = {
			{ "<leader>gv", "<cmd>DiffviewOpen<CR>", desc = "Diffview: Working tree" },
			{
				"<leader>gV",
				function()
					require("LnVim.tools.branchdiff").vs_pr_base()
				end,
				desc = "Diffview: Branch vs its PR base (else main)",
			},
			{
				"<leader>gU",
				function()
					require("LnVim.tools.branchdiff").vs_upstream()
				end,
				desc = "Diffview: Working tree vs remote branch",
			},
			{ "<leader>gh", "<cmd>DiffviewFileHistory %<CR>", desc = "Diffview: File history" },
			{ "<leader>gq", "<cmd>DiffviewClose<CR>", desc = "Diffview: Close" },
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
			"akinsho/toggleterm.nvim",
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

	-- Rendered markdown inside buffers (headings, tables, code, checkboxes).
	-- Also renders octo PR/issue pages, and the <leader>gcm PR reader.
	{
		"MeanderingProgrammer/render-markdown.nvim",
		ft = { "markdown", "octo" },
		dependencies = { "nvim-treesitter/nvim-treesitter", "nvim-tree/nvim-web-devicons" },
		init = function()
			-- octo buffers are markdown underneath; let treesitter parse them as such
			vim.treesitter.language.register("markdown", "octo")
		end,
		opts = {
			file_types = { "markdown", "octo" },
			render_modes = { "n", "c", "t" },
			anti_conceal = { enabled = true },
		},
		keys = {
			{ "<leader>mr", "<cmd>RenderMarkdown toggle<CR>", desc = "Markdown: toggle rendering" },
		},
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
				default = { "lsp", "path", "snippets", "buffer" },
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
			backend = "kitty", -- Ghostty implements the kitty graphics protocol
			processor = "magick_cli", -- use the ImageMagick CLI (brew) instead of the magick luarock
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

			-- Render standalone .mmd files to SVG via mmdc and open in the default browser
			vim.api.nvim_create_user_command("MermaidPreview", function()
				local file = vim.fn.expand("%:p")
				if not file:match("%.mmd$") then
					vim.notify("Not a .mmd file", vim.log.levels.WARN)
					return
				end
				local out = "/tmp/mermaid_preview.svg"
				local dir = vim.fn.fnamemodify(file, ":h")
				local pconf = vim.fn.findfile("puppeteer-config.json", dir .. ";")
				if pconf == "" then
					pconf = vim.fn.stdpath("config") .. "/puppeteer-config.json"
				end
				local pflag = " -p " .. vim.fn.shellescape(pconf)
				local cmd =
					string.format("mmdc -i %s -o %s -t dark -b transparent%s", vim.fn.shellescape(file), out, pflag)
				local result = vim.fn.system(cmd)
				if vim.v.shell_error ~= 0 then
					vim.notify("mmdc failed: " .. result, vim.log.levels.ERROR)
					return
				end
				vim.ui.open(out) -- `open` on macOS, xdg-open on Linux
				vim.notify("Mermaid rendered to " .. out)
			end, { desc = "Render .mmd to SVG with mmdc and open it in the browser" })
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
