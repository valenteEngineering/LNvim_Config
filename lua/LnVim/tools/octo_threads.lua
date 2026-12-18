-- ~/.config/nvim/lua/LnVim/tools/octo_threads.lua
--
-- Looping review-thread navigation for octo.nvim reviews.
--   `t  next thread: rest of this file, then the next files with threads,
--       then wraps back around to the first one
--   ~t  same, backwards
-- octo's own next/prev_thread stay in this file and stop at the end; their
-- keys are parked on <Plug> maps in lazy.lua so these take over.

local M = {}

local function line_of(t)
	for _, k in ipairs({ "startLine", "line", "originalStartLine", "originalLine" }) do
		if type(t[k]) == "number" then
			return t[k]
		end
	end
end

local function threads(path)
	local out = {}
	if not path then
		return out
	end
	for _, t in ipairs(require("octo.reviews.file-panel").threads_for_path(path)) do
		local l = line_of(t)
		if l then
			table.insert(out, { line = l, side = t.diffSide == "LEFT" and "left" or "right" })
		end
	end
	table.sort(out, function(a, b)
		return a.line < b.line
	end)
	return out
end

local function land(layout, t, note)
	local win = t.side == "left" and layout.left_winid or layout.right_winid
	if win and vim.api.nvim_win_is_valid(win) then
		vim.api.nvim_set_current_win(win)
	end
	local last = vim.api.nvim_buf_line_count(0)
	vim.api.nvim_win_set_cursor(0, { math.min(t.line, last), 0 })
	vim.cmd("normal! zz")
	if note then
		vim.api.nvim_echo({ { note, "Comment" } }, false, {})
	end
end

function M.go(dir)
	local layout = require("octo.reviews").get_current_layout()
	if not layout or #layout.files == 0 then
		return
	end
	local _, path = require("octo.utils").get_split_and_path(vim.api.nvim_get_current_buf())
	local cur_file = layout:get_current_file()
	path = path or (cur_file and cur_file.path)

	-- rest of the current file
	local cur_line = vim.fn.line(".")
	local list = threads(path)
	if dir > 0 then
		for _, t in ipairs(list) do
			if t.line > cur_line then
				return land(layout, t)
			end
		end
	else
		for i = #list, 1, -1 do
			if list[i].line < cur_line then
				return land(layout, list[i])
			end
		end
	end

	-- following files, wrapping; the last step lands back on this file
	local n, idx = #layout.files, layout.selected_file_idx
	for step = 1, n do
		local i = ((idx - 1 + dir * step) % n) + 1
		local f = layout.files[i]
		local l = threads(f.path)
		if #l > 0 then
			local t = dir > 0 and l[1] or l[#l]
			if i ~= idx then
				layout:set_current_file(f, t.side)
			end
			local wrapped = (dir > 0 and i <= idx) or (dir < 0 and i >= idx)
			return land(layout, t, (wrapped and "↻ " or "→ ") .. f.path)
		end
	end
	vim.api.nvim_echo({ { "No review threads", "WarningMsg" } }, false, {})
end

-- Map in octo review diff buffers (octo://…/review/…). Scheduled so it runs
-- after octo has attached its own buffer maps.
vim.api.nvim_create_autocmd({ "BufEnter", "BufWinEnter" }, {
	group = vim.api.nvim_create_augroup("LnVimOctoThreads", { clear = true }),
	pattern = "octo://*",
	callback = function(ev)
		if not ev.file:match("^octo://.-/review/.-/file/") then
			return
		end
		vim.schedule(function()
			if not vim.api.nvim_buf_is_valid(ev.buf) then
				return
			end
			vim.keymap.set("n", "`t", function()
				M.go(1)
			end, { buffer = ev.buf, desc = "Review: next thread (loops files)" })
			vim.keymap.set("n", "~t", function()
				M.go(-1)
			end, { buffer = ev.buf, desc = "Review: prev thread (loops files)" })
		end)
	end,
})

return M
