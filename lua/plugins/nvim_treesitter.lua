-----------------------------------------------------------
-- nvim-treesitter : 고성능 구문 분석 / 하이라이트
-----------------------------------------------------------
local M = {
    "nvim-treesitter/nvim-treesitter",
    branch = "master",
    build = ":TSUpdate", -- 설치 후 모든 파서 업데이트
    lazy = false,
    dependencies = {
        -- 괄호/태그 컬러링 등
        { "nvim-treesitter/nvim-treesitter-textobjects", branch = "master" },
    },
}

-- 아주 긴 줄이 있는 파일(압축된 JSON 등)은 treesitter 하이라이트를 끔: 화면을 그릴 때마다 줄 전체를
-- 다시 계산해 1MB짜리 한 줄이면 키 입력마다 3~9초 걸림. 이 파일은 Vim 기본 문법 강조로 표시
local function has_long_line(bufnr)
    for _, line in ipairs(vim.api.nvim_buf_get_lines(bufnr, 0, -1, false)) do
        if #line > 10000 then
            return true
        end
    end
    return false
end

-----------------------------------------------------------
-- 플러그인 설정 함수
-----------------------------------------------------------
function M.config()
    -----------------------------------------------------------
    -- nvim-treesitter.configs : Treesitter 관련 설정
    -----------------------------------------------------------

    require("nvim-treesitter.configs").setup({
        ---------------------------------------------------------
        -- 어떤 파서(언어)를 설치할지
        ---------------------------------------------------------
        -- "all"로 두면 지원되는 파서를 전부 설치하지만, 필요 없는 언어가 너무 많을 수도 있음.
        -- 필요하다면 { "c", "cpp", "lua", ... } 등 원하는 목록을 지정 가능.
        ensure_installed = {
            "bash",
            "comment",
            "lua",
            "markdown",
            "regex",
            "yaml",
            "c",
            "cpp",
            "python",
            "arduino",
            "markdown_inline",
            "vim",
            "vimdoc",
            "html", -- render-markdown이 마크다운 안의 HTML에 씀 (없으면 :checkhealth 경고)
        },
        sync_install = false, -- 동기 설치 비활성화(=비동기 설치)
        auto_install = true, -- 누락된 파서 자동 설치

        ---------------------------------------------------------
        -- 하이라이트(highlight)
        ---------------------------------------------------------
        highlight = {
            enable = true, -- 구문 하이라이트 기능 활성화
            disable = function(_, bufnr)
                return has_long_line(bufnr)
            end,
            -- additional_vim_regex_highlighting = false,
        },

        ---------------------------------------------------------
        -- (옵션) incremental_selection 등 다른 기능 예시
        ---------------------------------------------------------
        incremental_selection = {
            enable = true,
            keymaps = {
                init_selection = "gnn", -- 노멀 모드에서 gnn으로 노드 선택 시작
                node_incremental = "grn", -- 노드 단위로 확장
                scope_incremental = "grc", -- scope 단위로 확장
                node_decremental = "grm", -- 축소
            },
        },

        textobjects = {
            select = {
                enable = true,
                lookahead = true, -- 다음 텍스트 객체를 미리 인식
                keymaps = {
                    -- 함수
                    ["af"] = "@function.outer",
                    ["if"] = "@function.inner",
                    -- 클래스
                    ["ac"] = "@class.outer",
                    ["ic"] = "@class.inner",
                    -- 매개변수 (소문자 ap/ip는 Vim 기본 문단 객체로 남김: dap, yip, gqip)
                    ["aP"] = "@parameter.outer",
                    ["iP"] = "@parameter.inner",
                    -- 호출
                    ["aa"] = "@call.outer",
                    ["ia"] = "@call.inner",
                    -- 조건문
                    ["ad"] = "@conditional.outer",
                    ["id"] = "@conditional.inner",
                    -- 반복문
                    ["al"] = "@loop.outer",
                    ["il"] = "@loop.inner",
                    -- 일반 문장 (@statement.inner는 어느 언어에도 없어 is는 Vim 기본 문장 객체)
                    ["as"] = "@statement.outer",
                    -- 블록(중괄호, 들여쓰기)
                    ["ab"] = "@block.outer",
                    ["ib"] = "@block.inner",
                },
            },

            move = {
                enable = true,
                set_jumps = true,
                -- ]c / [c 는 diff 모드 hunk 이동용으로 남겨두고 클래스는 ]C / [C 사용
                goto_next_start = {
                    ["]f"] = "@function.outer",
                    ["]C"] = "@class.outer",
                },
                goto_previous_start = {
                    ["[f"] = "@function.outer",
                    ["[C"] = "@class.outer",
                },
            },
        },
    })

    -- Neovim의 lua·help·query ftplugin은 nvim-treesitter를 거치지 않고 하이라이트를 직접 켜므로
    -- 같은 기준으로 끔 (이 autocmd는 ftplugin 다음에 실행됨)
    vim.api.nvim_create_autocmd("FileType", {
        group = vim.api.nvim_create_augroup("TSLongLine", { clear = true }),
        pattern = { "lua", "help", "query" },
        callback = function(event)
            if has_long_line(event.buf) then
                vim.treesitter.stop(event.buf)
            end
        end,
    })

    -----------------------------------------------------------
    -- LSP 주석 하이라이트 링크 설정
    -----------------------------------------------------------
    local function link_comment()
        ---------------------------------------------------------
        -- C/C++ 언어에서 LSP가 주석 토큰을 따로 분류할 경우,
        -- @lsp.type.comment.* 하이라이트를 기본 Comment로 연결
        ---------------------------------------------------------
        vim.api.nvim_set_hl(0, "@lsp.type.comment.c", { link = "Comment" })
        vim.api.nvim_set_hl(0, "@lsp.type.comment.cpp", { link = "Comment" })
    end

    -- 처음 로드시 한 번 실행
    link_comment()

    -- ColorScheme 변경 때마다 재설정
    vim.api.nvim_create_autocmd("ColorScheme", {
        callback = link_comment,
    })
end

-----------------------------------------------------------
-- 추가 팁 / 확장 아이디어
-----------------------------------------------------------
-- 1) nvim-treesitter-textobjects :
--    함수나 클래스 등 구문 단위로 객체를 인식, "af", "if" 등으로 쉽게 선택/이동 가능.
--    위 incremental_selection, textobjects 예시를 함께 참고.
--
-- 2) nvim-ts-autotag :
--    HTML/JSX 태그 자동 닫힘, rename 등.
--
-- 3) context_commentstring 연동 :
--    Treesitter 구문 기반으로 주석문자를 자동 추론(예: vue/jsx에서 script vs template)
--    https://github.com/JoosepAlviste/nvim-ts-context-commentstring
--
-- 4) playground :
--    nvim-treesitter/playground : 구문 트리를 시각적으로 확인 가능. 디버깅/학습 시 유용.
--
-- 5) 성능 주의 :
--    "ensure_installed = 'all'" 시 매우 많은 언어 파서를 설치.
--    원하는 언어만 { ... }로 지정해 빌드 시간을 줄일 수 있음.

return M
