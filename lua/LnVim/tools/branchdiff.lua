-- ~/.config/nvim/lua/LnVim/tools/branchdiff.lua
--
-- Diffview against the right thing for the branch you are on:
--   M.vs_pr_base()   <leader>gV  what this branch adds on top of its PR's base
--                                (stacked PRs: the branch below, not main);
--                                no PR -> origin's default branch
--   M.vs_upstream()  <leader>gU  working tree vs the remote copy of this branch
--                                (@{upstream}): local edits, and new pushes
-- Both fetch first, so the remote side is current.

local M = {}

local function run(cmd, cb)
	vim.system(cmd, { text = true, cwd = vim.fn.getcwd() }, function(r)
		vim.schedule(function()
			cb(r.code == 0, vim.trim(r.stdout or ""), vim.trim(r.stderr or ""))
		end)
	end)
end

local function open(args, label)
	vim.notify("Diffview: " .. label)
	vim.cmd("DiffviewOpen " .. args)
end

local function default_branch(cb)
	run({ "git", "symbolic-ref", "--short", "refs/remotes/origin/HEAD" }, function(ok, out)
		cb(ok and out ~= "" and out:gsub("^origin/", "") or "main")
	end)
end

function M.vs_pr_base()
	vim.notify("Diffview: finding this branch's PR base…")
	run({ "gh", "pr", "view", "--json", "baseRefName,number", "-q", '"\\(.baseRefName) \\(.number)"' }, function(ok, out)
		local base, num = out:match("^(%S+) (%d+)$")
		local function go(b, why)
			run({ "git", "fetch", "--quiet", "origin", b }, function(fok, _, ferr)
				if not fok then
					return vim.notify("git fetch origin " .. b .. " failed: " .. ferr, vim.log.levels.ERROR)
				end
				open("origin/" .. b .. "...HEAD", "HEAD vs origin/" .. b .. " (" .. why .. ")")
			end)
		end
		if ok and base then
			go(base, "base of PR #" .. num)
		else
			default_branch(function(b)
				go(b, "no PR for this branch")
			end)
		end
	end)
end

function M.vs_upstream()
	run({ "git", "rev-parse", "--abbrev-ref", "--symbolic-full-name", "@{upstream}" }, function(ok, up)
		if not ok or up == "" then
			return vim.notify(
				"This branch has no upstream (git branch -u origin/<branch>), or HEAD is detached",
				vim.log.levels.WARN
			)
		end
		local remote, branch = up:match("^([^/]+)/(.+)$")
		run({ "git", "fetch", "--quiet", remote, branch }, function(fok, _, ferr)
			if not fok then
				vim.notify("git fetch " .. up .. " failed: " .. ferr .. " (showing the last fetched copy)", vim.log.levels.WARN)
			end
			open("@{upstream}", "working tree vs " .. up)
		end)
	end)
end

return M
