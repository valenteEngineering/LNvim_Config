-- ~/.config/nvim/lua/LnVim/tools/keypin/pages.lua
--
-- KeyPin pages: the pinned key cheat-sheet that sits under NvimTree (or under the
-- octo / diffview file panel in their tabs). Edit freely: saving this file
-- reloads the pane live (<leader>ke, or `e` inside the pane, opens it).
--
-- Page fields:
--   id     unique name, used by `pinned` and the picker
--   group  pages with the same group sit together; <Tab>/<S-Tab> in the pane
--          cycles pages inside the current group
--   title  shown in the pane's top bar
--   auto   optional: show this page automatically while the window you are in
--          matches. { filetype = { ... }, bufname = { lua patterns } }
--          The first matching page in this list wins; otherwise the pinned page shows.
--   keys   list of entries:
--            "<leader>gcr"                 desc is read from the live keymap
--            { "<leader>gcr", "my words" } your own desc
--            { "x", "desc", mode = "v" }   non-normal mode key
--            "# Section"                   section heading
--
-- As you learn a page, delete the lines you no longer need, or move them to a
-- "later" page, so the pane only shows what you are still learning.

return {
	-- page shown when no auto page matches (the picker remembers your last choice)
	pinned = "pr",

	pages = {
		-- ── git ──────────────────────────────────────────────────────────────
		{
			id = "pr",
			group = "git",
			title = "PR review",
			keys = {
				"# Find",
				{ "<leader>gcs", "PRs waiting on my review" },
				{ "<leader>gcl", "list PRs" },
				{ "<leader>gcb", "open PR in browser" },
				{ "<leader>gcm", "read PR rendered + images" },
				"# Review",
				{ "<leader>gcc", "checkout PR (LSP, tests)" },
				{ "<leader>gco", "open diff + threads, no review" },
				{ "<leader>gcr", "start review" },
				{ "<leader>gcR", "resume review" },
				{ "<leader>gcS", "submit review" },
				{ "<leader>gcd", "discard review" },
				"# Diff",
				{ "<leader>gV", "branch vs its PR base" },
				{ "<leader>gU", "local vs remote branch" },
				{ "<leader>gv", "working tree diff" },
				{ "<leader>gh", "file history" },
				{ "<leader>gq", "close diffview" },
				"# HIL (from avs-hil-desk)",
				{ "<leader>gcx", "deploy to bench + console" },
				{ "<leader>gcX", "console only" },
				"# Other",
				{ "<leader>gg", "lazygit" },
				{ "<leader>gb", "toggle line blame" },
				{ ":OctoHost", "switch GHE host" },
			},
		},
		{
			id = "octo-review",
			group = "git",
			title = "Octo: reviewing",
			auto = { bufname = { "^octo://.-/review/" }, filetype = { "octo_panel" } },
			keys = {
				"# Move",
				{ "`q", "next file" },
				{ "~q", "prev file" },
				{ "`u", "next unviewed file" },
				{ "`c", "next hunk" },
				{ "`t", "next thread (loops all files)" },
				{ "~t", "prev thread (loops all files)" },
				"# Comment",
				{ "<localleader>ca", "comment (line / visual)" },
				{ "<localleader>sa", "suggest change" },
				{ "<localleader><space>", "toggle file viewed" },
				"# Panel",
				{ "<localleader>e", "focus files panel" },
				{ "<localleader>b", "hide/show files" },
				{ "gf", "go to file" },
				"# Finish",
				{ "<localleader>vs", "submit review" },
				{ "<localleader>vd", "discard review" },
				{ "<C-c>", "close review tab" },
			},
		},
		{
			id = "octo-submit",
			group = "git",
			title = "Octo: submit window",
			auto = { bufname = { "^octo://.-/submit" } },
			keys = {
				{ "<C-a>", "approve" },
				{ "<C-m>", "comment only" },
				{ "<C-r>", "request changes" },
				{ "<C-c>", "close" },
			},
		},
		{
			id = "octo-pr",
			group = "git",
			title = "Octo: PR page",
			auto = { filetype = { "octo" } },
			keys = {
				"# Look",
				{ "<leader>gcm", "read rendered, full screen" },
				{ "<leader>mr", "toggle markdown rendering" },
				{ "<localleader>pd", "show PR diff" },
				{ "<localleader>pf", "changed files" },
				{ "<localleader>pc", "commits" },
				{ "<C-b>", "open in browser" },
				{ "<C-r>", "reload" },
				"# Talk",
				{ "<localleader>ca", "add comment" },
				{ "<localleader>cr", "reply" },
				{ "`c", "next comment" },
				"# Act",
				{ "<leader>gco", "browse diff + threads" },
				{ "<leader>gcr", "start review" },
				{ "<localleader>po", "checkout PR" },
				{ "<localleader>va", "add reviewer" },
				{ "<localleader>psm", "squash + merge" },
			},
		},
		{
			id = "diffview",
			group = "git",
			title = "Diffview",
			auto = { filetype = { "DiffviewFiles", "DiffviewFileHistory" }, bufname = { "^diffview://" } },
			keys = {
				"# Move",
				{ "<Tab>", "next file" },
				{ "<S-Tab>", "prev file" },
				{ "`c", "next hunk" },
				{ "~c", "prev hunk" },
				"# Panel",
				{ "<leader>e", "focus files panel" },
				{ "<leader>b", "hide/show files" },
				{ "gf", "open file in prev tab" },
				{ "-", "stage/unstage (panel)" },
				{ "X", "restore file (panel)" },
				"# Done",
				{ "g?", "all diffview keys" },
				{ "<leader>gq", "close diffview" },
			},
		},

		-- ── keypin itself ───────────────────────────────────────────────────
		{
			id = "keypin",
			group = "meta",
			title = "KeyPin",
			keys = {
				{ "<leader>kk", "toggle this pane" },
				{ "<leader>kp", "pick pinned page" },
				{ "<leader>ke", "edit pages" },
				{ "<leader>kf", "focus pane" },
				"# Inside the pane",
				{ "<Tab>", "next page in group" },
				{ "<S-Tab>", "prev page in group" },
				{ "<CR>", "run key under cursor" },
				{ "p / e / q", "pick / edit / close" },
				{ "<leader>ka", "auto-follow on/off (session only)" },
			},
		},
	},
}
