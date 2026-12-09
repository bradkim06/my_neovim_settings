-----------------------------------------------------------
-- Neovim 기본 설정 및 커스터마이징
-----------------------------------------------------------

-- ===================================================================
-- 1. 파일 타입 및 구문 강조 설정
-- ===================================================================
-- 구문 강조 / filetype plugin은 Neovim 기본값으로 활성화되어 있음

-- JSON 파일의 확장자를 jsonc 로 인식하도록 설정
local jsonc_group = vim.api.nvim_create_augroup("JsoncFiletype", { clear = true })
vim.api.nvim_create_autocmd({ "BufRead", "BufNewFile" }, {
    group = jsonc_group,
    pattern = "*.json",
    command = "set filetype=jsonc",
})

-----------------------------------------------------------
-- 2. 기본 옵션 설정 (vim.opt 사용)
-----------------------------------------------------------
local set = vim.opt

-- 일반 동작 관련 설정
set.fileencodings = "ucs-bom,utf-8,cp949,latin1" -- 읽기 시 시도할 인코딩 (Windows 한글 파일 cp949 지원)
set.clipboard = "unnamedplus" -- 시스템 클립보드 사용
set.cursorline = true -- 현재 커서 줄 강조

-- 검색 관련 설정
set.ignorecase = true -- 대소문자 무시 검색
set.smartcase = true -- 대소문자 섞여 있으면 구분

-- 숫자 및 커서 관련 설정
set.number = true -- 행 번호 표시
set.ruler = false -- 상태 표시줄의 ruler 비활성화

-- 파일 탐색 및 버퍼 관련 옵션
set.wildignorecase = true -- 파일명 완성 시 대소문자 무시

-- 탭 및 들여쓰기 관련 설정
set.expandtab = true -- 탭 대신 공백 사용
set.shiftwidth = 4 -- 자동 들여쓰기 간격
set.smartindent = true -- 스마트 자동 들여쓰기
set.tabstop = 4 -- 탭 너비 설정
set.softtabstop = 4 -- 입력 시 탭 너비

-- 기타 인터페이스 설정
set.mouse = "a" -- 마우스 사용 가능
set.shortmess:append("sI") -- Neovim 인트로 비활성화
set.signcolumn = "yes" -- 항상 부호 열 표시
set.scrolloff = 1 -- 커서 위/아래 최소 1줄 여유 (기존 vim-sensible 설정)
set.sidescrolloff = 5 -- 좌우 최소 5칸 여유 (기존 vim-sensible 설정)
set.splitbelow = true -- 수평 분할 시 아래쪽에 새 창
set.splitright = true -- 수직 분할 시 오른쪽에 새 창
set.timeoutlen = 400 -- 키 입력 대기 시간 (ms)
set.undofile = true -- 언두 파일 활성화

-- 코드 포매팅 관련
set.nrformats = "" -- 모든 숫자를 10진법으로 처리 (선행 0 무시)
set.textwidth = 80 -- 자동 줄바꿈 기준 길이 80자
set.colorcolumn = "80" -- 수직 컬럼 표시 (80자 위치)
-- 아래 파일 형식은 ftplugin이 formatoptions의 t를 빼지 않아 80자를 넘기면 코드 줄까지 자동으로 바뀜
-- (문자열 중간이 잘리기도 함). C·Lua처럼 주석만 자동 줄바꿈. dts는 Zephyr 디바이스 트리(.dts, .overlay)
-- markdown은 자동 줄바꿈을 모두 끔: 표 행과 긴 링크가 잘림. 줄 정리는 gq로
vim.api.nvim_create_autocmd("FileType", {
    group = vim.api.nvim_create_augroup("CodeNoAutoWrap", { clear = true }),
    pattern = { "python", "cmake", "toml", "dts", "markdown" },
    callback = function(args)
        vim.opt_local.formatoptions:remove("t")
        -- markdown의 목록(- 항목)과 인용(>)은 주석으로 잡혀 c로도 잘리므로 c도 뺌
        if args.match == "markdown" then
            vim.opt_local.formatoptions:remove("c")
        end
        -- 파일 형식이 바뀌면 (예: :set ft=text) 전역 값으로 되돌림
        -- (앞에 | 만 있으면 현재 줄을 출력하므로 기존 값이 있을 때만 붙임)
        local undo = vim.b.undo_ftplugin
        vim.b.undo_ftplugin = (undo and undo ~= "" and undo .. "|" or "") .. "setlocal formatoptions<"
    end,
})

