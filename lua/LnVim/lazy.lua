-- ~/.config/nvim/lua/LnVim/lazy.lua
-- :w jsut a test:will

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

    -- Treesitter for code highlighting + Playground
    {
        "nvim-treesitter/nvim-treesitter",
        branch = "master",
        lazy = false,
        build = ":TSUpdate",
        "nvim-treesitter/playground",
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

    {
        "williamboman/mason.nvim",
        config = function()
            require("mason").setup({
                -- This is the SINGLE place to list ALL tools for Mason to install.
                ensure_installed = {
                    -- Python Tools
                    "pyright", -- LSP
                    "ruff",    -- Linter & Formatter

                    -- Lua Tools
                    "lua_ls", -- LSP for Neovim's own config
                    "stylua", -- Formatter

                    -- C/C++ Tools
                    "clangd", -- LSP
                    "clang-format",

                    -- Android Tools
                    "kotlin-language-server", -- LSP for Kotlin
                    "jdtls",                  -- LSP for Java & Gradle projects
                    "java-debug-adapter",     -- DAP for debugging
                    "java-test",              -- For running Java tests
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
        'saghen/blink.cmp',
        -- optional: provides snippets for the snippet source
        dependencies = 'rafamadriz/friendly-snippets',

        -- use a release tag to download pre-built binaries
        version = '*',

        ---@module 'blink.cmp'
        ---@type blink.cmp.Config
        opts = {
            -- 'default' for mappings similar to built-in completion
            -- 'super-tab' for mappings similar to vscode (tab to accept, arrow keys to navigate)
            -- 'enter' for enter to accept
            keymap = { preset = 'super-tab' },

            appearance = {
                -- Sets the fallback highlight groups to nvim-cmp's highlight groups
                -- Useful for when your theme doesn't support blink.cmp
                use_nvim_cmp_as_default = true,
                -- Set to 'mono' for 'Nerd Font Mono' or 'normal' for 'Nerd Font'
                nerd_font_variant = 'mono'
            },

            -- Enable "Ghost text" (grey preview text)
            completion = {
                ghost_text = { enabled = true },
                documentation = { auto_show = true, window = { border = 'single' } },
                menu = { border = 'single' },
            },

            -- Blink has built-in signature help (arguments popup)
            signature = { enabled = true }
        },
        opts_extend = { "sources.default" }
    },
})
