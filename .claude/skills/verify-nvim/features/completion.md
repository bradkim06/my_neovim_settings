# Completion

In insert mode, nvim-cmp opens a menu as the user types, with LSP candidates first. `<Tab>` selects and `<CR>` confirms, expanding function arguments as a snippet. On the `:` command line the same menu completes command names.

## Sub-features

- `cmp-auto` opens the menu after two typed characters, with clangd candidates.
- `cmp-tab` makes `<Tab>` select the first candidate when several match.
- `cmp-confirm` makes `<CR>` insert the selected function with argument placeholders.
- `cmp-tab-in-snippet` makes `<Tab>` inside that snippet select the next placeholder, `int b`.
- `cmp-tab-outside-snippet` makes `<Tab>` on another line indent, after the user leaves that snippet with `<Esc>`.
- `cmp-tab-deleted-snippet` makes `<Tab>` stay on a line whose snippet text was removed with `u`, instead of jumping to where the snippet was.
- `cmp-tab-cleared-snippet` makes `<Tab>` indent a line whose snippet was just cleared with `<C-u>` in insert mode.
- `cmp-tab-s-snippet` makes `<Tab>` indent when `S` and `<Tab>` arrive together on a snippet line, as from a macro or `.`.
- `cmp-cmdline` opens the menu on `:` with matching command names, and `<Tab>` fills one in.
- `cmp-cmdline-bang` keeps the menu shut after `:!`. Completing shell commands scans every PATH folder, and on WSL the Windows folders made Nvim hang for about 19 s.

## How to get to it (user POV)

- Type in insert mode in a buffer with an LSP client.
- Type `:` followed by part of a command.

## Driving it with vnv

Preconditions:

- A run started with `RUN=$($V start main.c)`, and clangd initialized on it (see the startup step in `lsp.md`).

- **Open a line.** Run `$V keys $RUN 5G O`. A new line opens above `return add(1, 2);`, inside `main`, in insert mode.
- **Type.** Run `$V type $RUN ad` and `$V wait $RUN 'return require("cmp").visible()' 10`. Read the entries with the "completion menu" chunk in `../SKILL.md`. The first entry is `add@nvim_lsp`. Save `$V screen $RUN cmp-menu`, where the menu lists `add` first.
- **Select.** Run `$V keys $RUN Tab`. Then `$V lua $RUN 'return vim.api.nvim_get_current_line()'` prints `    add`, and the menu stays visible.
- **Confirm.** Run `$V keys $RUN Enter`. Then `$V lua $RUN 'return vim.api.nvim_get_current_line() .. " mode=" .. vim.api.nvim_get_mode().mode'` prints `    add(int a, int b) mode=s`. Select mode means the first placeholder, `int a`, is selected. Save `$V screen $RUN cmp-confirmed`.
- **Next placeholder.** Run `$V keys $RUN Tab`. Then `$V lua $RUN 'return vim.api.nvim_get_mode().mode .. " " .. vim.api.nvim_win_get_cursor(0)[2]'` prints `s 15`: `int b` is selected.
- **Leave the snippet.** Run `$V keys $RUN Escape Escape`, then `$V keys $RUN 1G O Tab`. Then `$V lua $RUN 'return vim.fn.line(".") .. " [" .. vim.api.nvim_get_current_line() .. "]"'` prints `1 [    ]`: the cursor stayed on the new line and `<Tab>` indented it.
- **Restore.** Run `$V keys $RUN Escape` and `$V keys $RUN u u u u`. Then `$V lua $RUN 'return tostring(vim.bo.modified)'` prints `false`.
- **Tab after the undo.** Run `$V keys $RUN 5G A Tab`. Then `$V lua $RUN 'return table.concat(vim.api.nvim_win_get_cursor(0), ",")'` prints `5,21`: the cursor stayed at the end of `    return add(1, 2);`. Run `$V keys $RUN Escape Escape`.
- **Command line.** Run `$V keys $RUN :`, `$V type $RUN chec` and `$V wait $RUN 'return require("cmp").visible()' 5`. The entries are `checkpath@cmdline`, `checktime@cmdline` and `checkhealth@cmdline`. Save `$V screen $RUN cmp-cmdline`. Run `$V keys $RUN Tab`, after which `$V lua $RUN 'return vim.fn.getcmdline()'` prints `checkpath`. Run `$V keys $RUN Escape`.

## Gotchas

- Type with `vnv type`. `vnv keys -l ad` delivers both characters in one terminal write, and the menu then never opens, although a human typing at normal speed gets it.
- nvim-cmp loads on the first `InsertEnter` or `CmdlineEnter`. Before that, `require("cmp")` loads it from the RPC side, which a read must not do. Read cmp state only after the step that enters insert or command-line mode.
- clangd also offers macros from system headers (`BUS_ADRALN`, `SEGV_ADIDERR`), so assert on the first entry, not on the count.
- A single matching candidate makes `<Tab>` confirm at once, without selecting first. With `ad` there are several.
- LuaSnip keeps a snippet active after the user leaves it. `<Tab>` and `<S-Tab>` use `locally_jumpable`, so they jump only while the cursor is on the snippet's lines. With `jumpable`, `<Tab>` anywhere in the buffer jumped back into the old snippet.
- A snippet whose text is removed keeps its rows until LuaSnip checks it, and `<Tab>` on those rows jumped to the removed snippet. `delete_check_events` names when LuaSnip checks: `TextChanged` after `u` or `dd`, `TextChangedI` after `<C-u>` or `<BS>` in insert mode. `InsertEnter` would also cover `S` and `cc`. Without `<C-Space>`, the menu at `cmp-cleared-menu` failed to open in 4 of 4 smoke runs with `InsertEnter`, against 1 of 3 with `TextChanged` alone and 1 of 2 with `TextChanged,TextChangedI`. So `InsertEnter` is left out. `TextChangedI` does fire after `S` once Neovim waits for the next key, but not when `S<Tab>` arrives at once. For that case `<Tab>` and `<S-Tab>` call `unlink_current_if_deleted()` first. It only drops a snippet whose fixed text is gone, so an emptied placeholder is kept. Send `S Tab` in one `$V keys` call to reproduce: with a pause between them the old config passed too.
- The menu at `cmp-cleared-menu` does not always open by itself in smoke, whatever the events. smoke opens it with `<C-Space>`. `cmp-auto` covers the automatic menu.
- `TextChangedI` fires only when no typed keys are waiting. `vnv keys $RUN A C-u Tab` sends all three in one write, so `<Tab>` comes before the check. To drive that case, send each key with its own `vnv keys` and wait 0.3 s between them.