-- 주석 토글은 Neovim 기본 gc/gcc. dts ftplugin은 /* */를 쓰므로 Comment.nvim 때처럼 //로
vim.api.nvim_create_autocmd("FileType", {
    group = vim.api.nvim_create_augroup("DtsComment", { clear = true }),
    pattern = "dts",
    callback = function()
        vim.bo.commentstring = "// %s"
    end,
})

-----------------------------------------------------------
-- 3. Python 인터프리터 설정
-----------------------------------------------------------
-- 사용하지 않는 remote plugin provider 비활성화 (시작 시간 단축, checkhealth 경고 제거)
vim.g.loaded_node_provider = 0
vim.g.loaded_perl_provider = 0
vim.g.loaded_ruby_provider = 0

-- Neovim에서 사용할 Python3 인터프리터 경로 지정
local python3_path = vim.fn.exepath("python3")

if python3_path ~= nil and python3_path ~= "" then
    vim.g.python3_host_prog = python3_path
elseif vim.fn.has("macunix") == 1 then
    local brew_python = "/opt/homebrew/bin/python3"
    if vim.fn.executable(brew_python) == 1 then
        vim.g.python3_host_prog = brew_python
    else
        vim.notify("Python3 interpreter not found. Please install python3.", vim.log.levels.WARN)
    end
else
    vim.notify("Python3 interpreter not found. Please install python3.", vim.log.levels.WARN)
end

-----------------------------------------------------------
-- 4. 키매핑 설정 (Keymaps)
-----------------------------------------------------------
-- 기본 키 매핑 옵션
local opts = { noremap = true, silent = true }

-- [4.1] MYVIMRC 관련 매핑
vim.keymap.set("n", "<leader>ve", ":edit $MYVIMRC<cr>", opts) -- MYVIMRC 편집
vim.keymap.set("n", "<leader>vl", ":edit " .. vim.fn.stdpath("config") .. "/lua/config/basic.lua<cr>", opts) -- 기본 설정 파일 편집
-- lazy.nvim은 init.lua 전체 재로딩을 지원하지 않으므로 현재 파일만 다시 불러옴
vim.keymap.set("n", "<leader>vs", "<cmd>source %<cr>", { silent = true, desc = "Source current file" })

-- 한글 입력 상태로 친 :ㅈ :ㅂ :ㄷ :ㅈㅂ 를 :w :q :e :wq 로 실행 (명령 전체가 그 글자일 때만).
-- 약어(cnoreabbrev)는 nvim-cmp가 명령줄의 Enter를 가로채 펼쳐지지 않으므로 실행 직전에 바꿈
local ko_cmds = { ["ㅈ"] = "w", ["ㅂ"] = "q", ["ㄷ"] = "e", ["ㅈㅂ"] = "wq" }
vim.api.nvim_create_autocmd("CmdlineLeave", {
    group = vim.api.nvim_create_augroup("KoreanCmds", { clear = true }),
    pattern = ":",
    callback = function()
        local en = ko_cmds[vim.fn.getcmdline()]
        if en and not vim.v.event.abort then
            vim.fn.setcmdline(en)
        end
    end,
})

