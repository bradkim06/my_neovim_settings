---
name: verify-nvim
description: Drive this Neovim config in a disposable tmux-hosted TUI to prove a change works the way the user sees it. Use after editing init.lua, lua/, or lazy-lock.json and before saying the change works, or when an LSP, completion, format-on-save, Telescope, keymap or startup behavior looks wrong.
---

# Verify the Neovim config

`bin/vnv` starts the terminal Neovim inside a private tmux server. That Neovim loads the config of the checkout that holds this skill, which can be a clone or worktree rather than `~/.config/nvim`. You press keys through tmux the way the user types, read the instance's state over its RPC socket, and keep the evidence after teardown.

Every command below runs from the checkout root:

```sh
V=.claude/skills/verify-nvim/bin/vnv
```

## Ground rules

- **Keys drive, RPC reads.** Change editor state only with `vnv keys` and `vnv type`. Keep `vnv lua` chunks to reads: clients, buffer lines, options, picker state. A chunk that calls `feedkeys`, `nvim_exec_autocmds`, a plugin action or a setter proves nothing about the user path.
- **Own your instance.** Drive only the RUN id that `vnv start` printed to you, and end it with `vnv stop`.
- **Shared state stays put.** Plugins, Mason packages and treesitter parsers in `~/.local/share/nvim` are shared with the user, and `lazy-lock.json` is a tracked file that may carry the user's uncommitted edits. `vnv doctor` and `vnv stop` compare all of them against the start snapshot. When they report a change, say so in your report and leave the file as it is for the user to judge.
- **Hardware and network stay untouched.** Leave these out of every run: `<F3>`/`<F4>` (`west build`/`west flash` to a board), `:Lazy` install/update/sync/clean/restore, `:MasonInstall`/`:MasonUpdate`, `:TSInstall`/`:TSUpdate`, `:MarkdownPreview` (opens the Windows browser).
- **VSCode mode is out of reach on purpose.** Starting Neovim with `g:vscode` set lets the VSCode plugin spec install plugins and rewrite `lazy-lock.json`. If you ever must evaluate that branch, pass `--cmd "lua vim.g.vscode=1; package.loaded['plugin-vscode']=true"` and only read values.

## Launch

```sh
RUN=$($V start main.c)          # files are relative to the run's work dir; zero or more
```

`start` refuses to run if any plugin in `lazy-lock.json` is missing from `~/.local/share/nvim/lazy`, because lazy.nvim would install it and rewrite the lock file. Ask the user to run `:Lazy restore` in their own Neovim.
The run still loads plugins, Mason packages and parsers from the user's `~/.local/share/nvim`, and lazy.nvim writes the checkout's own `lazy-lock.json`. Four changes make a start install into that shared state, and the check above misses them:

- **A new plugin spec** that is not in `lazy-lock.json` yet. lazy.nvim clones it and adds it to the lock file. Ask the user to start their own Neovim once first, so the plugin is installed and its lock entry is theirs. Their Neovim reads `~/.config/nvim`, so a spec that exists only in another worktree needs the user to decide how to install it.
- **A new server in the `servers` list** of `lua/plugins/nvim_lspconfig.lua`. mason-lspconfig installs it.
- **A new language in `ensure_installed`** of `lua/plugins/nvim_treesitter.lua`. nvim-treesitter compiles its parser at start.
- **A file whose treesitter parser is missing.** `auto_install` compiles the parser into the shared nvim-treesitter directory. Open only the fixtures' filetypes unless the user agrees.

Then `start`:

1. Creates `$ROOT/$RUN/scratch` and `$ROOT/$RUN/evidence`. `ROOT` is `$VERIFY_NVIM_ROOT`, else `${XDG_STATE_HOME:-~/.local/state}/verify-nvim`.
2. Writes the fixtures below into a fresh git repo, `scratch/work`, which becomes Neovim's cwd.
3. Builds `scratch/config`, a copy of the user's XDG config dir made of symlinks in which `nvim` points at this checkout. Other tools keep their own config: git, clangd, ruff, lazygit.
4. Starts `nvim --listen scratch/nvim.sock -c 'set clipboard='` in a 200x50 tmux pane on socket `verify-nvim-$RUN`, with `XDG_STATE_HOME=scratch/state`. Shada, undo, swap and logs are therefore run-local.
5. Prints RUN once `VimEnter` has finished and every `VeryLazy` plugin is loaded, within 60 s. LSP servers attach after that, asynchronously. Wait for them with `vnv wait`.

If the instance does not become ready, `start` saves the screen to `evidence/start-failure.txt` and exits 1. Run `vnv stop` on the run anyway.

Runs are independent. Several can run at once, and next to the user's own Neovim, because each run has its own tmux server, socket, state and work dir.

Fixtures in `scratch/work`:

