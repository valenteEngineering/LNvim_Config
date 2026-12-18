-- ~/.config/nvim/lua/LnVim/tools/keypin/init.lua
--
-- KeyPin: a pinned, context-aware key cheat-sheet pane.
-- It sits in a split under the tab's sidebar (NvimTree, or the octo / diffview
-- file panel in their review tabs), so it stays above the full-width terminal.
-- Content lives in LnVim/tools/keypin/pages.lua.

local M = {}

local PAGES_MOD = "LnVim.tools.keypin.pages"
local PAGES_FILE = vim.fn.stdpath("config") .. "/lua/LnVim/tools/keypin/pages.lua"
local STATE_FILE = vim.fn.stdpath("state") .. "/keypin.json"
local MAX_HEIGHT = 18
local ANCHORS = { NvimTree = true, DiffviewFiles = true, DiffviewFileHistory = true, octo_panel = true }

local ns = vim.api.nvim_create_namespace("keypin")
local state = {
	enabled = true, -- pane wanted at all
	follow = true, -- auto pages switch with context
	pinned = nil, -- page id chosen by the user
	override = nil, -- { base = page id, page = page id } from <Tab> cycling
	buf = nil,
	ctx_win = nil, -- last real window the user was in
	lines = {}, -- line -> lhs, for <CR>
	shown = nil, -- id of page on screen
}

-- ── config / persistence ───────────────────────────────────────────────────

local function cfg()
	local ok, c = pcall(require, PAGES_MOD)
	if ok and type(c) == "table" and type(c.pages) == "table" then
		return c
	end
	return { pages = { { id = "error", title = "pages.lua error", keys = { "# fix pages.lua: " .. tostring(c) } } } }
end

local function load_state()
	local f = io.open(STATE_FILE, "r")
	if not f then
		return
	end
	local ok, data = pcall(vim.json.decode, f:read("*a"))
	f:close()
	if ok and type(data) == "table" then
		state.pinned = data.pinned
		if data.enabled ~= nil then
			state.enabled = data.enabled
		end
	end
end

local function save_state()
	vim.fn.mkdir(vim.fn.fnamemodify(STATE_FILE, ":h"), "p")
	local f = io.open(STATE_FILE, "w")
	if f then
		f:write(vim.json.encode({ pinned = state.pinned, enabled = state.enabled }))
		f:close()
	end
end

local function find_page(id)
	for i, p in ipairs(cfg().pages) do
		if p.id == id then
			return p, i
		end
	end
end

-- ── context ────────────────────────────────────────────────────────────────

local function is_pane_win(win)
	return state.buf and vim.api.nvim_win_is_valid(win) and vim.api.nvim_win_get_buf(win) == state.buf
end

local function ctx_win()
	local cur = vim.api.nvim_get_current_win()
	if not is_pane_win(cur) then
		return cur
	end
	if state.ctx_win and vim.api.nvim_win_is_valid(state.ctx_win) then
		return state.ctx_win
	end
	return cur
end

local function auto_matches(page, buf)
	local a = page.auto
	if not a then
		return false
	end
	local ft = vim.bo[buf].filetype
	for _, f in ipairs(a.filetype or {}) do
		if f == ft then
			return true
		end
	end
	local name = vim.api.nvim_buf_get_name(buf)
	for _, pat in ipairs(a.bufname or {}) do
		if name:match(pat) then
			return true
		end
	end
	return false
end

-- page for the current context, before any <Tab> override
local function base_page()
	local c = cfg()
	if state.follow then
		local buf = vim.api.nvim_win_get_buf(ctx_win())
		for _, p in ipairs(c.pages) do
			if auto_matches(p, buf) then
				return p, true
			end
		end
	end
	return find_page(state.pinned or c.pinned) or c.pages[1], false
end

local function current_page()
	local base, is_auto = base_page()
	if state.override and state.override.base == base.id then
		local p = find_page(state.override.page)
		if p then
			return p, false, true
		end
	end
	state.override = nil
	return base, is_auto
end

-- ── rendering ──────────────────────────────────────────────────────────────

