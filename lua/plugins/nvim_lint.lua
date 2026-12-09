-----------------------------------------------------------
-- nvim-lint 플러그인 설정 (lazy.nvim 관리)
-----------------------------------------------------------
local nvim_lint = {
    "mfussenegger/nvim-lint", -- 코드 린팅을 위한 플러그인
    config = function()
        -------------------------------------------------------
        -- 1. 파일 유형별 린터 설정
        -------------------------------------------------------
        -- 각 파일 유형에 대해 사용할 린터를 지정합니다.
        -- 예: CMake 파일은 cmake_lint, Markdown 파일은 markdownlint 사용
        require("lint").linters_by_ft = {
            cmake = { "cmake_lint" },
            markdown = { "markdownlint" },
        }

        -------------------------------------------------------
        -- 2. 자동 린팅 실행 설정
        -------------------------------------------------------
        -- 파일을 저장(BufWritePost)하거나 읽을 때(BufRead) 린터를 실행하도록 자동 명령을 생성합니다.
        -- markdownlint는 저장소에 설정 파일이 있을 때만, 그 폴더에서 실행 (설정 파일을 그 폴더에서만 찾음).
        -- 설정이 없으면 기본 규칙이 80자 넘는 줄과 표 칸 모양을 문서마다 수백 개 경고함
        -- (마크다운은 자동 줄바꿈을 끔: config/basic.lua)
        -- ignore_errors: 린터가 아직 설치 중이면 (nvim_lspconfig.lua) 실행 실패를 오류 창으로 띄우지 않음
        local markdownlint_configs = {
            ".markdownlint.jsonc",
            ".markdownlint.json",
            ".markdownlint.yaml",
            ".markdownlint.yml",
            ".markdownlintrc",
        }
        vim.api.nvim_create_autocmd({ "BufWritePost", "BufRead" }, {
            group = vim.api.nvim_create_augroup("NvimLint", { clear = true }),
            callback = function(args)
                if vim.bo[args.buf].filetype == "markdown" then
                    local root = vim.fs.root(args.buf, { markdownlint_configs }) -- 중첩 목록: 종류 상관없이 가장 가까운 폴더
                    if root then
                        require("lint").try_lint(nil, { cwd = root, ignore_errors = true })
                    end
                    return
                end
                require("lint").try_lint(nil, { ignore_errors = true })
            end,
        })
    end,
}

-----------------------------------------------------------
-- 플러그인 반환
-----------------------------------------------------------
return nvim_lint
