# Startup and health

Neovim starts on a file with no error messages, every `VeryLazy` plugin loads, and `:checkhealth` reports no ERROR and only the warnings listed below as known.

## Sub-features

- `start-clean` starts on a file with an empty error list in `:messages`.
- `start-lazy` loads every `VeryLazy` plugin after `UIEnter`.
- `start-second-arg` gives the second file on the command line the same options from `lua/config/basic.lua` as the first.
- `health-no-error` makes `:checkhealth` report zero ERROR lines.
- `health-known-warnings` makes `:checkhealth` report only the known warnings.

## How to get to it (user POV)

- Run `nvim <file>` in a terminal.
- Type `:checkhealth` and press Enter.

## Driving it with vnv

Preconditions:

- No run is needed beforehand. This feature starts its own.

- **Start.** Run `RUN=$($V start main.c)`. It prints the RUN id, which means `start-lazy` holds.
- **Clean start.** Run `$V doctor $RUN`. The lines `PASS no errors in :messages` and `PASS VeryLazy plugins loaded` appear. Save `$V screen $RUN startup-start`.
- **Second file.** Start a separate run with `RUN2=$($V start main.c t.lua)`. Open `t.lua` with `$V keys $RUN2 :`, `$V type $RUN2 'e t.lua'` and `$V keys $RUN2 Enter`. Then `$V lua $RUN2 'return vim.bo.shiftwidth .. " " .. vim.bo.textwidth .. " " .. tostring(vim.bo.undofile)'` prints `4 80 true`. Stop it with `$V stop $RUN2`. With `config.basic` loaded after the plugins it printed `8 0 false`.
- **Open health.** Run `$V keys $RUN :`, `$V type $RUN checkhealth` and `$V keys $RUN Enter`. Then wait with `$V wait $RUN 'return vim.bo.filetype == "checkhealth" and vim.api.nvim_buf_line_count(0) > 50' 120`. A new tab shows the health report.
- **Count.** Run the chunk below. It prints `errors=0` and the warning list.

  ```lua
  local e, out, cur = 0, {}, "?"
  for _, l in ipairs(vim.api.nvim_buf_get_lines(0, 0, -1, false)) do
    local s = l:match("^(%S[%w%._%-]*):")
    if s then cur = s end
    if l:match("^%s*%- ") and l:find("ERROR") then e = e + 1 end
    if l:match("^%s*%- ") and l:find("WARNING") then out[#out + 1] = cur .. " | " .. l:gsub("^%s*%- ", ""):sub(1, 80) end
  end
  return "errors=" .. e .. " warnings=" .. #out .. "\n" .. table.concat(out, "\n")
  ```

- **Proof.** Save `$V screen $RUN startup-health`. The `lua` result is also in `actions.log`.

Known warnings, observed 2026-12-08. These 18 came up in a run that opened `main.c` and the format fixtures:

- 11 from `mason`: Go, cargo, luarocks, Ruby, RubyGem, Composer, PHP, javac, java, julia and pip are not available.
- 1 from `nvim-treesitter`: the `tree-sitter` CLI is not found.
- 5 from `which-key`: `mini.icons` is missing, and four mappings overlap (`gc`, `gb`, `yS`, `ys`).
- 1 from `vim.health`: true color could not be detected. The harness causes this one: its tmux session has no attached terminal to report RGB support.

Two more came up in a run that had also opened `app.py`, `t.lua`, `CMakeLists.txt` and `notes.md`. Their trigger has not been isolated:

- 1 from `vim.deprecated`: `vim.validate`.
- 1 from `vim.lsp`: libuv-watchdirs. Gone since inotify-tools was installed on 2026-12-08: the LSP file watcher now uses `inotifywait`.

One more comes up once completion has run in `app.py`: `vim.str_byteindex` is deprecated. nvim-cmp calls it (`cmp/utils/misc.lua`, `cmp/types/lsp.lua`), on the pyright path but not on the clangd one.

A warning outside this list is a regression unless the change under test explains it.

## Gotchas

- `:checkhealth` covers only plugins that are loaded. Plugins that load on a command, such as diffview and sniprun, add their own warnings only after they are loaded. Leave them unloaded so the count stays comparable.
- `:checkhealth` blocks Neovim for several seconds. `vnv lua` calls time out meanwhile, so use `vnv wait`.
- A `vim.health` warning about focus-events means the tmux harness config lost `focus-events on`.
