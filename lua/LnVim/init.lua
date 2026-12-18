require("LnVim.remap")
require("LnVim.set")
-- One-off helpers (lua/LnVim/temp/*.lua, auto-loaded)
require("LnVim.temp")
--require("LnVim.lsp").setup()

-- System Clipboard
vim.o.clipboard = "unnamedplus"

-- Python host for remote plugins (molten, jupytext).
-- Dedicated venv: uv venv ~/.local/share/nvim/venv && uv pip install pynvim jupyter_client ipykernel nbformat jupytext pillow cairosvg pyperclip
local nvim_venv_python = vim.fn.stdpath("data") .. "/venv/bin/python"
if vim.uv.fs_stat(nvim_venv_python) then
	vim.g.python3_host_prog = nvim_venv_python
end

-- Plugin Manager
require("LnVim.lazy")

-- Pinned, context-aware key cheat-sheet under NvimTree (pages: LnVim/tools/keypin/pages.lua)
require("LnVim.tools.keypin").setup()

-- ` / ~ hunk movement in diff windows
require("LnVim.tools.diffnav")

-- octo reviews: `t / ~t thread jumps that loop across files
require("LnVim.tools.octo_threads")

-- <leader>gcm / :PRRead: full-screen rendered PR with images
require("LnVim.tools.prreader")

-- <leader>gcx: deploy desk HIL tree + bench console in a new tab
require("LnVim.tools.hil")

-- Disable netrw at the very start of your init.lua
vim.g.loaded_netrw = 1
vim.g.loaded_netrwPlugin = 1

-- enable 24-bit colour
vim.opt.termguicolors = true

local ok_colorscheme = pcall(vim.cmd.colorscheme, "everforest")
if not ok_colorscheme then
	vim.notify("colorscheme 'everforest' not found, falling back to cyberdream", vim.log.levels.WARN)
	pcall(vim.cmd.colorscheme, "cyberdream")
end

-- Add your global border customizations AFTER the colorscheme
local border_color = "#FF8C00" -- A nice orange
vim.api.nvim_set_hl(0, "WinSeparator", { fg = border_color })

vim.api.nvim_set_hl(0, "StatusLine", {
	fg = "#ffffff",
	bg = "#1e1e2e",
	underline = true,
	sp = "#FF8C00",
})

vim.api.nvim_set_hl(0, "StatusLineNC", {
	fg = "#aaaaaa",
	bg = "#1e1e2e",
	underline = true,
	sp = "#FF8C00",
})

-- Focus non-tree window on enter
vim.api.nvim_create_autocmd("VimEnter", {
	pattern = "*",
	callback = function()
		if vim.bo.filetype == "NvimTree" then
			local windows = vim.api.nvim_list_wins()
			for _, win in ipairs(windows) do
				local buf = vim.api.nvim_win_get_buf(win)
				if vim.bo[buf].filetype ~= "NvimTree" then
					vim.api.nvim_set_current_win(win)
					return
				end
			end
		end
	end,
})

-- Text Wrapping Auto Formatting
vim.opt.textwidth = 0 -- disables hard wrapping
vim.opt.wrap = true -- soft wrap instead

-- Keep 4 new lines at top and bottom
vim.opt.scrolloff = 4

-- Searching case settinsn
vim.opt.ignorecase = true
vim.opt.smartcase = true
vim.opt.incsearch = true
vim.opt.hlsearch = true

-- 4. VISUALS (Full-line Highlight for # %% markers)
local cell_hl_ns = vim.api.nvim_create_namespace("molten_cells")

-- Function to define the colors (so we can call it after colorscheme changes)
local function setup_molten_hl()
	vim.api.nvim_set_hl(0, "MoltenCellSeparator", {
		bg = "#3b4261", -- Background (adjust as needed)
		fg = "#7aa2f7", -- Text color
		bold = true,
	})
end

local function highlight_cells()
	local buf = vim.api.nvim_get_current_buf()
	if vim.bo[buf].filetype ~= "python" then
		return
	end

	vim.api.nvim_buf_clear_namespace(buf, cell_hl_ns, 0, -1)
	setup_molten_hl() -- Ensure colors exist

	local lines = vim.api.nvim_buf_get_lines(buf, 0, -1, false)
	for i, line in ipairs(lines) do
		-- More flexible match: allows for "# %%" or "#%%" or even spaces at the start
		if line:match("^%s*#%s?%%%%") then
			vim.api.nvim_buf_set_extmark(buf, cell_hl_ns, i - 1, 0, {
				line_hl_group = "MoltenCellSeparator",
				hl_eol = true,
			})
		end
	end
end

-- 1. Setup colors on startup
setup_molten_hl()

-- 2. Redefine colors if you change colorschemes manually
vim.api.nvim_create_autocmd("ColorScheme", {
	pattern = "*",
	callback = setup_molten_hl,
})

-- 3. Trigger highlighting on buffer changes
vim.api.nvim_create_autocmd({ "BufEnter", "TextChanged", "TextChangedI", "FileType" }, {
	pattern = { "*.py", "python" },
	callback = highlight_cells,
})

-- Force a run right now
vim.schedule(highlight_cells)