| File | Content | Used by |
| --- | --- | --- |
| `main.c` | `add()` defined on line 1, called on line 5 inside `main` | LSP, completion |
| `app.py` | `x = 1` | LSP (pyright) |
| `t.lua` | `local x = 1` / `print(x)` | LSP (lua_ls) |
| `CMakeLists.txt` | minimal project | LSP (neocmake) |
| `notes.md` | `# Neovim notes`, blank, `Neovim body` | LSP (marksman), grep |
| `messy.lua` | `local   y={1,2}` | format on save |
| `trail.txt` | `a  ` (two trailing spaces) | format on save |
| `mixed_cr.txt` | `a\nb\r\n` | CR strip on save |
| `x.patch` | diff whose second line is a single space | format on save |
| `.hidden.txt`, `sub/nested.txt` | one line each | find files |

## Doctor

```sh
$V doctor $RUN
```

This is read-only and exits 1 on any FAIL. It checks:

- the pane runs the nvim this run started;
- the RPC socket answers from the editor server this run started (the TUI is a client of a child `nvim --embed`);
- nvim is 0.11 or newer;
- `stdpath('config')` resolves to this checkout;
- state is run-local and the clipboard is off;
- `:messages` has no errors;
- `VeryLazy` plugins are loaded;
- `lazy-lock.json` is unchanged.

It also prints the checkout HEAD and dirty count, plus a NOTE for every parser or Mason package added since start. Run it right after `start`, and again whenever a step behaves unexpectedly.

If doctor reports that RPC did not answer, Neovim is sitting at a prompt (hit-enter, confirm, more). Run `vnv screen $RUN <name>`, read the prompt, and answer it with keys.

## Drive

- **`vnv keys RUN <keys...>`** uses tmux `send-keys` syntax. Each argument is a key name when it is one (`Enter`, `Escape`, `Tab`, `BSpace`, `C-w`, `F5`) and literal text otherwise. Leader is `,`, so `$V keys $RUN , ,` opens find files. Send a whole mapping in one call, because a lone `,` opens the which-key popup after `timeoutlen`. Write a lone `;` as `'\;'`, because tmux reads a bare `;` argument as a command separator (`vnv type` handles this itself). For a Shift+letter mapping such as `<S-q>`, send the uppercase letter (`Q`). tmux sends `S-q` as `q`, which starts macro recording and leaves Neovim waiting for a register.
- **`vnv type RUN 'text'`** types one character every 80 ms. Use it for anything typed into insert mode, the command line or a picker prompt. `keys -l` delivers the characters in a single terminal write, and nvim-cmp then opens no completion menu. A command looks like `$V keys $RUN :`, then `$V type $RUN 'e app.py'`, then `$V keys $RUN Enter`.
- **`vnv wait RUN '<lua>' [seconds]`** polls every 250 ms until the chunk returns `true`. The default limit is 30 s. Follow every key that starts async work with a wait on its observable end state, rather than a sleep.
- **`vnv lua RUN '<lua>'`** prints the chunk's return value. Tables print through `vim.inspect`, and `nil` prints as `nil`. A Lua error exits 2 with the traceback. An RPC timeout exits 124 and means a prompt is open.

Reads that come up often:

```lua
-- LSP clients on the current buffer
local t = {} for _, c in ipairs(vim.lsp.get_clients({ bufnr = 0 })) do t[#t + 1] = c.name end return table.concat(t, ",")
-- open Telescope picker: title and result count
local p = require("telescope.actions.state").get_current_picker(vim.api.nvim_get_current_buf()) return p.prompt_title .. " " .. p.manager:num_results()
-- completion menu
local t = {} for _, e in ipairs(require("cmp").get_entries()) do t[#t + 1] = e.completion_item.label .. "@" .. e.source.name end return table.concat(t, ",")
-- where am I
return vim.fn.expand("%:t") .. " mode=" .. vim.api.nvim_get_mode().mode .. " modified=" .. tostring(vim.bo.modified)
```

## Evidence

Evidence lives in `$ROOT/$RUN/evidence/`, which `$V path $RUN evidence` prints. `vnv stop` keeps it.

Three kinds of file are written automatically:

- `actions.log` records every `keys`, `type`, `lua`, `wait`, `screen` and `save` call with its time and result.
- `meta.txt` records the checkout, its HEAD and dirty count, and the files opened at start.
- `shared-state-before.txt` and `shared-state-after.txt` hold the lock-file hash, the parser list and the Mason package list.

You add two more:

- **`vnv screen RUN NAME`** saves the visible screen to `NAME.txt`. Take one before and one after each user-visible step.
- **`vnv save RUN NAME -- CMD...`** runs CMD in the work dir and saves the command, its output and its exit code. Use it for side effects on disk, for example `$V save $RUN messy-bytes -- od -c messy.lua`.

A proof meets four standards:

