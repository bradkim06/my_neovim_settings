-- ============================================================================
-- lua configure bradkim06
-- ============================================================================

-- useful lua link list
-- https://vonheikemen.github.io/devlog/tools/configuring-neovim-using-lua/
-- https://vonheikemen.github.io/devlog/tools/build-your-first-lua-config-for-neovim/

vim.g.mapleader = ","
vim.g.maplocalleader = ","

-- bootstrap lazy.nvim, LazyVim and your plugins
if vim.g.vscode then
    -- VSCode 환경일 경우
    require("plugin-vscode")
    require("config.vscode")
else
    -- 터미널 환경일 경우
    -- 옵션을 플러그인보다 먼저 설정 (nvim a b c 로 연 두 번째 이후 파일도 같은 옵션을 받도록)
    require("config.basic")
    require("plugin")
    -- 1. 저장 시 줄 끝에 남아있는 ^M(\r) 자동 제거 (커서 위치 유지)
    vim.api.nvim_create_autocmd("BufWritePre", {
        group = vim.api.nvim_create_augroup("StripCR", { clear = true }),
        pattern = "*",
        callback = function(args)
            -- 패치(diff, git format-patch, 데비안 패치)는 CRLF 파일의 패치일 수 있어 그대로 둠
            -- (지우면 git apply / git add -p 편집이 실패)
            local patch_ft = { diff = true, gitsendemail = true, dep3patch = true }
            if vim.bo[args.buf].binary or patch_ft[vim.bo[args.buf].filetype] then
                return
            end
            local view = vim.fn.winsaveview()
            vim.cmd([[silent! %s/\r$//e]])
            vim.fn.winrestview(view)
        end,
    })
    -- 2. WSL 클립보드
    --    win32yank.exe가 PATH에 있으면 사용 (빠르고 UTF-8/CRLF 자동 처리)
    --    없으면 clip.exe + PowerShell 사용. 한글이 깨지지 않도록
    --    복사는 UTF-16LE로 변환하고 붙여넣기는 UTF-8로 출력한다.
    if vim.fn.has("wsl") == 1 then
        if vim.fn.executable("win32yank.exe") == 1 then
            vim.g.clipboard = {
                name = "win32yank-wsl",
                copy = {
                    ["+"] = { "win32yank.exe", "-i", "--crlf" },
                    ["*"] = { "win32yank.exe", "-i", "--crlf" },
                },
                paste = {
                    ["+"] = { "win32yank.exe", "-o", "--lf" },
                    ["*"] = { "win32yank.exe", "-o", "--lf" },
                },
                cache_enabled = 0,
            }
        else
            local copy = { "sh", "-c", "iconv -f utf-8 -t utf-16le | clip.exe" }
            local paste = {
                "powershell.exe",
                "-NoProfile",
                "-NoLogo",
                "-Command",
                -- Write 인자를 괄호로 한 번 더 묶음. 안 묶으면 쉼표 때문에 인자 두 개로 해석되어
                -- 클립보드 텍스트가 서식 문자열이 됨 ({ } 가 있으면 붙여넣기 실패, {0} 은 사라짐)
                '[Console]::OutputEncoding=[System.Text.Encoding]::UTF8; [Console]::Out.Write(((Get-Clipboard -Raw) -replace "`r", ""))',
            }
            vim.g.clipboard = {
                name = "WslClipboard",
                copy = { ["+"] = copy, ["*"] = copy },
                paste = { ["+"] = paste, ["*"] = paste },
                cache_enabled = 0,
            }
        end
    end
end
