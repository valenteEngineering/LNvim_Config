-- GLOBAL LEADER MAPPING
vim.g.mapleader = " "

-- Set GLOBAL keymaps for window navigation
local opts = { noremap = true, silent = true }
vim.keymap.set("n", "<C-h>", "<Cmd>wincmd h<CR>", opts)
vim.keymap.set("n", "<C-j>", "<Cmd>wincmd j<CR>", opts)
vim.keymap.set("n", "<C-k>", "<Cmd>wincmd k<CR>", opts)
vim.keymap.set("n", "<C-l>", "<Cmd>wincmd l<CR>", opts)

-- Use Arrow Keys to move between windows
vim.keymap.set("n", "<C-Left>", "<Cmd>wincmd h<CR>", opts)
vim.keymap.set("n", "<C-Down>", "<Cmd>wincmd j<CR>", opts)
vim.keymap.set("n", "<C-Up>", "<Cmd>wincmd k<CR>", opts)
vim.keymap.set("n", "<C-Right>", "<Cmd>wincmd l<CR>", opts)

-- n: Next search result, centered
vim.keymap.set("n", "n", "nzzzv", { desc = "Next search result (centered)" })
vim.keymap.set("n", "N", "Nzzzv", { desc = "Prev search result (centered)" })

-- *: Search for word under cursor, centered
-- Note: 'zz' centers the screen after the jump
vim.keymap.set("n", "*", "*zz", { desc = "Search word under cursor (centered)" })

-- Clear search highlights with <leader>nh (optional but highly recommended)
vim.keymap.set("n", "<leader>nh", ":nohlsearch<CR>", { desc = "Clear search highlights" })
-- Press <Esc> to clear search highlights
vim.keymap.set("n", "<Esc>", "<cmd>nohlsearch<CR>", { desc = "Clear search highlights" })

-- Diff current buffer against a file picked via Telescope
vim.keymap.set("n", "<leader>df", function()
	local builtin = require("telescope.builtin")
	local actions = require("telescope.actions")
	local action_state = require("telescope.actions.state")
	builtin.find_files({
		prompt_title = "Diff against file",
		attach_mappings = function(prompt_bufnr, _)
			actions.select_default:replace(function()
				local entry = action_state.get_selected_entry()
				actions.close(prompt_bufnr)
				if entry and entry.path then
					vim.cmd("vert diffsplit " .. vim.fn.fnameescape(entry.path))
				end
			end)
			return true
		end,
	})
end, { desc = "Diff current buffer vs file (Telescope)" })
