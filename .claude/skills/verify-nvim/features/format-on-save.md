# Format on save

Saving a buffer runs its conform formatter. A filetype with no formatter gets trailing whitespace trimmed. Diff and binary buffers are left alone. A CR at the end of a line is removed.

## Sub-features

- `fmt-formatter` makes `:w` on Lua run stylua.
- `fmt-trim` makes `:w` on a filetype with no formatter remove trailing spaces.
- `fmt-diff` makes `:w` on a diff keep the space-only context line.
- `fmt-cr` makes `:w` remove a CR at the end of a line in a unix-format buffer.

## How to get to it (user POV)

- Type `:w` and press Enter in a buffer.

## Driving it with vnv

Preconditions:

- A fresh run with unsaved fixtures. Do not reuse a run where these files were already saved.
- `diff.so` exists in `~/.local/share/nvim/lazy/nvim-treesitter/parser/`. Otherwise opening `x.patch` installs it through `auto_install`, and doctor reports a NOTE.

Repeat the four steps below for each `<file>`. The expected bytes after `:w` are:

| Sub-feature | File | Bytes after save |
| --- | --- | --- |
| `fmt-formatter` | `messy.lua` | `local y = { 1, 2 }\n` |
| `fmt-trim` | `trail.txt` | `a\n` |
| `fmt-diff` | `x.patch` | unchanged: `@@ -1,2 +1,2 @@\n \n-a\n+b\n` |
| `fmt-cr` | `mixed_cr.txt` | `a\nb\n` |

- **Open.** Run `$V keys $RUN :`, `$V type $RUN 'e <file>'` and `$V keys $RUN Enter`. Then `$V wait $RUN 'return vim.fn.expand("%:t") == "<file>"' 10`.
- **Before.** Save `$V save $RUN fmt-<file>-before -- od -c <file>`. Read the file's mtime with `M=$($V lua $RUN 'local m = vim.uv.fs_stat(vim.fn.expand("%:p")).mtime return m.sec .. "." .. m.nsec')`.
- **Save.** Run `$V keys $RUN :`, `$V type $RUN w` and `$V keys $RUN Enter`. Then wait for the write itself with `$V wait $RUN "local m = vim.uv.fs_stat(vim.fn.expand('%:p')).mtime return m.sec .. '.' .. m.nsec ~= '$M' and not vim.bo.modified" 10`. Save `$V screen $RUN fmt-<file>-after`. Its last line reads `"<file>" ... written`.
- **After.** Save `$V save $RUN fmt-<file>-after-bytes -- bash -c "cmp <file> <(printf '<expected>') && echo match"`. The output ends with `match` and `exit 0`.

## Gotchas

- `:w` writes even when the buffer is unmodified, so the formatter always runs. For the same reason `not vim.bo.modified` is already true before the write. Wait on the mtime, or `fmt-diff`, whose expected bytes are the original ones, passes without any write having happened.
- A file whose every line ends in CRLF opens with `fileformat=dos` and keeps CRLF on save. Only a mixed file like `mixed_cr.txt` opens as unix and shows the stripped CR.
- stylua and the other formatters come from Mason. If `:messages` shows a conform error, check `~/.local/share/nvim/mason/bin` before blaming the config.
- The binary exemption needs a file opened with `nvim -b` or `:e ++bin`. The table above does not cover it yet.
