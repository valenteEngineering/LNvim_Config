-- ~/.config/nvim/lua/LnVim/tools/prreader.lua
--
-- Full-screen, rendered PR reader: title, description and conversation as real
-- markdown (render-markdown.nvim) with images drawn inline (image.nvim, kitty
-- protocol, works in Ghostty).
--
-- GHE image links (user-attachments/assets/<id>) bounce to SSO even with a gh
-- token, so we ask the API for the rendered HTML too, which carries short-lived
-- signed URLs for the same assets, download those, and point the markdown at
-- the local files.
--
-- :PRRead (or <leader>gcm): PR of the current octo buffer, else of the current branch.
-- In the reader: q close, r reload, o open in browser.

local M = {}

local CACHE = vim.fn.stdpath("cache") .. "/prreader"

local function notify(msg, lvl)
	vim.notify("PRRead: " .. msg, lvl or vim.log.levels.INFO)
end

-- which PR: octo buffer first, then the branch checked out in cwd
local function target(cb)
	if package.loaded["octo"] then
		local b = require("octo.utils").get_current_buffer()
		if b and b.repo and b.number then
			local h = require("octo.config").values.github_hostname
			return cb(h ~= "" and h or "github.com", b.repo, b.number)
		end
	end
	vim.system({ "gh", "pr", "view", "--json", "url" }, { text = true, cwd = vim.fn.getcwd() }, function(r)
		vim.schedule(function()
			local ok, data = pcall(vim.json.decode, r.stdout or "")
			local url = ok and type(data) == "table" and data.url or ""
			local h, repo, n = url:match("^https://([^/]+)/([^/]+/[^/]+)/pull/(%d+)")
			if not h then
				return notify("no PR here: open one from <leader>gcs / <leader>gcl, or check out a PR branch", vim.log.levels.WARN)
			end
			cb(h, repo, tonumber(n))
		end)
	end)
end

local function gh_json(host, path, cb)
	vim.system(
		{ "gh", "api", "--hostname", host, "-H", "Accept: application/vnd.github.full+json", path },
		{ text = true },
		function(r)
			local ok, data = pcall(vim.json.decode, r.stdout or "")
			cb(r.code == 0 and ok and data or nil, r.stderr)
		end
	)
end

local function unescape(s)
	return (s:gsub("&amp;", "&"):gsub("&quot;", '"'):gsub("&#39;", "'"))
end

local UUID = "(%x%x%x%x%x%x%x%x%-%x%x%x%x%-%x%x%x%x%-%x%x%x%x%-%x%x%x%x%x%x%x%x%x%x%x%x)"

local function asset_id(url)
	return url:match(UUID) or url
end

-- rewrite one markdown body: every image points at a local file; returns the
-- new text and a list of { url, path } still to download
local function localize(md, html, dir)
	md = md or ""
	-- signed URLs from the rendered HTML, keyed by asset id
	local signed = {}
	for src in (html or ""):gmatch('<img[^>]-src="([^"]+)"') do
		src = unescape(src)
		local id = src:match(UUID)
		if id then
			signed[id] = signed[id] or src
		end
	end

	local jobs = {}
	local function fetch_path(url)
		local id = asset_id(url)
		local src = signed[id] or url
		local ext = (src:match("%.(%a%a%a?%a?)%?") or src:match("%.(%a%a%a?%a?)$") or "png"):lower()
		local path = string.format("%s/%s.%s", dir, (id:gsub("[^%w%-]", "_")):sub(1, 80), ext)
		table.insert(jobs, { url = src, path = path })
		return path
	end

	-- <img ...> tags -> markdown images (image.nvim renders markdown image nodes)
	md = md:gsub("<img([^>]-)/?>", function(attrs)
		local src = attrs:match('src="([^"]+)"')
		if not src then
			return ""
		end
		local alt = attrs:match('alt="([^"]*)"') or "image"
		return string.format("\n![%s](%s)\n", alt, fetch_path(unescape(src)))
	end)
	-- ![alt](url "title")
	md = md:gsub("!%[([^%]]*)%]%((https?://[^%s%)]+)[^%)]*%)", function(alt, url)
		return string.format("![%s](%s)", alt, fetch_path(url))
	end)
	return md, jobs
end

local function download(jobs, done)
	local pending = 0
	for _, j in ipairs(jobs) do
		if vim.uv.fs_stat(j.path) == nil then
			pending = pending + 1
			vim.system({ "curl", "-sfL", "--max-time", "30", "-o", j.path, j.url }, {}, function(r)
				if r.code ~= 0 then
					os.remove(j.path)
				end
				pending = pending - 1
				if pending == 0 then
					vim.schedule(done)
				end
			end)
		end
	end
	if pending == 0 then
		vim.schedule(done)
	end
