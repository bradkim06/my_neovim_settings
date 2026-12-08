# Buffers

`<S-q>` closes every listed buffer except the one the user is in, and keeps buffers with unsaved changes.

## Sub-features

- `buf-only` keeps the current buffer, unnamed ones included, deletes the other listed buffers, and leaves modified ones open.
- `buf-only-keeps-marks` reopens a closed file on the line the cursor was on, because the closed buffers keep their marks.

## How to get to it (user POV)

- Press `<S-q>` in normal mode.
- Type `:BufOnly` and press Enter.

## Driving it with vnv

Preconditions:

- A run started with `RUN=$($V start main.c)` and a passing doctor.

- **Set up.** Press `5G` in `main.c`. Open two more files with `:e t.lua` and `:e notes.md`, typed through `$V keys $RUN :`, `$V type` and `$V keys $RUN Enter`. Modify `notes.md` with `$V keys $RUN o`, `$V type $RUN x` and `$V keys $RUN Escape`. Then open an unnamed buffer with `:enew`.
- **Close the others.** Run `$V keys $RUN Q`. Wait with `$V wait $RUN 'return #vim.tbl_filter(function(b) return vim.bo[b].buflisted end, vim.api.nvim_list_bufs()) == 2' 5`.
- **Check.** List the listed buffers with `local t = {} for _, b in ipairs(vim.api.nvim_list_bufs()) do if vim.bo[b].buflisted then t[#t + 1] = vim.api.nvim_buf_get_name(b) .. (vim.bo[b].modified and "+" or "") end end return "cur=[" .. vim.fn.expand("%") .. "] " .. table.concat(t, ",")`. The current buffer is still the unnamed one, and the only other listed buffer is `notes.md+`. Save `$V screen $RUN buf-only`.
- **Reopen.** Open `main.c` again with `:e main.c`. Then `$V lua $RUN 'return vim.fn.line(".")'` prints `5`.

## Gotchas

- Send `Q`, not `S-q`. tmux delivers `S-q` as `q`, which starts macro recording.
- The old implementation, `%bd|e#|bd#`, reopened the alternate file. From an unnamed buffer it landed in a different file. The check on the unnamed buffer guards against that regression.
- The command closes buffers with `:bdelete`. `nvim_buf_delete` behaves like `:bwipeout` and drops the marks, so the reopened file started on line 1.
