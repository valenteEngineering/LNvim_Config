-- ~/.config/nvim/lua/LnVim/tools/aoc.lua
-- Advent of Code helpers, backed by aoc-cli (cargo install aoc-cli).
-- Session token lives in ~/.adventofcode.session

local root = vim.fn.expand("~/Code/adventOfCode")
local venv_python = root .. "/.venv/bin/python"

-- cargo installs to ~/.cargo/bin, which may not be on PATH if nvim was started
-- from a GUI or an old shell, so make sure it is
local cargo_bin = vim.fn.expand("~/.cargo/bin")
if not vim.env.PATH:find(cargo_bin, 1, true) then
	vim.env.PATH = cargo_bin .. ":" .. vim.env.PATH
end

local function has_aoc()
	if vim.fn.executable("aoc") == 1 then
		return true
	end
	vim.notify("aoc-cli not found: cargo install aoc-cli", vim.log.levels.ERROR)
	return false
end

-- The day folder for the current buffer, then cwd, then the last day folder used
-- (so commands still work while editing lib/ from the repo root)
local last_day = nil

local function day_dir()
	for _, dir in ipairs({ vim.fn.expand("%:p:h"), vim.fn.getcwd() }) do
		if dir:match("%d%d%d%d/day%d%d$") then
			last_day = dir
			return dir
		end
	end
	return last_day
end

-- Remember the day whenever a file inside a day folder is opened
vim.api.nvim_create_autocmd("BufEnter", {
	pattern = root .. "/*/day*/*",
	callback = day_dir,
	desc = "AoC: remember last day folder",
})

-- All fenced code blocks in puzzle.md, each as { lines = {...}, start = line_nr }
local function code_blocks(lines)
	local blocks, cur = {}, nil
	for i, line in ipairs(lines) do
		if line:match("^%s*```") then
			if cur then
				-- AoC <pre> blocks end with a newline, which shows up as a trailing blank line
				while #cur.lines > 0 and cur.lines[#cur.lines] == "" do
					table.remove(cur.lines)
				end
				table.insert(blocks, cur)
				cur = nil
			else
				cur = { lines = {}, start = i }
			end
		elseif cur then
			table.insert(cur.lines, line)
		end
	end
	return blocks
end

