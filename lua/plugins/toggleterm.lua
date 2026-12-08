-- lua/plugins/toggleterm.lua
return {
    "akinsho/toggleterm.nvim",
    version = "*",
    event = "VeryLazy",
    config = function()
        require("toggleterm").setup({
            size = 20,
            open_mapping = [[<c-\>]], -- Ctrl + \ 로 토글 (원하는 키로 변경 가능)
            hide_numbers = true,
            shade_filetypes = {},
            shade_terminals = true,
            shading_factor = 2,
            start_in_insert = true,
            insert_mappings = true,
            persist_size = true,
            direction = "float", -- 플로팅 창으로 열기
            close_on_exit = true,
            shell = vim.o.shell,
            float_opts = {
                border = "curved",
                winblend = 0,
            },
        })

        -- lspsaga에서 사용하던 <leader>t 키매핑 설정
        local opts = { noremap = true, silent = true, desc = "Toggle Terminal" }
        vim.keymap.set("n", "<leader>t", "<cmd>ToggleTerm<cr>", opts)
        -- 터미널 안에서 <C-\><C-n>(노멀 모드로 나가기), <C-\><C-o>(노멀 모드 명령 하나)가
        -- <C-\> 토글에 먹히지 않게 함 (<C-\>만 누르면 다음 키를 timeoutlen=400ms 기다린 뒤 토글)
        vim.keymap.set("t", "<C-\\><C-n>", "<C-\\><C-n>", { desc = "Terminal normal mode" })
        vim.keymap.set("t", "<C-\\><C-o>", "<C-\\><C-o>", { desc = "Terminal one normal command" })
    end,
}
