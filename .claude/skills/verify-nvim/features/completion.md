# Completion

In insert mode, nvim-cmp opens a menu as the user types, with LSP candidates first. `<Tab>` selects and `<CR>` confirms, expanding function arguments as a snippet. On the `:` command line the same menu completes command names.

## Sub-features

- `cmp-auto` opens the menu after two typed characters, with clangd candidates.
- `cmp-tab` makes `<Tab>` select the first candidate when several match.
- `cmp-confirm` makes `<CR>` insert the selected function with argument placeholders.
- `cmp-cmdline` opens the menu on `:` with matching command names, and `<Tab>` fills one in.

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
- **Restore.** Run `$V keys $RUN Escape Escape` and `$V keys $RUN u u u`. Then `$V lua $RUN 'return tostring(vim.bo.modified)'` prints `false`.
- **Command line.** Run `$V keys $RUN :`, `$V type $RUN chec` and `$V wait $RUN 'return require("cmp").visible()' 5`. The entries are `checkpath@cmdline`, `checktime@cmdline` and `checkhealth@cmdline`. Save `$V screen $RUN cmp-cmdline`. Run `$V keys $RUN Tab`, after which `$V lua $RUN 'return vim.fn.getcmdline()'` prints `checkpath`. Run `$V keys $RUN Escape`.

## Gotchas

- Type with `vnv type`. `vnv keys -l ad` delivers both characters in one terminal write, and the menu then never opens, although a human typing at normal speed gets it.
- nvim-cmp loads on the first `InsertEnter` or `CmdlineEnter`. Before that, `require("cmp")` loads it from the RPC side, which a read must not do. Read cmp state only after the step that enters insert or command-line mode.
- clangd also offers macros from system headers (`BUS_ADRALN`, `SEGV_ADIDERR`), so assert on the first entry, not on the count.
- A single matching candidate makes `<Tab>` confirm at once, without selecting first. With `ad` there are several.
