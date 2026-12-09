-- Loaded with --cmd before the config. Records wall-clock times at UIEnter and
-- after every VeryLazy handler has run, plus lazy.nvim's own numbers, then quits.
local res = vim.g.bench_res
local function now_ms() -- CLOCK_MONOTONIC, same clock as bench-start's t0 (WSL can step the wall clock)
  return vim.uv.hrtime() / 1e6
end
local t_ui
vim.api.nvim_create_autocmd("UIEnter", { once = true, callback = function() t_ui = now_ms() end })
vim.api.nvim_create_autocmd("User", {
  pattern = "VeryLazy",
  once = true,
  callback = function()
    -- two hops so work the VeryLazy handlers scheduled runs first
    vim.schedule(function()
      vim.schedule(function()
        local t_vl = now_ms()
        local st = require("lazy").stats()
        local per = {}
        for _, p in ipairs(require("lazy").plugins()) do
          if p._.loaded and p._.loaded.time then
            per[#per + 1] = string.format("%s=%.2f", p.name, p._.loaded.time / 1e6)
          end
        end
        local errs = vim.api.nvim_exec2("messages", { output = true }).output:match("E%d+:[^\n]*") or ""
        vim.fn.writefile({
          string.format("%.1f\t%.1f\t%.2f\t%d\t%d\t%s", t_ui or -1, t_vl, st.startuptime, st.loaded, st.count, errs),
          table.concat(per, " "),
        }, res)
        vim.cmd("qa!")
      end)
    end)
  end,
})