-- Write a code block from puzzle.md to example.txt.
-- n = nil picks the first block introduced by "example" in the lines just above it,
-- falling back to the first block; n = 2 picks the 2nd block, etc.
local function extract_example(dir, n)
	local puzzle = dir .. "/puzzle.md"
	if not vim.uv.fs_stat(puzzle) then
		vim.notify("No puzzle.md in " .. dir, vim.log.levels.ERROR)
		return
	end
	local lines = vim.fn.readfile(puzzle)
	local blocks = code_blocks(lines)
	if #blocks == 0 then
		vim.notify("No code blocks found in puzzle.md", vim.log.levels.WARN)
		return
	end

	local idx = n
	if n then
		local block = blocks[n]
		if not block then
			vim.notify(string.format("puzzle.md only has %d code block(s)", #blocks), vim.log.levels.ERROR)
			return
		end
	else
		for i, b in ipairs(blocks) do
			local above = table.concat(lines, " ", math.max(1, b.start - 3), b.start - 1)
			if above:lower():find("example") then
				idx = i
				break
			end
		end
		idx = idx or 1
	end

	local block = blocks[idx]
	vim.fn.writefile(block.lines, dir .. "/example.txt")
	vim.notify(string.format("example.txt: %d lines (block %d of %d)", #block.lines, idx, #blocks))
end

-- Expected example answers, one per part: AoC bolds answers as <code><em>, which aoc-cli renders
-- as `*186276*`. Intermediate values are bolded too, so take the last one in each part's text,
-- stopping at its answer box ("Answer:" / "Your puzzle answer was").
local function example_answers(lines)
	local parts, cur, closed = { {} }, 1, false
	for _, line in ipairs(lines) do
		if line:find("%-%-%- Part Two %-%-%-") then
			cur, closed = 2, false
			parts[2] = {}
		elseif line:match("^Answer:") or line:match("^Your puzzle answer was") then
			closed = true
		elseif not closed then
			table.insert(parts[cur], line)
		end
	end

	local answers = {}
	for i, part in ipairs(parts) do
		local text = table.concat(part, "\n")
		local best, best_pos
		-- `*x*` and *`x`* both appear; the second can't start with a space/comma, or it would
		-- match the gap between two answers ("*`, `*")
		for _, pat in ipairs({ "`%*([^`]-)%*`", "%*`([^`%s,][^`]-)`%*" }) do
			local pos = 1
			while true do
				local s, e, cap = text:find(pat, pos)
				if not s then
					break
				end
				if not best_pos or s > best_pos then
					best, best_pos = cap, s
				end
				pos = e + 1
			end
		end
		answers[i] = best
	end
	return answers
end

-- Write example.answers ("1: 186276" / "2: ...") from puzzle.md
local function write_answers(dir)
	local puzzle = dir .. "/puzzle.md"
	if not vim.uv.fs_stat(puzzle) then
		return
	end
	local answers = example_answers(vim.fn.readfile(puzzle))
	vim.fn.writefile({ "1: " .. (answers[1] or ""), "2: " .. (answers[2] or "") }, dir .. "/example.answers")
end

local function read_answers(dir)
	local answers = {}
	local path = dir .. "/example.answers"
	if vim.uv.fs_stat(path) then
		for _, line in ipairs(vim.fn.readfile(path)) do
			local part, answer = line:match("^(%d+):%s*(.-)%s*$")
			if part and answer ~= "" then
				answers[tonumber(part)] = answer
			end
		end
	end
	return answers
end

-- :Aoc [day] [year] -> creates YEAR/dayNN, cds the tab into it, downloads input + puzzle,
-- and extracts the example into example.txt (+ expected answers into example.answers)
vim.api.nvim_create_user_command("Aoc", function(o)
	if not has_aoc() then
		return
	end
	-- Puzzles unlock at midnight EST (UTC-5), so default to the date there, not local time
	local est = os.time() - 5 * 3600
	local day = tonumber(o.fargs[1]) or tonumber(os.date("!%d", est))
	local year = o.fargs[2] or os.date("!%Y", est)
	local dir = string.format("%s/%s/day%02d", root, year, day)
	vim.fn.mkdir(dir, "p")
	vim.cmd.tcd(dir)
	last_day = dir
	vim.system(
		{ "aoc", "download", "-d", tostring(day), "-y", year, "-i", "input.txt", "-p", "puzzle.md", "-o" },
		{ cwd = dir },
		vim.schedule_wrap(function(r)
			if r.code ~= 0 then
				vim.notify(r.stderr, vim.log.levels.ERROR)
				return
			end
			vim.notify(string.format("AoC %s day %d ready", year, day))
			-- Don't clobber an example you've already edited
			if not vim.uv.fs_stat(dir .. "/example.txt") then
				extract_example(dir)
			end
			write_answers(dir)
			vim.cmd.edit(dir .. "/puzzle.md")
		end)
	)
end, { nargs = "*", desc = "AoC: set up day folder and download input/puzzle" })

-- :AocExample [n] -> (re)write example.txt from puzzle.md, optionally the nth code block
vim.api.nvim_create_user_command("AocExample", function(o)
	local dir = day_dir()
	if not dir then
		vim.notify("Not in a YEAR/dayNN folder (run :Aoc first)", vim.log.levels.ERROR)
		return
	end
	extract_example(dir, tonumber(o.args))
	write_answers(dir)
end, { nargs = "?", desc = "AoC: extract example (+ expected answers) from puzzle.md" })

-- :AocSubmit [part] [answer]
--   no args  -> runs `solution.py false`, takes the "Part N: <answer>" line for the current part
--               (part 2 once puzzle.md has Part Two, else part 1) and submits it
--   part     -> same, but for the given part
--   part ans -> submits ans directly
vim.api.nvim_create_user_command("AocSubmit", function(o)
	if not has_aoc() then
		return
	end
	local dir = day_dir()
	if not dir then
		vim.notify("Not in a YEAR/dayNN folder (run :Aoc first)", vim.log.levels.ERROR)
		return
	end
	local year, day = dir:match("(%d%d%d%d)/day(%d%d)$")
	day = tostring(tonumber(day))

	local part = tonumber(o.fargs[1])
	if not part then
		local puzzle = dir .. "/puzzle.md"
		local text = vim.uv.fs_stat(puzzle) and table.concat(vim.fn.readfile(puzzle), "\n") or ""
		part = text:find("%-%-%- Part Two %-%-%-") and 2 or 1
	end

	local function submit(answer)
		vim.notify(string.format("Submitting part %d: %s", part, answer))
		vim.system(
			{ "aoc", "submit", "-d", day, "-y", year, tostring(part), answer },
			{},
			vim.schedule_wrap(function(r)
				vim.notify(r.stdout .. r.stderr, r.code == 0 and vim.log.levels.INFO or vim.log.levels.ERROR)
			end)
		)
	end

	if o.fargs[2] then
		submit(o.fargs[2])
		return
	end

	vim.cmd("silent! wall")
	vim.system(
		{ venv_python, "solution.py", "false" },
		{ cwd = dir },
		vim.schedule_wrap(function(r)
			if r.code ~= 0 then
				vim.notify("solution.py failed:\n" .. r.stderr, vim.log.levels.ERROR)
				return
			end
			local answer
			for line in r.stdout:gmatch("[^\n]+") do
				local p, a = line:match("^Part (%d):%s*(.-)%s*$")
				if tonumber(p) == part and a ~= "" then
					answer = a
				end
			end
			if not answer then
				vim.notify(string.format("No \"Part %d: <answer>\" line in output", part), vim.log.levels.ERROR)
				return
			end
			submit(answer)
		end)
	)
end, { nargs = "*", desc = "AoC: run solution on input and submit (or: part [answer])" })

-- :AocRead -> re-download puzzle.md (e.g. after part 1 is solved, to get part 2)
vim.api.nvim_create_user_command("AocRead", function()
	if not has_aoc() then
		return
	end
	local dir = day_dir()
	if not dir then
		vim.notify("Not in a YEAR/dayNN folder (run :Aoc first)", vim.log.levels.ERROR)
		return
	end
	local year, day = dir:match("(%d%d%d%d)/day(%d%d)$")
	vim.system(
		{ "aoc", "download", "-P", "-o", "-d", tostring(tonumber(day)), "-y", year, "-p", "puzzle.md" },
		{ cwd = dir },
		vim.schedule_wrap(function(r)
			if r.code ~= 0 then
				vim.notify(r.stderr, vim.log.levels.ERROR)
				return
			end
			write_answers(dir) -- picks up the part 2 expected answer
			vim.cmd.edit({ args = { dir .. "/puzzle.md" }, bang = true })
		end)
	)
end, { desc = "AoC: refresh puzzle description" })

-- Run `solution.py true|false` from the day folder with the repo's uv venv (so lib/ modules
-- import), streaming output into a bottom split. sys.argv[1] is "true" for the example,
-- "false" for the real input; the script picks the file. On the example, lines printed as
-- "Part 1: <answer>" are checked against example.answers.
-- Reuses one output split so repeated runs don't pile up.
local run_buf = nil

-- Append job output; data[1] continues the buffer's last (partial) line
local function append(buf, data)
	if not vim.api.nvim_buf_is_valid(buf) then
		return
	end
	local last = vim.api.nvim_buf_line_count(buf)
	data = vim.deepcopy(data)
	data[1] = vim.api.nvim_buf_get_lines(buf, last - 1, last, false)[1] .. data[1]
	vim.api.nvim_buf_set_lines(buf, last - 1, last, false, data)
end

local function check_lines(buf, expected)
	local got = {}
	for _, line in ipairs(vim.api.nvim_buf_get_lines(buf, 0, -1, false)) do
		local part, answer = line:match("^Part (%d+):%s*(.-)%s*$")
		if part then
			got[tonumber(part)] = answer
		end
	end
	-- example.answers can hold any number of parts (e.g. one test per example line)
	local last = 0
	for part in pairs(expected) do
		last = math.max(last, part)
	end
	for part in pairs(got) do
		last = math.max(last, part)
	end
	local out = {}
	for part = 1, last do
		local want, have = expected[part], got[part]
		if want and have then
			table.insert(out, string.format("Part %d: %s %s", part, have, have == want and "✅" or ("❌ expected " .. want)))
		elseif want then
			table.insert(out, string.format("Part %d: expected %s", part, want))
		end
	end
	return out
end

local function run(example)
	local label = example and "example" or "input"
	local dir = day_dir()
	if not dir or not vim.uv.fs_stat(dir .. "/solution.py") then
		vim.notify("No solution.py in this day folder", vim.log.levels.ERROR)
		return
	end
	if not vim.uv.fs_stat(venv_python) then
		vim.notify("No venv: run `uv sync` in " .. root, vim.log.levels.ERROR)
		return
	end
	vim.cmd("silent! wall")
	if run_buf and vim.api.nvim_buf_is_valid(run_buf) then
		vim.api.nvim_buf_delete(run_buf, { force = true })
	end
	vim.cmd("botright 12new")
	local buf = vim.api.nvim_get_current_buf()
	run_buf = buf
	vim.bo[buf].buftype = "nofile"
	vim.bo[buf].bufhidden = "wipe"
	vim.bo[buf].swapfile = false
	vim.api.nvim_buf_set_name(buf, "aoc://" .. label)
	vim.cmd.wincmd("p")

	local start = vim.uv.hrtime()
	local on_output = function(_, data)
		append(buf, data)
	end
	-- -u: unbuffered, so prints show up live
	vim.fn.jobstart({ venv_python, "-u", "solution.py", tostring(example) }, {
		cwd = dir,
		on_stdout = on_output,
		on_stderr = on_output,
		on_exit = function(_, code)
			if not vim.api.nvim_buf_is_valid(buf) then
				return
			end
			local footer = { "", string.format("── %s · %.2fs%s", label, (vim.uv.hrtime() - start) / 1e9, code ~= 0 and (" · exit " .. code) or "") }
			if example then
				vim.list_extend(footer, check_lines(buf, read_answers(dir)))
			end
			append(buf, footer)
		end,
	})
end

-- :AocRun [true|false] -> true runs on the example, default false (real input)
vim.api.nvim_create_user_command("AocRun", function(o)
	run(o.args == "true")
end, {
	nargs = "?",
	complete = function()
		return { "true", "false" }
	end,
	desc = "AoC: run solution.py (true = example, false = input)",
})

vim.keymap.set("n", "<leader>xe", function()
	run(true)
end, { desc = "AoC: run on example" })
vim.keymap.set("n", "<leader>xi", function()
	run(false)
end, { desc = "AoC: run on input" })
