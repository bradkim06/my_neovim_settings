-----------------------------------------------------------
-- conform.nvim 플러그인 설정 (lazy.nvim 관리)
-----------------------------------------------------------
local conform_nvim = {
    "stevearc/conform.nvim", -- 포매터 관리 플러그인
}

-----------------------------------------------------------
-- 플러그인 설정 함수
-----------------------------------------------------------
conform_nvim.config = function()
    require("conform").setup({
        -----------------------------------------------------------
        -- 1. 파일 타입별 포매터 설정
        -----------------------------------------------------------
        formatters_by_ft = {
            -- C 및 C++ 파일에 clang_format 사용
            c = { "clang_format" },
            cpp = { "clang_format" },
            arduino = { "clang_format" },
            -- CMake 파일에 cmake_format 사용
            cmake = { "cmake_format" },
            -- 쉘 스크립트 파일에 shfmt 사용 (sh filetype)
            sh = { "shfmt" },
            -- Lua 파일에 stylua 사용
            lua = { "stylua" },
            -- Python 파일: ruff_format이 사용 가능한 경우 사용, 아니면 isort와 black 조합 사용
            python = { "ruff_format" },
            -- Markdown 파일에 prettier 사용
            markdown = { "prettier" },
            -- JSON 및 JSONC 파일: prettierd 우선, 없으면 prettier
            json = { "prettierd", "prettier", stop_after_first = true },
            -- *.jsonc 파일: prettier는 끝 쉼표를 붙이고 jsonls는 그 쉼표를 경고하므로 끝 쉼표 없이 포맷
            jsonc = function(bufnr)
                if vim.api.nvim_buf_get_name(bufnr):match("%.jsonc$") then
                    return { "prettierd_jsonc", "prettier_jsonc", stop_after_first = true }
                end
                return { "prettierd", "prettier", stop_after_first = true }
            end,
            -- "_" 파일 타입: 별도의 포매터가 없는 파일에 대해 trim_whitespace 실행
            -- (패치와 바이너리 제외. 패치의 공백·CR은 내용의 일부)
            ["_"] = function(bufnr)
                local patch_ft = { diff = true, gitsendemail = true, dep3patch = true }
                if patch_ft[vim.bo[bufnr].filetype] or vim.bo[bufnr].binary then
                    return {}
                end
                return { "trim_whitespace" }
            end,
            -- 추가: bash 파일에 shfmt 사용
            bash = { "shfmt" },
            -- 추가: zsh 파일에 shfmt 사용
            zsh = { "shfmt" },
        },

        formatters = {
            -- prettierd는 --옵션=값 형태만 받음 (띄어 쓰면 값을 두 번째 파일 이름으로 읽고 실패)
            prettierd_jsonc = { inherit = "prettierd", append_args = { "--trailing-comma=none" } },
            prettier_jsonc = { inherit = "prettier", prepend_args = { "--trailing-comma", "none" } },
        },

        -----------------------------------------------------------
        -- 2. 저장 후 자동 포맷 설정
        -----------------------------------------------------------
        format_on_save = {
            lsp_format = "fallback",
            async = false, -- ← 동기화
        },

        -----------------------------------------------------------
        -- 3. 로그 및 에러 알림 설정
        -----------------------------------------------------------
        log_level = vim.log.levels.ERROR,
        notify_on_error = true,
    })

    vim.api.nvim_create_user_command("Format", function(args)
        local range = nil
        if args.count ~= -1 then
            local end_line = vim.api.nvim_buf_get_lines(0, args.line2 - 1, args.line2, true)[1]
            range = {
                start = { args.line1, 0 },
                ["end"] = { args.line2, end_line:len() },
            }
        end
        require("conform").format({ async = true, lsp_format = "fallback", range = range })
    end, { range = true })
end

-----------------------------------------------------------
-- conform.nvim 플러그인 반환
-----------------------------------------------------------
return conform_nvim
