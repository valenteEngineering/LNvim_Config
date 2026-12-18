-- ~/.config/nvim/lua/LnVim/tools/branchpr.lua
--
-- Status line label for the current branch, plus its open PR number if it has one:
--     feature/foo  #235
-- Branch is read from the cwd's git repo (so it also shows in octo / diffview /
-- tree windows). Both are fetched async and cached; refreshed on focus, :cd,
-- entering a buffer, and after any shell / terminal command finishes.

local M = {}

local cache = { cwd = nil, branch = nil, pr = nil, pr_for = nil, busy = false, last = 0 }

local function redraw()
	pcall(function()
		require("lualine").refresh()
	end)
end

local function lookup_pr(cwd, branch)
	local key = cwd .. "@" .. branch
	if cache.pr_for == key then
		return
	end
	cache.pr_for, cache.pr = key, nil
	vim.system(
		{ "gh", "pr", "view", "--json", "number,state", "-q", 'select(.state=="OPEN") | .number' },
		{ cwd = cwd, text = true, timeout = 15000 },
		function(res)
			local n = res.code == 0 and tonumber(vim.trim(res.stdout or "")) or nil
			vim.schedule(function()
				if cache.pr_for == key then
					cache.pr = n
					redraw()
				end
			end)
		end
	)
end

function M.refresh(force)
	local now = vim.uv.now()
	if cache.busy or (not force and now - cache.last < 2000) then
		return
	end
	cache.busy, cache.last = true, now
	local cwd = vim.fn.getcwd()
	vim.system({ "git", "branch", "--show-current" }, { cwd = cwd, text = true }, function(res)
		local branch = res.code == 0 and vim.trim(res.stdout or "") or ""
		if res.code == 0 and branch == "" then
			-- detached HEAD (e.g. mid-rebase or a commit checkout)
			local sha = vim.system({ "git", "rev-parse", "--short", "HEAD" }, { cwd = cwd, text = true }):wait()
			branch = sha.code == 0 and ("detached@" .. vim.trim(sha.stdout)) or ""
		end
		vim.schedule(function()
			cache.busy = false
			local changed = cache.cwd ~= cwd or cache.branch ~= branch
			cache.cwd, cache.branch = cwd, branch
			if branch ~= "" and not branch:match("^detached@") then
				lookup_pr(cwd, branch)
			else
				cache.pr, cache.pr_for = nil, nil
			end
			if changed then
				redraw()
			end
		end)
	end)
end

function M.status()
	if not cache.branch or cache.branch == "" then
		return ""
	end
	local s = " " .. cache.branch
	if cache.pr then
		s = s .. "  #" .. cache.pr
	end
	return s
end

function M.has_branch()
	return cache.branch ~= nil and cache.branch ~= ""
end

local g = vim.api.nvim_create_augroup("LnVimBranchPR", { clear = true })
vim.api.nvim_create_autocmd({ "BufEnter", "ShellCmdPost", "TermLeave", "TermClose" }, {
	group = g,
	callback = function()
		M.refresh(false)
	end,
})
-- also re-ask gh for the PR here, in case one was opened since
vim.api.nvim_create_autocmd({ "DirChanged", "FocusGained" }, {
	group = g,
	callback = function()
		cache.pr_for = nil
		M.refresh(true)
	end,
})
-- lazygit / octo checkout run outside nvim's view: poll lightly while focused
vim.uv.new_timer():start(5000, 5000, vim.schedule_wrap(function()
	M.refresh(false)
end))

M.refresh(true)

return M