-- [4.2] 버퍼 관리 매핑
-- 현재 버퍼만 남기고 모두 닫기 (저장하지 않은 버퍼는 남김)
vim.api.nvim_create_user_command("BufOnly", function()
    local current = vim.api.nvim_get_current_buf()
    for _, buf in ipairs(vim.api.nvim_list_bufs()) do
        if buf ~= current and vim.bo[buf].buflisted then
            pcall(vim.cmd.bdelete, buf) -- :bdelete는 마크·점프 기록을 남김 (nvim_buf_delete는 :bwipeout처럼 지움)
        end
    end
end, {})
vim.keymap.set("n", "<S-q>", ":BufOnly<CR>", opts)
-- 현재 버퍼 닫기
vim.keymap.set("n", "<leader>q", ":bd<CR>", opts)
-- 버퍼 간 이동
vim.keymap.set("n", "<Tab>", ":bnext<CR>", opts) -- 다음 버퍼
vim.keymap.set("n", "<S-Tab>", ":bprevious<CR>", opts) -- 이전 버퍼

-- [4.3] 유용한 편집 매핑
-- 전체 선택 (Visual 모드)
vim.keymap.set("n", "<C-a>", "ggVG", opts)

-----------------------------------------------------------
-- 5. 컬러 및 터미널 설정
-----------------------------------------------------------
-- 24-bit (True Color) 모드 활성화
if os.getenv("TMUX") == nil and os.getenv("TERM_PROGRAM") ~= "Apple_Terminal" then
    if vim.fn.has("termguicolors") == 1 then
        vim.o.termguicolors = true
    end
end

-- Neovim 터미널 색상 설정
-- Neovim 내장 터미널 색상 지정 (각 색상은 필요에 따라 커스터마이징 가능)
vim.g.terminal_color_0 = "#4e4e4e"
vim.g.terminal_color_1 = "#d68787"
vim.g.terminal_color_2 = "#5f865f"
vim.g.terminal_color_3 = "#d8af5f"
vim.g.terminal_color_4 = "#85add4"
vim.g.terminal_color_5 = "#d7afaf"
vim.g.terminal_color_6 = "#87afaf"
vim.g.terminal_color_7 = "#d0d0d0"
vim.g.terminal_color_8 = "#626262"
vim.g.terminal_color_9 = "#d75f87"
vim.g.terminal_color_10 = "#87af87"
vim.g.terminal_color_11 = "#ffd787"
vim.g.terminal_color_12 = "#add4fb"
vim.g.terminal_color_13 = "#ffafaf"
vim.g.terminal_color_14 = "#87d7d7"
vim.g.terminal_color_15 = "#e4e4e4"

-- 채움 문자(fillchars) 설정 : 수직 분할선 및 폴드라인 스타일
vim.o.fillchars = "vert:|,fold:-"

-- 파일 열 때 마지막 커서 위치 복원
local cursor_group = vim.api.nvim_create_augroup("RestoreCursor", { clear = true })
vim.api.nvim_create_autocmd("BufReadPost", {
    group = cursor_group,
    pattern = "*",
    callback = function(event)
        -- 커밋 메시지 등은 항상 첫 줄에서 시작
        -- (이 autocmd는 파일 형식 감지보다 먼저 실행되므로 형식을 직접 판별)
        local ignore_ft = { gitcommit = true, gitrebase = true, svn = true, hgcommit = true }
        local ft = vim.filetype.match({ buf = event.buf }) or vim.bo[event.buf].filetype
        if ignore_ft[ft] or vim.bo[event.buf].buftype ~= "" then
            return
        end
        local mark = vim.api.nvim_buf_get_mark(0, '"')
        local lcount = vim.api.nvim_buf_line_count(0)
        if mark[1] > 0 and mark[1] <= lcount then
            vim.cmd('normal! g`"')
        end
    end,
})

