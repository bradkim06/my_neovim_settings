# Neovim config verification map

This directory is the maintained source for verifying what the user experiences in this Neovim config. Read this index first, then use the matching feature file as the recipe. `V` means `.claude/skills/verify-nvim/bin/vnv` run from the checkout root, and `RUN` is the id `$V start` printed.

## Baseline preconditions

- Start the run with `RUN=$($V start <file>)` on fresh fixtures. The fixture table is in `../SKILL.md`.
- `$V doctor $RUN` prints `doctor: OK`.
- Keep one feature per run when a recipe edits fixtures, or restore them with `u` before the next recipe. Saved files stay changed on disk.

## Driving conventions

- Type into insert mode, the command line and picker prompts with `$V type`. Send key names and mappings with `$V keys`.
- Open a file the way the user does: `$V keys $RUN :`, then `$V type $RUN 'e <file>'`, then `$V keys $RUN Enter`.
- After each key that starts async work, `$V wait` for the end state named in the recipe.
- Read state with `$V lua`, never change it there.

## Proof and skip reporting

- Save a `$V screen` before and after every user-visible step, and name it `<feature>-<step>`.
- Disk side effects get a `$V save ... -- od -c <file>` or `cmp` against the expected bytes.
- Record the feature ID and the entry point next to each artifact name in your report.
- Report an entry point you did not drive as skipped, with the unmet precondition. Do not count it as verified through another path.

## Feature entry contract

Each feature file has an H1 title and one paragraph on the user-visible behavior, then exactly four H2 sections in this order: `Sub-features`, `How to get to it (user POV)`, `Driving it with vnv` (starts with `Preconditions:`), and `Gotchas`.

## Features

- [Startup and health](./startup-health.md) covers a clean start and `:checkhealth` with no ERROR and only the known warnings.
- [LSP](./lsp.md) covers which server attaches to each filetype with the configured settings, plus jump to definition.
- [Completion](./completion.md) covers the insert-mode menu from clangd, Tab and Enter confirmation, and `:` command-line completion.
- [Format on save](./format-on-save.md) covers conform formatters, the whitespace-trim fallback, the diff exemption and CR stripping.
- [Find and grep](./find-and-grep.md) covers Telescope find files, live grep and `:Grep`.
- [Buffers](./buffers.md) covers `<S-q>` closing the other buffers.

## Not yet mapped

lint (nvim-lint for cmake and markdown; smoke checks only that markdownlint runs below a markdownlint config and not without one), render-markdown split preview (`<leader>mp`, `<leader>mr`), floating terminal (`<C-\>`, `<leader>t`), git (gitsigns hunks, `<F2>` lazygit, diffview), editing plugins (Comment, surround, autopairs, neogen), treesitter text objects, buffer keymaps (`<Tab>`, `<leader>q`, `<leader>n`), `<F5>`/`<F6>` date insert.
