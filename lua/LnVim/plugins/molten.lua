return {
	"benlubas/molten-nvim",
	version = "^1.0.0",
	init = function()
		-- 1. SETTINGS
		vim.g.molten_auto_open_output = false -- makes the pop-up open when hovering above
		vim.g.molten_image_provider = "image.nvim"
		vim.g.molten_output_win_max_height = 150
		vim.g.molten_output_win_border = "single"
		vim.g.molten_virt_text_output = true

		-- 🔑 ADD THESE TWO LINES:
		vim.g.molten_virt_text_max_lines = 1000 -- Show all lines
		vim.g.molten_wrap_output = true -- Optional: wraps long lines so they don't go off-screen

		local function setup_molten_hl()
			-- 1. The cell separator (from before)
			vim.api.nvim_set_hl(0, "MoltenCellSeparator", {
				bg = "#3b4261",
				fg = "#7aa2f7",
				bold = true,
			})

			-- 2. THE OUTPUT GHOST TEXT
			-- We give it a slight background so it looks like a "block" of output
			vim.api.nvim_set_hl(0, "MoltenVirtualText", {
				fg = "#9ece6a", -- A soft green color for "success" output
				bg = "#232433", -- A slightly different background than your main editor
				italic = true,
			})

			-- 3. ERROR TEXT
			-- If your code crashes, show it in red
			vim.api.nvim_set_hl(0, "MoltenVirtualTextError", {
				fg = "#f7768e",
				bg = "#2d202a",
				bold = true,
			})
		end

		-- Ensure highlights are applied on startup and whenever the colorscheme changes
		setup_molten_hl()
		vim.api.nvim_create_autocmd("ColorScheme", {
			pattern = "*",
			callback = setup_molten_hl,
		})

		-- 2. HELPER FUNCTIONS
		local function esc()
			vim.api.nvim_feedkeys(vim.api.nvim_replace_termcodes("<Esc>", true, false, true), "n", false)
		end

		-- Fixed "Run Cell" using standard range command
		local function run_current_cell()
			local row = vim.api.nvim_win_get_cursor(0)[1]
			local lines = vim.api.nvim_buf_get_lines(0, 0, -1, false)

			local start_line = 1
			local end_line = #lines

			for i = row, 1, -1 do
				if lines[i] and lines[i]:sub(1, 4) == "# %%" then
					start_line = i + 1
					break
				end
			end

			for i = row + 1, #lines do
				if lines[i] and lines[i]:sub(1, 4) == "# %%" then
					end_line = i - 1
					break
				end
			end

			-- create visual selection
			vim.api.nvim_win_set_cursor(0, { start_line, 0 })
			vim.cmd("normal! V")
			vim.api.nvim_win_set_cursor(0, { end_line, 0 })

			-- 🔑 commit this selection as "last visual"
			vim.cmd("normal! gv")

			-- run, then reselect (same as rv)
			vim.cmd("MoltenEvaluateVisual")
			vim.cmd("normal! gv")

			-- go back to normal mode
			esc()
		end

		-- Fixed "Run All" with a delay to allow Molten to process each cell
		local function run_all_cells()
			local save_cursor = vim.api.nvim_win_get_cursor(0)

			-- 1. Jump to the very top
			vim.api.nvim_win_set_cursor(0, { 1, 0 })

			-- 2. Define a recursive function to process cells one by one
			local function process_next_cell()
				-- Run the cell at current cursor
				run_current_cell()

				-- 3. Look for the next "# %%" marker
				local next_marker = vim.fn.search("^# %%", "W")

				if next_marker ~= 0 then
					-- 4. If found, wait 150ms and then run again
					-- This delay gives Molten and the UI time to finish the previous selection
					vim.defer_fn(function()
						process_next_cell()
					end, 150)
				else
					-- 5. No more markers? Go back home.
					print("Molten: All cells sent to kernel")
				end
			end

			-- Start the chain
			process_next_cell()
		end

		-- 3. KEYBINDINGS
		vim.keymap.set("n", "<leader>mi", ":MoltenInit<CR>", { desc = "Initialize Molten" })
		vim.keymap.set("n", "<leader>mn", ":MoltenNext<CR>", { desc = "Initialize Molten" })
		vim.keymap.set("n", "<leader>rc", run_current_cell, { desc = "Run Current Cell" })
		vim.keymap.set("n", "<leader>ra", run_all_cells, { desc = "Run All Cells" })
		vim.keymap.set("n", "<leader>rr", ":MoltenReevaluateCell<CR>", { desc = "Re-run Cell" })
		vim.keymap.set("v", "<leader>r", ":<C-u>MoltenEvaluateVisual<CR>gv", { desc = "Run Visual Selection" })
		vim.keymap.set("n", "<leader>os", ":MoltenShowOutput<CR>", { desc = "Show Output" })
		vim.keymap.set("n", "<leader>oh", ":MoltenHideOutput<CR>", { desc = "Hide Output" })
		vim.keymap.set("n", "<leader>rd", ":MoltenDelete<CR>", { desc = "Delete Cell Output" })
		vim.keymap.set("n", "<leader>rl", ":MoltenEvaluateLine<CR>", { desc = "Delete Cell Output" })

		-- 4. VISUALS (Full-line Highlight for # %% markers)
		-- We use a dedicated Namespace for cell highlights
		local cell_hl_ns = vim.api.nvim_create_namespace("molten_cells")

		local function highlight_cells()
			local buf = vim.api.nvim_get_current_buf()
			vim.api.nvim_buf_clear_namespace(buf, cell_hl_ns, 0, -1)

			-- Define the look of the separator line
			vim.api.nvim_set_hl(0, "MoltenCellSeparator", {
				bg = "#3b4261", -- Darker blue/grey background
				fg = "#7aa2f7", -- Bright blue text
				bold = true,
			})

			local lines = vim.api.nvim_buf_get_lines(buf, 0, -1, false)
			for i, line in ipairs(lines) do
				if line:sub(1, 4) == "# %%" then
					-- This adds the highlight to the entire line (0 to -1)
					vim.api.nvim_buf_set_extmark(buf, cell_hl_ns, i - 1, 0, {
						line_hl_group = "MoltenCellSeparator",
						hl_eol = true,
					})
				end
			end
		end

		-- Refresh highlights on buffer enter or when text changes
		vim.api.nvim_create_autocmd({ "BufEnter", "TextChanged", "TextChangedI" }, {
			pattern = "*.py",
			callback = highlight_cells,
		})
	end,
}