local function pretty(lhs)
	local ll = vim.g.maplocalleader or "\\"
	local l = vim.g.mapleader or "\\"
	lhs = lhs:gsub("<[Ll]ocal[Ll]eader>", ll == " " and "␣" or ll)
	lhs = lhs:gsub("<[Ll]eader>", l == " " and "␣" or l)
	return lhs
end

local function resolve(entry, buf)
	local lhs, desc, mode
	if type(entry) == "string" then
		lhs = entry
	else
		lhs, desc, mode = entry[1], entry[2], entry.mode
	end
	if not desc and buf and vim.api.nvim_buf_is_valid(buf) then
		local m = vim.api.nvim_buf_call(buf, function()
			return vim.fn.maparg(lhs, mode or "n", false, true)
		end)
		desc = m and (m.desc or (m.rhs ~= "" and m.rhs)) or nil
	end
	return lhs, desc or "(unmapped)", mode
end

local function render()
	if not (state.buf and vim.api.nvim_buf_is_valid(state.buf)) then
		return
	end
	local page, is_auto, is_manual = current_page()
	state.shown = page.id
	local cbuf = vim.api.nvim_win_get_buf(ctx_win())

	local rows, keyw = {}, 0
	for _, e in ipairs(page.keys or {}) do
		if type(e) == "string" and e:sub(1, 1) == "#" then
			table.insert(rows, { section = vim.trim(e:sub(2)) })
		else
			local lhs, desc, mode = resolve(e, cbuf)
			local shown = pretty(lhs) .. (mode and mode ~= "n" and (" (" .. mode .. ")") or "")
			keyw = math.max(keyw, vim.fn.strdisplaywidth(shown))
			table.insert(rows, { lhs = lhs, shown = shown, desc = desc })
		end
	end

	local lines, hls = {}, {}
	state.lines = {}
	for _, r in ipairs(rows) do
		if r.section then
			if #lines > 0 then
				table.insert(lines, "")
			end
			table.insert(lines, " " .. r.section)
			table.insert(hls, { #lines - 1, 0, -1, "Title" })
		else
			local pad = keyw - vim.fn.strdisplaywidth(r.shown)
			local key = "  " .. r.shown .. string.rep(" ", pad)
			table.insert(lines, key .. "  " .. r.desc)
			table.insert(hls, { #lines - 1, 2, #key, "Special" })
			table.insert(hls, { #lines - 1, #key + 2, -1, "Comment" })
			state.lines[#lines] = r.lhs
		end
	end

	vim.bo[state.buf].modifiable = true
	vim.api.nvim_buf_set_lines(state.buf, 0, -1, false, lines)
	vim.bo[state.buf].modifiable = false
	vim.api.nvim_buf_clear_namespace(state.buf, ns, 0, -1)
	for _, h in ipairs(hls) do
		vim.api.nvim_buf_set_extmark(state.buf, ns, h[1], h[2], {
			end_col = h[3] == -1 and #lines[h[1] + 1] or h[3],
			hl_group = h[4],
		})
	end

	-- page position inside its group, for the top bar
	local idx, n = 0, 0
	for _, p in ipairs(cfg().pages) do
		if p.group == page.group then
			n = n + 1
			if p.id == page.id then
				idx = n
			end
		end
	end
	local tag = is_manual and "manual" or is_auto and "auto" or "pin"
	if not state.follow then
		tag = tag .. ", %#WarningMsg#FOLLOW OFF ␣ka%#Comment#"
	end
	local bar = string.format(
		"%%#Title# %s %%#Comment#› %s %%=%%#Comment#%d/%d [%s] ⇥ ",
		page.group or "",
		page.title or page.id,
		idx,
		n,
		tag
	)
	for _, win in ipairs(vim.api.nvim_list_wins()) do
		if is_pane_win(win) then
			vim.wo[win].winbar = bar
		end
	end
end

-- ── window management ──────────────────────────────────────────────────────

local function ensure_buf()
	if state.buf and vim.api.nvim_buf_is_valid(state.buf) then
		return state.buf
	end
	local b = vim.api.nvim_create_buf(false, true)
	vim.bo[b].filetype = "keypin"
	vim.bo[b].bufhidden = "hide"
	vim.bo[b].modifiable = false
	state.buf = b
	local function map(lhs, fn, desc)
		vim.keymap.set("n", lhs, fn, { buffer = b, nowait = true, silent = true, desc = "KeyPin: " .. desc })
	end
	map("<Tab>", function()
		M.cycle(1)
	end, "next page in group")
	map("<S-Tab>", function()
		M.cycle(-1)
	end, "prev page in group")
	map("p", function()
		M.pick()
	end, "pick page")
	map("e", function()
		M.edit()
	end, "edit pages")
	map("q", function()
		M.toggle()
	end, "close")
	map("<CR>", function()
		M.run_line()
	end, "run key under cursor")
	return b
end

local function anchor_win(tab)
	for _, w in ipairs(vim.api.nvim_tabpage_list_wins(tab)) do
		if ANCHORS[vim.bo[vim.api.nvim_win_get_buf(w)].filetype] then
			return w
		end
	end
end

local function pane_win(tab)
	for _, w in ipairs(vim.api.nvim_tabpage_list_wins(tab)) do
		if is_pane_win(w) then
			return w
		end
	end
end

local function close_panes(only_orphans)
	for _, tab in ipairs(vim.api.nvim_list_tabpages()) do
		local w = pane_win(tab)
		if w and (not only_orphans or not anchor_win(tab)) then
			-- never close the last window of a tab
			if #vim.api.nvim_tabpage_list_wins(tab) > 1 then
				pcall(vim.api.nvim_win_close, w, true)
			end
		end
	end
end

local function open_in_current_tab()
	local tab = vim.api.nvim_get_current_tabpage()
	if pane_win(tab) then
		return
	end
	local anchor = anchor_win(tab)
	if not anchor then
		return
	end
	local h = math.min(MAX_HEIGHT, math.floor(vim.api.nvim_win_get_height(anchor) * 0.4))
	if h < 4 then
		return
	end
	local win = vim.api.nvim_open_win(ensure_buf(), false, { split = "below", win = anchor, height = h })
	local wo = vim.wo[win]
	wo.number = false
	wo.relativenumber = false
	wo.signcolumn = "no"
	wo.foldcolumn = "0"
	wo.statuscolumn = ""
	wo.wrap = false
	wo.list = false
	wo.spell = false
	wo.cursorline = false
	wo.winfixheight = true
	wo.winfixwidth = true
end

local pending = false
local function refresh()
	if pending then
		return
	end
	pending = true
	vim.schedule(function()
		pending = false
		close_panes(true)
		if state.enabled then
			open_in_current_tab()
		end
		render()
	end)
end

-- ── public actions ─────────────────────────────────────────────────────────

function M.toggle()
	state.enabled = not state.enabled
	save_state()
	if not state.enabled then
		close_panes(false)
	elseif not anchor_win(vim.api.nvim_get_current_tabpage()) then
		pcall(function()
			require("nvim-tree.api").tree.open()
		end)
		vim.cmd("wincmd p")
	end
	refresh()
end

function M.focus()
	if not state.enabled then
		M.toggle()
	end
	vim.schedule(function()
		local w = pane_win(vim.api.nvim_get_current_tabpage())
		if w then
			vim.api.nvim_set_current_win(w)
		end
	end)
end

function M.cycle(dir)
	local page = current_page()
	local group = {}
	for _, p in ipairs(cfg().pages) do
		if p.group == page.group then
			table.insert(group, p)
		end
	end
	local i = 1
	for k, p in ipairs(group) do
		if p.id == page.id then
			i = k
		end
	end
	local nxt = group[((i - 1 + dir) % #group) + 1]
	local base = base_page()
	if base.id == nxt.id then
		state.override = nil
	else
		state.override = { base = base.id, page = nxt.id }
	end
	render()
end

function M.pick()
	-- keep groups together, in order of each group's first appearance
	local pages, group_rank, pos = vim.deepcopy(cfg().pages), {}, {}
	for i, p in ipairs(pages) do
		group_rank[p.group or ""] = group_rank[p.group or ""] or i
		pos[p.id] = i
	end
	table.sort(pages, function(a, b)
		local ga, gb = group_rank[a.group or ""], group_rank[b.group or ""]
		if ga ~= gb then
			return ga < gb
		end
		return pos[a.id] < pos[b.id]
	end)
	vim.ui.select(pages, {
		prompt = "KeyPin page",
		format_item = function(p)
			return string.format("%-6s › %s%s", p.group or "", p.title or p.id, p.auto and "  (auto)" or "")
		end,
	}, function(p)
		if not p then
			return
		end
		state.pinned = p.id
		state.override = nil
		save_state()
		if not state.enabled then
			M.toggle()
		else
			render()
		end
	end)
end

function M.toggle_follow()
	state.follow = not state.follow
	state.override = nil
	save_state()
	vim.notify("KeyPin auto-follow " .. (state.follow and "on" or "off"))
	render()
end

function M.edit()
	local w = ctx_win()
	if is_pane_win(w) or ANCHORS[vim.bo[vim.api.nvim_win_get_buf(w)].filetype] then
		vim.cmd("wincmd l")
	else
		vim.api.nvim_set_current_win(w)
	end
	vim.cmd("edit " .. vim.fn.fnameescape(PAGES_FILE))
end

function M.run_line()
	local lhs = state.lines[vim.api.nvim_win_get_cursor(0)[1]]
	if not lhs then
		return
	end
	local w = ctx_win()
	if is_pane_win(w) then
		return
	end
	vim.api.nvim_set_current_win(w)
	if lhs:sub(1, 1) == ":" then
		vim.api.nvim_feedkeys(lhs .. " ", "n", false)
	else
		vim.api.nvim_feedkeys(vim.api.nvim_replace_termcodes(lhs, true, true, true), "m", false)
	end
end

function M.reload()
	package.loaded[PAGES_MOD] = nil
	render()
end

-- ── setup ──────────────────────────────────────────────────────────────────

function M.setup()
	load_state()
	local g = vim.api.nvim_create_augroup("KeyPin", { clear = true })

	vim.api.nvim_create_autocmd({ "BufEnter", "WinEnter", "TabEnter", "FileType", "BufWinEnter", "WinClosed" }, {
		group = g,
		callback = function()
			local cur = vim.api.nvim_get_current_win()
			if not is_pane_win(cur) then
				state.ctx_win = cur
			end
			refresh()
		end,
	})

	-- live reload when pages.lua is saved
	vim.api.nvim_create_autocmd("BufWritePost", {
		group = g,
		pattern = PAGES_FILE,
		callback = M.reload,
	})

	-- keep the pane out of saved sessions (sessionoptions has "blank")
	vim.api.nvim_create_autocmd("User", {
		group = g,
		pattern = "SessionSavePre",
		callback = function()
			close_panes(false)
		end,
	})
	vim.api.nvim_create_autocmd("VimLeavePre", {
		group = g,
		callback = function()
			close_panes(false)
		end,
	})
	vim.api.nvim_create_autocmd("User", {
		group = g,
		pattern = "SessionLoadPost",
		callback = function()
			vim.defer_fn(refresh, 50)
		end,
	})

	vim.keymap.set("n", "<leader>kk", M.toggle, { desc = "KeyPin: toggle pane" })
	vim.keymap.set("n", "<leader>kp", M.pick, { desc = "KeyPin: pick page" })
	vim.keymap.set("n", "<leader>ke", M.edit, { desc = "KeyPin: edit pages" })
	vim.keymap.set("n", "<leader>kf", M.focus, { desc = "KeyPin: focus pane" })
	vim.keymap.set("n", "<leader>ka", M.toggle_follow, { desc = "KeyPin: auto-follow on/off (this session)" })
	vim.api.nvim_create_user_command("KeyPin", function(o)
		if o.args == "" then
			M.pick()
		elseif find_page(o.args) then
			state.pinned, state.override = o.args, nil
			save_state()
			render()
		else
			vim.notify("KeyPin: no page " .. o.args, vim.log.levels.WARN)
		end
	end, {
		nargs = "?",
		complete = function()
			return vim.tbl_map(function(p)
				return p.id
			end, cfg().pages)
		end,
	})

	refresh()
end

return M
