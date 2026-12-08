# Find and grep

Telescope finds files by name and searches file contents. Closing a picker leaves the buffer the user came from unchanged.

## Sub-features

- `find-files` makes `<leader><leader>` list files, hidden ones included, without `.git` contents or directories, and opens the chosen one.
- `find-unrestricted` makes `<leader>g` list every file, `.git` contents included.
- `grep-live` makes `<leader>/` show matching lines as the user types.
- `grep-word` makes `<leader>ag` grep the word under the cursor.
- `grep-command` makes `:Grep <word>` open a picker, and closing it leaves the current buffer unmodified.

## How to get to it (user POV)

- Press `,,`, `,g`, `,/` or `,ag` in normal mode.
- Type `:Grep <word>` and press Enter.

## Driving it with vnv

Preconditions:

- A run started with `RUN=$($V start main.c)` and a passing doctor.

- **Find files.** Run `$V keys $RUN , ,` and `$V wait $RUN 'return vim.bo.filetype == "TelescopePrompt"' 10`.
  - The picker chunk in `../SKILL.md` prints `Find Files 11`.
  - The listed results are `.hidden.txt`, `CMakeLists.txt`, `app.py`, `main.c`, `messy.lua`, `mixed_cr.txt`, `notes.md`, `sub/nested.txt`, `t.lua`, `trail.txt` and `x.patch`. There is no `sub` entry and nothing from `.git/`. Read them with `local p = require("telescope.actions.state").get_current_picker(vim.api.nvim_get_current_buf()) local r = {} for e in p.manager:iter() do r[#r + 1] = e.value end table.sort(r) return table.concat(r, ",")`.
  - Save `$V screen $RUN find-files`.
- **Open a result.** Run `$V type $RUN notes`, then `$V wait $RUN 'local p = require("telescope.actions.state").get_current_picker(vim.api.nvim_get_current_buf()) return p ~= nil and p.manager:num_results() == 1' 5`, then `$V keys $RUN Enter`. After that, `$V wait $RUN 'return vim.fn.expand("%:t") == "notes.md"' 5` succeeds.
- **Unrestricted.** Run `$V keys $RUN , g` and wait for `TelescopePrompt` as above. The result list from the same chunk contains `.git/HEAD` as well as the 11 files. Save `$V screen $RUN find-unrestricted`, then run `$V keys $RUN Escape`.
- **Live grep.** Run `$V keys $RUN , /`, wait for `TelescopePrompt`, then `$V type $RUN Neovim`. Wait until `num_results() >= 2`. The title is `Live Grep`, and the entries are `notes.md:1` and `notes.md:3`, read through `e.filename .. ":" .. e.lnum`. Save `$V screen $RUN grep-live`, then run `$V keys $RUN Escape`.
- **Word under cursor.** In `notes.md`, run `$V keys $RUN 3G0` to put the cursor on `Neovim`, then `$V keys $RUN , a g`. The title is `Find Word (Neovim)` with 2 results. Run `$V keys $RUN Escape`.
- **Command.** Read `$V lua $RUN 'return vim.fn.expand("%:t") .. " " .. vim.b.changedtick'`. Run `$V keys $RUN :`, `$V type $RUN 'Grep Neovim'` and `$V keys $RUN Enter`. The picker title is `Find Word (Neovim)` with 2 results, in insert mode. Run `$V keys $RUN Escape` and `$V wait $RUN 'return vim.bo.filetype ~= "TelescopePrompt"' 5`. The same read prints the same file and changedtick, and `vim.bo.modified` is `false`.

## Gotchas

- The preview pane of find files is titled `Grep Preview`. Identify the picker by its prompt title, `Find Files`.
- `<Esc>` in the prompt closes the picker straight from insert mode, because the config maps it to `actions.close`.
- Results arrive asynchronously. Wait on `num_results()`, not on the prompt opening.
- `:Grep` once inserted the word into the user's buffer 50 ms after the picker closed. The changedtick check in the last step guards against that regression.