- It goes through the real key path.
- It shows the action and the resulting state.
- It checks side effects on disk next to what the screen shows.
- It covers each entry point the feature map lists. When you skip an entry point, report it as skipped, with the reason.

Report the RUN id, the evidence path, and the feature IDs and entry points you drove.

## Cleanup

```sh
$V stop $RUN
```

`stop` kills only the run's tmux server, then waits up to 10 s for every process started with the run's `XDG_STATE_HOME`: the TUI client, its `nvim --embed` server, the LSP servers and linters it spawned, and daemons that left its process tree, such as prettierd. It force-kills a process only if it outlives the wait. It then compares shared state with the start snapshot, deletes `scratch/` (work dir, state, config links, sockets), keeps `evidence/`, and lists the evidence files. Stop after every failed attempt too.

`$V list` shows each run as UP, gone with scratch left, or stopped. Stop every run you started that is still UP.

## Smoke run

```sh
.claude/skills/verify-nvim/bin/smoke
```

`smoke` starts one instance and runs the core check of every feature file in it, plus regression checks with no feature file yet: options in the second command-line file, cursor restore and its commit-message exception, no auto-wrap of python code or markdown (and `gqq` still wraps), `ip` as Vim's paragraph and `iP` as the parameter, Vim syntax instead of treesitter for files with a line over 10,000 bytes, `<leader>n` onto the same file, `<C-\><C-n>` and `<C-\>` inside the toggleterm float, and the WSL PowerShell paste command (run on a literal, never on the clipboard). The paste check skips when `win32yank.exe` is on PATH, because Neovim then uses win32yank and never runs that command. This machine has had `win32yank.exe` on PATH since 2026-12-08, so here no smoke check covers clipboard paste. It prints one PASS or FAIL line per check and exits 1 on any FAIL, with a screen for each failure in the evidence dir. A full run takes about 40 s. Run it before you report a config change. When you add or change a recipe, change its check in `bin/smoke` too.

## Measure

Two scripts give the numbers behind a speed claim. Run each side at least 5 times, alternating the sides, and report the median and range.

- **`bin/bench CHECKOUT LABEL N [FILE]`** starts the terminal Neovim of CHECKOUT N times, each in a private tmux server with `-i NONE` and a throwaway state dir, and appends one row per run to `./startup.tsv` (or `$BENCH_OUT`). A row holds the ms from launch to `UIEnter` and to the end of `VeryLazy`, lazy.nvim's own startup time, the loaded plugin count and the first `E` message. Per-plugin load times go to `startup.tsv.LABEL.RUN.plugins`. Plugins come from the shared data dir as in `vnv start`, so the same start rules apply. Give FILE as an absolute path: the run starts in a temp dir unless `BENCH_CWD` is set. The time to `UIEnter` includes about 9 ms of harness (tmux server start and `env` exec, timed with a stub in place of nvim), the same on both sides of an A/B.
- **`bin/keylat SOCKET j|type COUNT`** times keys in a running `vnv` instance, with `SOCKET` set to `verify-nvim-$RUN`. It sends each key through tmux, 120 ms apart, and times it until the terminal cursor moves. For `type`, put the instance in insert mode first (`vnv keys $RUN i`). A `j` that scrolls the view without moving the cursor counts as a miss. Most of a small number is the harness: with `cat` in the pane instead of Neovim a typed key takes 4.1 ms, and `nvim --clean` 4 to 5 ms (this machine, 2026-12-09). Subtract that floor to get Neovim's share.

## Isolated install

`bin/iso fresh` proves the config installs from nothing: it unpacks `git archive` of `REV` (default HEAD) into `~/.local/state/verify-nvim-iso/fresh` (or `$ISO_ROOT`), points every XDG dir there through `bin/iso-env`, runs `:Lazy! restore`, waits for the first start to install the Mason servers, tools and parsers, then saves `:messages` of later starts, the full `:checkhealth` and a smoke run of that copy. `bin/iso update` then updates every plugin in a copy and smokes it before and after; `bin/iso all` runs both and checks that the live config, plugin dirs and `lazy-lock.json` did not change. Results go to `evidence/` under that folder (`fresh-smoke.txt`, `fresh-messages-*.txt`, `fresh-checkhealth.txt`, `fresh-commit-check.txt`, `update-table.md`, `update-smoke-new-fails.txt`). It downloads everything again, about 600 MB, and takes about 8 minutes for fresh and 20 for all.

## Feature map

Read [`features/README.md`](features/README.md) and the matching feature file before driving a feature. When a change alters what a feature does or how the user reaches it, update that file in the same change.

## Not covered by this harness

- **The system clipboard.** It is off because the WSL provider would overwrite the user's Windows clipboard. Ask the user before you drive it.
- **The VSCode branch** (`plugin-vscode.lua`, `config/vscode.lua`).
- **Flows that leave the terminal.** These are browser markdown preview and `west` build/flash.
