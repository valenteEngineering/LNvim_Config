-- ~/.config/nvim/lua/LnVim/temp/init.lua
-- One-off, personal helpers that aren't part of core LnVim (e.g. aoc.lua).
-- Drop a .lua file in this folder and it is loaded automatically; delete it to
-- remove it. A failing module only warns, so it can't break startup.

local dir = vim.fn.stdpath("config") .. "/lua/LnVim/temp"
for name, kind in vim.fs.dir(dir) do
	local mod = name:match("^(.+)%.lua$")
	if kind == "file" and mod and mod ~= "init" then
		local ok, err = pcall(require, "LnVim.temp." .. mod)
		if not ok then
			vim.notify("LnVim.temp." .. mod .. " failed: " .. err, vim.log.levels.WARN)
		end
	end
end