-----------------------------------------------------------
-- 6. 기타 유틸리티 매핑 및 함수
-----------------------------------------------------------
-- :Yank {명령}: 명령의 출력을 시스템 클립보드(+)에 복사
-- (예: :Yank echo g:clipboard.name, :Yank messages, :Yank lua print(vim.bo.filetype))
vim.api.nvim_create_user_command("Yank", function(cmd)
    local ok, out = pcall(vim.fn.execute, cmd.args)
    if not ok then
        vim.notify(out, vim.log.levels.ERROR)
        return
    end
    out = vim.trim(out)
    -- :Yank !셸명령: Vim이 출력 앞에 찍는 ":!셸명령" 줄은 빼고 복사
    if cmd.args:match("^%s*!") then
        out = vim.trim((out:gsub("^:![^\n]*\n?", "")))
    end
    -- 출력이 없으면 (print를 빠뜨린 :Yank lua ... 등) 클립보드를 비우지 않음
    if out == "" then
        vim.notify("No output to copy", vim.log.levels.WARN)
        return
    end
    vim.fn.setreg("+", out)
    -- 여러 줄이거나 한 줄에 다 안 들어가면 내용 대신 크기만 알림 (Press ENTER 프롬프트 방지)
    local msg = "Copied: " .. out
    if out:find("\n") or vim.fn.strdisplaywidth(msg) >= vim.v.echospace then
        local lines = select(2, out:gsub("\n", "")) + 1
        local chars = vim.fn.strchars(out)
        msg = lines == 1 and ("Copied %d characters"):format(chars)
            or ("Copied %d lines, %d characters"):format(lines, chars)
    end
    vim.notify(msg)
end, {
    nargs = "+",
    -- 인자는 명령처럼 완성. 단 ! 뒤 셸 명령은 완성하지 않음 (WSL은 PATH의 Windows 폴더까지 뒤져 약 19초 멈춤)
    complete = function(_, line)
        local args = line:match("^%s*%a+%s+(.*)$") or ""
        if args:match("^%s*!") then
            return {}
        end
        return vim.fn.getcompletion(args, "cmdline")
    end,
    desc = "Copy a command's output to the clipboard",
})

-- [6.1] 날짜/시간 입력 매핑 (입력 모드)
vim.keymap.set("i", "<F5>", '<C-R>=strftime("%Y-%m-%d")<cr>', {}) -- 현재 날짜 (YYYY-MM-DD)
vim.keymap.set("i", "<F6>", '<C-R>=strftime("%Y-%m-%dT%H:%M:%S")<cr>', {}) -- 현재 날짜 및 시간 (ISO 8601)

-- [6.2] 현재 파일 이름 변경 함수
local function rename_file()
    local old_name = vim.fn.expand("%") -- 현재 파일 경로
    if old_name == "" then
        vim.notify("Current buffer has no file name", vim.log.levels.WARN)
        return
    end
    local old_path = vim.fn.expand("%:p")
    local new_name = vim.fn.input("New file name: ", old_name, "file")
    if new_name == "" or new_name == old_name then
        return
    end
    -- 같은 파일의 다른 이름이면 그만둠 (./a.c, 대소문자를 구분하지 않는 /mnt/c에서 A.c → a.c):
    -- 저장한 뒤 이전 파일을 지우면 그 파일 자체가 사라짐
    local old_stat = vim.uv.fs_stat(old_path)
    local new_stat = vim.uv.fs_stat(vim.fn.fnamemodify(new_name, ":p"))
    if old_stat and new_stat and old_stat.dev == new_stat.dev and old_stat.ino == new_stat.ino then
        vim.notify("Same file as " .. old_name .. ": not renamed", vim.log.levels.WARN)
        return
    end
    -- 새 이름으로 저장 (이미 있는 파일이나 없는 폴더면 오류만 알리고 그만둠)
    local ok, err = pcall(vim.cmd.saveas, vim.fn.fnameescape(new_name))
    if not ok then
        vim.notify(err, vim.log.levels.ERROR)
        return
    end
    if vim.fn.delete(old_path) ~= 0 then -- 이전 파일 삭제 (셸 미사용)
        vim.notify("Failed to delete " .. old_path, vim.log.levels.ERROR)
    end
    vim.cmd("silent! bwipeout " .. vim.fn.bufnr(old_path)) -- 이전 이름의 버퍼 정리
    vim.cmd("redraw") -- 화면 갱신
end
vim.keymap.set("n", "<leader>n", rename_file, { silent = true, desc = "Rename current file" })

-- [6.3] 외부 명령어 실행 매핑 (예: west 명령어)
vim.keymap.set("n", "<F3>", ":!west build<cr>", opts) -- 빌드 실행
vim.keymap.set("n", "<F4>", ":!west flash<cr>", opts) -- 플래시 실행
