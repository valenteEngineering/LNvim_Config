-- ~/.config/nvim/lua/LnVim/tools/diffnav.lua
--
-- Hunk movement in diff windows (diffview, octo reviews, :diffthis):
--   `c  next hunk   (instead of ]c)
--   ~c  prev hunk   (instead of [c)
-- Mapped buffer-local only while the buffer sits in a diff window, so ` mark
-- jumps and ~ case toggle stay instant everywhere else.

local group = vim.api.nvim_create_augroup("LnVimDiffNav", { clear = true })

local function in_diff(buf)
	for _, win in ipairs(vim.fn.win_findbuf(buf)) do
		if vim.wo[win].diff then
			return true
		end
	end
	return false
end

local function sync(buf)
	if not vim.api.nvim_buf_is_valid(buf) then
		return
	end
	local want = in_diff(buf)
	local has = vim.b[buf].diffnav_mapped
	if want and not has then
		vim.keymap.set("n", "`c", "]c", { buffer = buf, desc = "Diff: next hunk" })
		vim.keymap.set("n", "~c", "[c", { buffer = buf, desc = "Diff: prev hunk" })
		vim.b[buf].diffnav_mapped = true
	elseif has and not want then
		pcall(vim.keymap.del, "n", "`c", { buffer = buf })
		pcall(vim.keymap.del, "n", "~c", { buffer = buf })
		vim.b[buf].diffnav_mapped = false
	end
end

vim.api.nvim_create_autocmd("OptionSet", {
	group = group,
	pattern = "diff",
	callback = function()
		local buf = vim.api.nvim_get_current_buf()
		vim.schedule(function()
			sync(buf)
		end)
	end,
})

vim.api.nvim_create_autocmd({ "BufWinEnter", "WinEnter", "WinClosed" }, {
	group = group,
	callback = function(ev)
		vim.schedule(function()
			sync(ev.buf)
			sync(vim.api.nvim_get_current_buf())
		end)
	end,
})
