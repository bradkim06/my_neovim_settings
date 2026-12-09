# LSP

Opening a file attaches the language server configured for its filetype, with the settings from `lua/plugins/nvim_lspconfig.lua`, and `gd` jumps to a definition through Telescope.

## Sub-features

- `lsp-startup` attaches clangd, with its configured flags, to the buffer Neovim starts on.
- `lsp-filetypes` attaches exactly one configured server to each later buffer: pyright, lua_ls, neocmake or marksman.
- `lsp-settings` applies per-server settings, such as pyright `diagnosticMode = "openFilesOnly"`.
- `lsp-definition` makes `gd` on a call jump to the definition.

## How to get to it (user POV)

- Run `nvim main.c` in a terminal, which makes it the startup buffer.
- Type `:e <file>` and press Enter, which opens a later buffer.
- Press `gd` on a symbol in normal mode.

## Driving it with vnv

Preconditions:

- A run started with `RUN=$($V start main.c)` and a passing doctor.

- **Startup buffer.** Wait with `$V wait $RUN 'for _, c in ipairs(vim.lsp.get_clients({ bufnr = 0 })) do if c.name == "clangd" and c.initialized then return true end end return false' 30`. Then read `$V lua $RUN 'return table.concat(vim.lsp.get_clients({ bufnr = 0, name = "clangd" })[1].config.cmd, " ")'`. It prints `clangd --background-index --clang-tidy --completion-style=detailed --function-arg-placeholders --fallback-style=none --header-insertion=never`.
- **Definition.** Run `$V keys $RUN 5G0fa` to put the cursor on `add` in line 5, and save `$V screen $RUN lsp-gd-before`. Run `$V keys $RUN g d` and `$V wait $RUN 'return vim.api.nvim_win_get_cursor(0)[1] == 1' 10`. The cursor sits on line 1, column 4, at `add`. Save `$V screen $RUN lsp-gd-after`.
- **Later buffers.** For each pair `app.py`/`pyright`, `t.lua`/`lua_ls`, `CMakeLists.txt`/`neocmake` and `notes.md`/`marksman`:
  - open the file with `$V keys $RUN :`, `$V type $RUN 'e <file>'` and `$V keys $RUN Enter`;
  - wait for `<server>` with the startup chunk above, putting the server name in place of `clangd`;
  - read the client list with the "LSP clients" chunk in `../SKILL.md`. It prints only `<server>`. `t.lua` shows no `stylua` client, and `app.py` shows no `ruff` client.
- **Settings.** Run `$V lua $RUN 'return vim.inspect(vim.lsp.get_clients({ name = "pyright" })[1].config.settings.python.analysis)'`. It shows `diagnosticMode = "openFilesOnly"`, `autoSearchPaths = true` and `useLibraryCodeForTypes = true`.
- **Proof.** Save `$V screen $RUN lsp-clients` on the last buffer. The client reads are in `actions.log`.

## Gotchas

- Wait for `c.initialized`, not just for the client to exist. The recipes were verified with that wait.
- `gd` uses Telescope `lsp_definitions`. With one result, as here, it jumps straight away, without a picker.
- A server installed in Mason but missing from `servers` in `nvim_lspconfig.lua` must not attach, because `automatic_enable = false`. An extra client such as `stylua` or `ruff` is a regression.
- `gr` (references) is in smoke as `lsp-references`; `<leader>ca`, `K`, `]d` and `<leader>rn` are not in this map yet.