end

local function open_buf(name)
	local existing = vim.fn.bufnr(name)
	if existing ~= -1 then
		for _, w in ipairs(vim.fn.win_findbuf(existing)) do
			vim.api.nvim_set_current_win(w)
			return existing
		end
		vim.api.nvim_buf_delete(existing, { force = true })
	end
	vim.cmd("tabnew")
	local buf = vim.api.nvim_get_current_buf()
	vim.api.nvim_buf_set_name(buf, name)
	vim.bo[buf].buftype = "nofile"
	vim.bo[buf].bufhidden = "wipe"
	vim.bo[buf].swapfile = false
	local wo = vim.wo[0]
	wo.wrap, wo.linebreak, wo.number, wo.relativenumber, wo.signcolumn = true, true, false, false, "no"
	return buf
end

local function set_lines(buf, lines)
	if not vim.api.nvim_buf_is_valid(buf) then
		return
	end
	vim.bo[buf].modifiable = true
	vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
	vim.bo[buf].modifiable = false
end

function M.open()
	target(function(host, repo, number)
		local name = string.format("prread://%s/%s/%d", host, repo, number)
		local buf = open_buf(name)
		set_lines(buf, { "# Loading " .. repo .. " #" .. number .. " …" })
		vim.bo[buf].filetype = "markdown"

		local function map(lhs, fn, desc)
			vim.keymap.set("n", lhs, fn, { buffer = buf, nowait = true, desc = "PRRead: " .. desc })
		end
		map("q", "<cmd>tabclose<CR>", "close")
		map("r", function()
			vim.cmd("tabclose")
			M.open_at(host, repo, number)
		end, "reload")
		map("o", function()
			vim.system({ "gh", "pr", "view", tostring(number), "-R", host .. "/" .. repo, "--web" })
		end, "open in browser")

		local dir = string.format("%s/%s/%s/%d", CACHE, host, repo:gsub("/", "_"), number)
		vim.fn.mkdir(dir, "p")

		gh_json(host, string.format("repos/%s/pulls/%d", repo, number), function(pr, err)
			if not pr then
				return vim.schedule(function()
					set_lines(buf, { "# Failed to load PR", "", "```", err or "", "```" })
				end)
			end
			gh_json(host, string.format("repos/%s/issues/%d/comments?per_page=100", repo, number), function(comments)
				vim.schedule(function()
					local jobs = {}
					local body, j1 = localize(pr.body, pr.body_html, dir)
					vim.list_extend(jobs, j1)

					local out = {
						"# " .. (pr.title or ""),
						"",
						string.format(
							"`#%d` · **%s%s** · @%s · `%s` ← `%s` · +%s −%s in %s files",
							number,
							pr.state or "",
							pr.draft and " (draft)" or "",
							pr.user and pr.user.login or "?",
							pr.base and pr.base.ref or "?",
							pr.head and pr.head.ref or "?",
							pr.additions or "?",
							pr.deletions or "?",
							pr.changed_files or "?"
						),
						"",
						"---",
						"",
					}
					vim.list_extend(out, vim.split(body:gsub("\r", ""), "\n"))

					if type(comments) == "table" and #comments > 0 then
						vim.list_extend(out, { "", "---", "", "## Conversation (" .. #comments .. ")" })
						for _, c in ipairs(comments) do
							local cb, jc = localize(c.body, c.body_html, dir)
							vim.list_extend(jobs, jc)
							table.insert(out, "")
							table.insert(
								out,
								string.format("### @%s · %s", c.user and c.user.login or "?", (c.created_at or ""):sub(1, 10))
							)
							table.insert(out, "")
							vim.list_extend(out, vim.split(cb:gsub("\r", ""), "\n"))
						end
					end

					set_lines(buf, { "# Loading images (" .. #jobs .. ") …" })
					download(jobs, function()
						set_lines(buf, out)
						-- image.nvim + render-markdown redraw on these
						vim.api.nvim_exec_autocmds({ "BufWinEnter", "TextChanged" }, { buffer = buf })
					end)
				end)
			end)
		end)
	end)
end

function M.open_at(host, repo, number)
	local orig = target
	target = function(cb)
		target = orig
		cb(host, repo, number)
	end
	M.open()
end

vim.api.nvim_create_user_command("PRRead", M.open, { desc = "Read current PR rendered, full screen" })
vim.keymap.set("n", "<leader>gcm", M.open, { desc = "PR: read rendered (full screen)" })

return M
