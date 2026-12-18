-- ~/.config/nvim/lua/LnVim/tools/hil.lua
--
-- <leader>gcx: deploy the desk HIL tree you are in to the bench (Mac mini +
-- Jetson) and open the bench console full-window in a new tab.
--
-- For now this runs from the avs-hil-desk worktree only (the HIL tooling lives
-- there, uncommitted): `:tcd ~/Code/skywarp/avs_code/avs-hil-desk` first, or open
-- nvim there. Any tree that has deploy/hil/bench works.
--
-- It first runs `bench down` (stops any run on the Mini and the Jetson), so the
-- bench's deploy guard does not refuse over a leftover run. If the deploy still
-- fails, it opens the console anyway so you can see why. <leader>gcX (console
-- only) stops nothing.

local M = {}

local HIL_DESK = vim.fn.expand("~/Code/skywarp/avs_code/avs-hil-desk")

local function hil_tree()
	local top = vim.fn.systemlist({ "git", "-C", vim.fn.getcwd(), "rev-parse", "--show-toplevel" })[1]
	if vim.v.shell_error == 0 and top and vim.fn.executable(top .. "/deploy/hil/bench") == 1 then
		return top
	end
end

function M.deploy_and_console(opts)
	opts = opts or {}
	local tree = hil_tree()
	if not tree then
		vim.notify(
			"HIL: not in a desk HIL tree (no deploy/hil/bench).\nSwitch first:  :tcd " .. HIL_DESK,
			vim.log.levels.WARN
		)
		return
	end

	local script = table.concat({
		"set -u",
		"cd " .. vim.fn.shellescape(tree),
		[[printf '\e[1;36m▶ HIL tree: %s (%s @ %s)\e[0m\n' "$PWD" "$(git branch --show-current)" "$(git rev-parse --short HEAD)"]],
		opts.no_deploy and "true"
			or [[printf '\n\e[1;36m▶ bench down (stop any run on Mini + Jetson)\e[0m\n'
deploy/hil/bench down || printf '\e[33m  ! bench down failed (see above); deploying anyway\e[0m\n'
printf '\n\e[1;36m▶ bench deploy (Jetson + Mini)\e[0m\n'
if deploy/hil/bench deploy; then
  printf '\e[32m  ✓ deployed\e[0m\n'
else
  printf '\e[33m  ! deploy refused or failed (see above); opening the console anyway\e[0m\n'
  sleep 3
fi]],
		[[printf '\n\e[1;36m▶ console\e[0m\n']],
		"exec deploy/hil/bench-tui",
	}, "\n")

	vim.cmd("tabnew")
	local buf = vim.api.nvim_get_current_buf()
	vim.fn.jobstart({ "bash", "-c", script }, {
		term = true,
		cwd = tree,
		on_exit = function(_, code)
			vim.schedule(function()
				-- console quit normally (:q / ZZ): close the tab; otherwise keep the output
				if code == 0 and vim.api.nvim_buf_is_valid(buf) then
					for _, w in ipairs(vim.fn.win_findbuf(buf)) do
						pcall(vim.api.nvim_win_close, w, true)
					end
					pcall(vim.api.nvim_buf_delete, buf, { force = true })
				end
			end)
		end,
	})
	pcall(vim.api.nvim_buf_set_name, buf, "hil://bench-tui")

	-- toggleterm's TermOpen maps <esc> and <C-h/j/k/l> in every terminal; the
	-- console needs Esc (timeline) itself. Drop them for this buffer only.
	vim.schedule(function()
		for _, lhs in ipairs({ "<esc>", "<C-h>", "<C-j>", "<C-k>", "<C-l>" }) do
			pcall(vim.keymap.del, "t", lhs, { buffer = buf })
		end
		vim.cmd("startinsert")
	end)
end

vim.keymap.set("n", "<leader>gcx", M.deploy_and_console, { desc = "HIL: deploy this tree + bench console" })
vim.keymap.set("n", "<leader>gcX", function()
	M.deploy_and_console({ no_deploy = true })
end, { desc = "HIL: bench console only (no deploy)" })
vim.api.nvim_create_user_command("HilDeploy", function()
	M.deploy_and_console()
end, {})
vim.api.nvim_create_user_command("HilConsole", function()
	M.deploy_and_console({ no_deploy = true })
end, {})

return M
