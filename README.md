<p align="center">
  <img src="assets/lentil.jpg" width="420" alt="A single, hand-selected lentil">
  <br><sub><i>Fig. 1: a lentil. Artist's impression. Not to scale. Botanists have raised concerns.</i></sub>
</p>

<h1 align="center">Welcome to LNvim</h1>

<p align="center"><i>Small-batch. Hand-crafted. Lovingly over-configured.</i></p>

---

LNvim is a **boutique Neovim configuration**, made by hand one keymap at a time
from ethically sourced Lua. Every plugin was picked by a real person who looked
at the README and said "yes, I will need that someday." Some of them have
sometimes been used since then... most never again.

It is not a distribution. It has no website, no Discord, and no logo except one
lentil. It is a config that grew organically, the way a lentil grows: slowly,
in the dirt, while nobody was watching.

**It runs on the most modern Neovim there is.** Neovim **0.12 or newer is
required**, and it is tested on **0.13**. It uses the native
`vim.lsp.config()` / `vim.lsp.enable()` API, the `main` branch of
nvim-treesitter, and blink.cmp. No `lspconfig.setup{}`, no
`nvim-cmp`, no packer. Those were a simpler time, and we have moved on.

---

## Table of contents

- [Setup](#setup)
- [Language support](#language-support)
- [Plugins](#plugins)
- [Custom tools (made in house)](#custom-tools-made-in-house)
- [Keybindings](#keybindings)
- [Layout](#layout)

---

## Setup

### What you need

| Thing | Why |
|---|---|
| **Neovim ≥ 0.12** (0.13 recommended) | Everything. Older versions break treesitter. |
| git, a C compiler, `tree-sitter` CLI | Plugin installs and treesitter parser builds |
| ripgrep, fd | Telescope find / grep |
| Node.js + npm | Mason LSPs (pyright), markdown-preview, mermaid-cli |
| Rust via rustup | `rust-analyzer`, `rustfmt`, clippy |
| uv (Python) | The venv Neovim uses for Molten / Jupyter |
| deno | peek.nvim markdown preview |
| lazygit, lazydocker, gh | Git UI, Docker UI, GitHub PRs (octo.nvim) |
| glow, ImageMagick, mermaid-cli | Markdown, images and diagrams in the editor |
| direnv, sshfs | Per-project env vars, remote file editing |
| A [Nerd Font](https://www.nerdfonts.com/) | The icons. Otherwise you get tofu. |
| A kitty-graphics terminal (Ghostty, kitty, WezTerm) | Images inline (PR reader, notebooks) |
| Claude Code CLI (optional) | `claudecode.nvim` |

LSPs and formatters (pyright, ruff, lua_ls, clangd, stylua, black, …) are
installed **for you** by Mason. You don't install those by hand.

### The one block

Uses [Homebrew](https://brew.sh), which works on both macOS and Linux. Back up
any existing `~/.config/nvim` first.

```bash
# --- system tools ---------------------------------------------------------
brew install neovim git ripgrep fd tree-sitter-cli node deno uv rustup \
             lazygit lazydocker gh glow imagemagick direnv
brew install --cask font-jetbrains-mono-nerd-font ghostty   # macOS only
# sshfs:  Linux -> sudo apt install sshfs build-essential
#         macOS -> install macFUSE + sshfs from https://macfuse.github.io

# --- language toolchains --------------------------------------------------
rustup default stable
rustup component add rust-analyzer rustfmt clippy
npm install -g @mermaid-js/mermaid-cli

# --- python venv for Molten / Jupyter -------------------------------------
uv venv ~/.local/share/nvim/venv
uv pip install --python ~/.local/share/nvim/venv/bin/python \
    pynvim jupyter_client ipykernel nbformat jupytext pillow cairosvg pyperclip

# --- the config itself ----------------------------------------------------
git clone git@github.com:valenteEngineering/LNvim_Config.git ~/.config/nvim

# --- plugins, parsers, LSPs (headless, go get a coffee) --------------------
nvim --headless "+Lazy! sync" +qa
nvim --headless "+MasonToolsInstallSync" +qa
nvim --headless "+lua require('nvim-treesitter').install({'lua','python','json','bash','markdown','markdown_inline','rust','toml','c','cpp','jsonnet'}):wait(300000)" +qa

# --- sanity check ---------------------------------------------------------
nvim "+checkhealth vim.lsp nvim-treesitter mason conform"
```

Optional: `cargo install aoc-cli` for the Advent of Code helpers, and
`gh auth login` so octo.nvim can see your PRs.

---

## Language support

| Language | LSP | Format on save | Lint | Highlighting |
|---|---|---|---|---|
| Python | `pyright` | `reorder-python-imports` → `black` | `ruff` | ✓ |
| Lua | `lua_ls` | `stylua` | | ✓ |
| C / C++ | `clangd` | `clang-format` | | ✓ |
| Rust | `rust_analyzer` (from rustup), clippy on save | `rustfmt` | clippy | ✓ |
| Jsonnet | `jsonnet_ls` | `jsonnetfmt` | | ✓ |
| Markdown / JSON / Bash / TOML | | | | ✓ |

Mason also installs Java (`jdtls`) and Kotlin servers. They are switched off,
waiting in the cellar for the day someone writes Java again.

Server settings live in `lua/LnVim/lsp/config/<server>.lua`. To add a server,
put its name in the `servers` list in `lua/LnVim/lsp/init.lua`.

---

## Plugins

Managed by [lazy.nvim](https://github.com/folke/lazy.nvim). Every one of them
was hand-picked, like a lentil.

### Editing & completion
| Plugin | What it does |
|---|---|
| [blink.cmp](https://github.com/saghen/blink.cmp) | Completion. Super-tab style. |
| [friendly-snippets](https://github.com/rafamadriz/friendly-snippets) | Snippets for blink |
| [nvim-treesitter](https://github.com/nvim-treesitter/nvim-treesitter) | Syntax trees: highlighting, indent |
| [nvim-treesitter-textobjects](https://github.com/nvim-treesitter/nvim-treesitter-textobjects) | `af` / `if` / `ac` / `ic` text objects |
| [nvim-treesitter-context](https://github.com/nvim-treesitter/nvim-treesitter-context) | Sticky function header at the top |
| [undotree](https://github.com/mbbill/undotree) | Visual undo history |
| [vim-signature](https://github.com/kshenoy/vim-signature) | Shows marks in the gutter |

### LSP, formatting, linting, debugging
| Plugin | What it does |
|---|---|
| [nvim-lspconfig](https://github.com/neovim/nvim-lspconfig) | Server defaults for native `vim.lsp` |
| [mason.nvim](https://github.com/williamboman/mason.nvim) + [mason-lspconfig](https://github.com/williamboman/mason-lspconfig.nvim) + [mason-tool-installer](https://github.com/WhoIsSethDaniel/mason-tool-installer.nvim) | Installs LSPs / formatters / debuggers |
| [conform.nvim](https://github.com/stevearc/conform.nvim) | Format on save |
| [nvim-lint](https://github.com/mfussenegger/nvim-lint) | Linting (ruff) |
| [nvim-dap](https://github.com/mfussenegger/nvim-dap) + [dap-ui](https://github.com/rcarriga/nvim-dap-ui) + [dap-virtual-text](https://github.com/theHamsta/nvim-dap-virtual-text) + [dap-python](https://github.com/mfussenegger/nvim-dap-python) | Debugger |
| [aerial.nvim](https://github.com/stevearc/aerial.nvim) | Symbol outline |

### Navigation & projects
| Plugin | What it does |
|---|---|
| [telescope.nvim](https://github.com/nvim-telescope/telescope.nvim) (+ ui-select) | Fuzzy find everything |
| [harpoon](https://github.com/ThePrimeagen/harpoon) | Pin a few files, jump to them instantly |
| [nvim-tree.lua](https://github.com/nvim-tree/nvim-tree.lua) | File tree |
| [project.nvim](https://github.com/ahmedkhalf/project.nvim) | Auto-cd to project root |
| [neovim-session-manager](https://github.com/Shatur/neovim-session-manager) | Saves / restores sessions |
| [nvim-window-picker](https://github.com/s1n7ax/nvim-window-picker) | Pick a window by letter |
| [windows.nvim](https://github.com/anuvyklack/windows.nvim) | Auto-resize focused window, animated |
| [direnv.vim](https://github.com/direnv/direnv.vim) | Load `.envrc` per project |

### Git & GitHub
| Plugin | What it does |
|---|---|
| [gitsigns.nvim](https://github.com/lewis6991/gitsigns.nvim) | Gutter signs, blame |
| [diffview.nvim](https://github.com/sindrets/diffview.nvim) | Full-tab diffs and file history |
| [lazygit.nvim](https://github.com/kdheepak/lazygit.nvim) | lazygit in a float |
| [octo.nvim](https://github.com/pwntester/octo.nvim) | Review GitHub PRs without leaving nvim |

### Terminals, remote, containers
| Plugin | What it does |
|---|---|
| [toggleterm.nvim](https://github.com/akinsho/toggleterm.nvim) + [toggleterm-manager](https://github.com/ryanmsnyder/toggleterm-manager.nvim) | Terminals: float / split / many |
| [remote-sshfs.nvim](https://github.com/nosduco/remote-sshfs.nvim) | Edit remote hosts over sshfs |
| [conn-manager.nvim](https://github.com/epheien/conn-manager.nvim) | Saved SSH connections |
| [lazydocker.nvim](https://github.com/mgierada/lazydocker.nvim) | lazydocker in a float |
| [claudecode.nvim](https://github.com/coder/claudecode.nvim) + [snacks.nvim](https://github.com/folke/snacks.nvim) | Claude Code inside nvim |

### Notebooks, markdown, pictures
| Plugin | What it does |
|---|---|
| [molten-nvim](https://github.com/benlubas/molten-nvim) | Run Jupyter cells inline |
| [jupytext.nvim](https://github.com/GCBallesteros/jupytext.nvim) | Open `.ipynb` as plain text |
| [quarto-nvim](https://github.com/quarto-dev/quarto-nvim) + [otter.nvim](https://github.com/jmbuhr/otter.nvim) | LSP inside code cells |
| [image.nvim](https://github.com/3rd/image.nvim) | Images in the terminal (kitty protocol) |
| [render-markdown.nvim](https://github.com/MeanderingProgrammer/render-markdown.nvim) | Pretty markdown in the buffer |
| [markdown-preview.nvim](https://github.com/iamcco/markdown-preview.nvim) | Markdown preview in the browser |
| [peek.nvim](https://github.com/toppair/peek.nvim) | Markdown preview, deno-powered |
| [glow.nvim](https://github.com/ellisonleao/glow.nvim) | Markdown preview in a float |

### Looks
| Plugin | What it does |
|---|---|
| [everforest](https://github.com/sainnhe/everforest) | Default colorscheme |
| [cyberdream.nvim](https://github.com/scottmckendry/cyberdream.nvim) | Fallback colorscheme |
| [huez.nvim](https://github.com/vague2k/huez.nvim) | Colorscheme picker |
| [lualine.nvim](https://github.com/nvim-lualine/lualine.nvim) | Status line (with branch + PR number) |
| [which-key.nvim](https://github.com/folke/which-key.nvim) | Pops up what your keys do |
| [nvim-web-devicons](https://github.com/nvim-tree/nvim-web-devicons) | Icons |

---

## Custom tools (made in house)

None of these came from a plugin registry. They live in `lua/LnVim/tools/`
and were made in the same small kitchen as everything else.

| Tool | What it does |
|---|---|
| **KeyPin** (`tools/keypin/`) | A pinned cheat-sheet pane under the file tree that changes page with context (normal editing, diffview, octo review). Edit the pages in `tools/keypin/pages.lua`. |
| **branchpr** (`tools/branchpr.lua`) | Status line shows the branch **and its open PR number** (`feature/foo  #235`). Fetched async and cached. |
| **branchdiff** (`tools/branchdiff.lua`) | Diffview against the right base: this branch vs its PR's base (understands stacked PRs), or vs its own remote copy. Fetches first. |
| **diffnav** (`tools/diffnav.lua`) | `` `c `` / `~c` jump between hunks in any diff window, only while you're in a diff. |
| **octo_threads** (`tools/octo_threads.lua`) | `` `t `` / `~t` jump between PR review threads **across files**, wrapping at the end. |
| **prreader** (`tools/prreader.lua`) | `:PRRead`: the whole PR (description and conversation) as rendered markdown, full screen, **with images inline**. Even GitHub Enterprise images behind SSO. |
| **hil** (`tools/hil.lua`) | Deploy the current tree to the HIL bench and open the bench console in a new tab. |
| **Project build** (`plugins/project.lua`) | `<leader>b` runs the build command from the project's `.nvim-project` JSON. |
| **MermaidPreview** | `:MermaidPreview` renders the current `.mmd` file to SVG and opens it. |
| **OctoHost** | `:OctoHost [host]` points octo at github.com or your GHE host. It also switches automatically on `:cd`. |

### Temp / one-offs (`lua/LnVim/temp/`)

Any `.lua` file dropped in `temp/` is loaded automatically. Delete the file and
it's gone. If one breaks, you get a warning and nvim still starts. This is for
seasonal produce:

| Tool | What it does |
|---|---|
| **aoc** (`temp/aoc.lua`) | Advent of Code. `:Aoc [day] [year]` sets up the day folder and downloads the input and puzzle. `:AocExample` pulls out the example. `:AocRun [true\|false]` runs it, `:AocSubmit [part] [answer]` submits it, `:AocRead` re-downloads the puzzle for part 2. Needs `aoc-cli`. |

---

## Keybindings

Leader is **`<Space>`**. Can't remember any of this? Press `<Space>` and wait;
which-key will tell you. Or open KeyPin with `<Space>kk`.

### Windows & general
| Keys | Action |
|---|---|
| `<C-h/j/k/l>` or `<C-Arrows>` | Move between windows |
| `<C-w>v` / `<C-w>s` | Vertical / horizontal split (windows.nvim) |
| `<leader>p` | Pick a window by letter |
| `n` / `N` / `*` | Search next / prev / word, keeps the cursor centered |
| `<Esc>` or `<leader>nh` | Clear search highlight |
| `<leader>df` | Diff this buffer against a file picked in Telescope |

### Find (Telescope)
| Keys | Action |
|---|---|
| `<leader>ff` / `<leader>fg` | Find files / live grep |
| `<leader>FF` / `<leader>FG` | Same, scoped to a directory you choose |
| `<leader>fb` | Buffers |
| `<leader>fd` | Diagnostics |
| `<leader>fk` | Keymaps |
| `<leader>cc` | Colorschemes |
| `<leader>cd` | Change directory (project hotlist) |
| `<leader>pf` | Find files in this project |

### Harpoon
| Keys | Action |
|---|---|
| `<leader>a` | Add this file |
| `<leader>d` | Remove this file |
| `<C-\>` | Harpoon list (Telescope) |
| `<C-n>` / `<C-s>` | Go to harpoon file 3 / 4 |

### File tree & outline
| Keys | Action |
|---|---|
| `<leader>e` | Focus / toggle NvimTree |
| `<leader>E` | Toggle NvimTree |
| `<leader>st` / `<leader>sf` | Toggle / focus symbol outline (aerial) |

### LSP (when a server is attached)
| Keys | Action |
|---|---|
| `gd` | Go to definition |
| `<leader>gd` | Go to definition in the other window |
| `K` | Hover docs |
| `<leader>vca` | Code action |
| `<leader>vrr` | References |
| `<leader>vrn` | Rename |
| `<leader>vd` | Show diagnostic float |
| `]d` / `[d` | Next / prev diagnostic |
| `<leader>vws` | Workspace symbols |
| `<C-h>` (insert) | Signature help |
| `<Tab>` (insert) | Accept / cycle completion (blink super-tab) |

### Text objects (treesitter)
| Keys | Action |
|---|---|
| `af` / `if` | Around / inside function |
| `ac` / `ic` | Around / inside class |

### Git
| Keys | Action |
|---|---|
| `<leader>gg` | LazyGit |
| `<leader>gb` | Toggle git blame in gutter |
| `<leader>gv` | Diffview: working tree |
| `<leader>gV` | Diffview: branch vs its PR base (else main) |
| `<leader>gU` | Diffview: working tree vs remote branch |
| `<leader>gh` | Diffview: file history |
| `<leader>gq` | Diffview: close |
| `` `c `` / `~c` | Next / prev hunk (in diff windows) |

### GitHub PRs (octo)
| Keys | Action |
|---|---|
| `<leader>gcl` | List PRs |
| `<leader>gcs` | PRs where your review is requested |
| `<leader>gcc` | Checkout PR |
| `<leader>gco` | Open diff + threads (no review) |
| `<leader>gcr` / `<leader>gcR` | Start / resume review |
| `<leader>gcS` / `<leader>gcd` | Submit / discard review |
| `<leader>gcb` | Open PR in browser |
| `<leader>gcm` | Read the PR rendered, full screen (`q` close, `r` reload, `o` browser) |
| `` `t `` / `~t` | Next / prev review thread, across files |

### Terminals
| Keys | Action |
|---|---|
| `<leader>t` | Toggle terminal |
| `<leader>tt` | New terminal in the file's directory |
| `<leader>ft` / `<leader>ht` / `<leader>vt` | Floating / horizontal / vertical terminal |
| `<leader>ld` | Lazydocker |

### Debugging (DAP)
| Keys | Action |
|---|---|
| `<leader>dc` | Start / continue |
| `<leader>db` / `<leader>dB` | Toggle / conditional breakpoint |
| `<leader>do` / `<leader>di` / `<leader>dt` | Step over / into / out |
| `<leader>dh` | Hover variable |
| `<leader>dr` | REPL |
| `<leader>du` | Toggle DAP UI |
| `<leader>dq` | Stop |

### Notebooks (Molten)
| Keys | Action |
|---|---|
| `<leader>mi` | Init kernel |
| `<leader>mn` | Next cell |
| `<leader>rc` / `<leader>ra` | Run current cell / all cells |
| `<leader>rr` | Re-run cell |
| `<leader>rl` | Run current line |
| `<leader>r` (visual) | Run selection |
| `<leader>rd` | Delete cell output |
| `<leader>os` / `<leader>oh` | Show / hide output |
| `<leader>mr` | Toggle markdown rendering |

### Remote (SSHFS)
| Keys | Action |
|---|---|
| `<leader>sc` / `<leader>sd` | Connect / disconnect |
| `<leader>se` | Edit SSH config |

### Claude Code
| Keys | Action |
|---|---|
| `<leader>ac` / `<leader>af` | Toggle / focus Claude |
| `<leader>ar` / `<leader>aC` | Resume / continue session |
| `<leader>ab` | Add current buffer |
| `<leader>as` (visual) | Send selection |
| `<leader>aa` / `<leader>ad` | Accept / deny diff |

### KeyPin
| Keys | Action |
|---|---|
| `<leader>kk` | Toggle cheat-sheet pane |
| `<leader>kf` | Focus it |
| `<leader>kp` | Pick a page |
| `<leader>ke` | Edit the pages |
| `<leader>ka` | Auto-follow context on/off |

### Build, HIL, AoC
| Keys | Action |
|---|---|
| `<leader>b` | Run the project's `.nvim-project` build command |
| `<leader>gcx` | HIL: deploy this tree + open bench console |
| `<leader>gcX` | HIL: bench console only |
| `<leader>xe` / `<leader>xi` | AoC: run on example / real input |

---

## Layout

```
~/.config/nvim
├── init.lua                 → require("LnVim")
├── assets/lentil.jpg        → the mascot. do not remove the mascot.
└── lua/LnVim
    ├── init.lua             → load order, colors, autocmds
    ├── lazy.lua             → every plugin spec
    ├── remap.lua / set.lua  → global keys / options
    ├── lsp/                 → servers, attach keys, conform, lint
    │   └── config/          → per-server settings
    ├── plugins/             → per-plugin setup
    ├── tools/               → in-house tools (see above)
    └── temp/                → one-offs, auto-loaded
```

<p align="center"><sub>Grown in small batches. No two lentils are alike.</sub></p>
