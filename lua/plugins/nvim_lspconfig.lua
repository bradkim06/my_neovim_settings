-----------------------------------------------------------
-- nvim-lspconfig (lazy.nvim)
-----------------------------------------------------------
local nvim_lspconfig = {
    "neovim/nvim-lspconfig",
    event = "VeryLazy",
    dependencies = {
        "hrsh7th/cmp-nvim-lsp",
        { "williamboman/mason.nvim", lazy = false, opts = {} },
        "williamboman/mason-lspconfig.nvim",
    },
}

-----------------------------------------------------------
-- LSP 서버 목록
-----------------------------------------------------------
local servers = {
    "neocmake",
    "clangd",
    "jsonls",
    "lua_ls",
    "marksman",
    "pyright",
    "vimls",
    "arduino_language_server",
}

-----------------------------------------------------------
-- 플러그인 설정
-----------------------------------------------------------
nvim_lspconfig.config = function()
    ----------------------------------------------------------------
    -- 기본
    ----------------------------------------------------------------
    local capabilities = require("cmp_nvim_lsp").default_capabilities()

    -- bufnr 기반 루트 탐색 헬퍼
    local function root_with(markers, fallback_to_cwd)
        return function(bufnr, on_dir)
            local root = vim.fs.root(bufnr, markers)
            if root then
                on_dir(root)
            elseif fallback_to_cwd then
                on_dir(vim.fn.getcwd())
            end
        end
    end

    ----------------------------------------------------------------
    -- mason (설치만 책임)
    ----------------------------------------------------------------
    require("mason-lspconfig").setup({
        ensure_installed = servers,
        automatic_enable = false,
    })

    -- 포매터·린터도 없으면 설치 (conform_nvim.lua, nvim_lint.lua가 씀). 안 하면 새 컴퓨터에서
    -- 마크다운을 열 때 markdownlint ENOENT 오류 창이 뜨고, :checkhealth conform에 포매터 6개가 없다고 나옴.
    -- 화면 없는 nvim(--headless)에서는 설치하지 않음: 설치 도중 끝나 버림 (mason-lspconfig와 같음).
    -- 실패는 알림으로 띄움: 린터는 ignore_errors라 없어도 조용하므로 (nvim_lint.lua)
    local tools = { "cmakelang", "markdownlint", "prettier", "prettierd", "ruff", "shfmt", "stylua" }
    local registry = require("mason-registry")
    registry.refresh(vim.schedule_wrap(function()
        if #vim.api.nvim_list_uis() == 0 then
            return
        end
        for _, name in ipairs(tools) do
            local ok, pkg = pcall(registry.get_package, name)
            if not ok then
                vim.notify(
                    "[mason] 패키지 목록에 " .. name .. " 없음 (오프라인이거나 이름이 바뀜)",
                    vim.log.levels.WARN
                )
            elseif not pkg:is_installed() and not pkg:is_installing() then
                pkg:install(
                    {},
                    vim.schedule_wrap(function(success)
                        if not success then
                            vim.notify("[mason] " .. name .. " 설치 실패 (:MasonLog 참고)", vim.log.levels.ERROR)
                        end
                    end)
                )
            end
        end
    end))

    ----------------------------------------------------------------
    -- 신규 API: vim.lsp.config + vim.lsp.enable
    ----------------------------------------------------------------
    local function enable_with(name, opts)
        opts = opts or {}
        opts.capabilities = vim.tbl_deep_extend("force", {}, capabilities, opts.capabilities or {})
        vim.lsp.config(name, opts)
        vim.lsp.enable(name)
    end

    -- clangd
    enable_with("clangd", {
        cmd = {
            "clangd",
            "--background-index",
            "--clang-tidy",
            "--completion-style=detailed",
            "--function-arg-placeholders",
            "--fallback-style=none", -- .clang-format이 없으면 포맷하지 않음 (conform과 같게)
            "--header-insertion=never",
        },
        filetypes = { "c", "cpp" }, -- .cc/.cxx 등은 cpp filetype으로 인식됨
        root_dir = root_with({ ".clangd", ".git" }, true),
    })

    -- neocmake
    enable_with("neocmake", {
        filetypes = { "cmake" },
        root_dir = root_with({ ".git" }, true),
        init_options = { format = { enable = true } },
    })

    -- pyright
    enable_with("pyright", {
        settings = {
            python = {
                analysis = {
                    autoSearchPaths = true,
                    -- 열린 파일만 검사 (workspace는 루트 아래 .py를 모두 분석해 west/Zephyr 작업 공간에서
                    -- CPU·메모리를 쓰고 진단 목록이 남의 스크립트로 넘침)
                    diagnosticMode = "openFilesOnly",
                    useLibraryCodeForTypes = true,
                },
            },
        },
    })

    -- arduino_language_server: arduino-cli가 없으면 .ino를 열 때마다 서버가 바로 종료되므로 켜지 않음
    if vim.fn.executable("arduino-cli") == 1 then
        enable_with("arduino_language_server", {
            cmd = {
                "arduino-language-server",
                "-cli",
                "arduino-cli",
                "-clangd",
                "clangd",
                "-cli-config",
                vim.fn.expand("~/.config/arduino-cli/arduino-cli.yaml"),
                "-fqbn",
                "esp32:esp32:esp32c3",
            },
            filetypes = { "arduino" },
            root_dir = root_with({ ".git" }, true),
        })
    end

    -- marksman
    enable_with("marksman", { filetypes = { "markdown" } })

    -- 나머지 서버: 공통 옵션
    local custom = {
        clangd = true,
        neocmake = true,
        pyright = true,
        arduino_language_server = true,
        marksman = true,
    }
    for _, server in ipairs(servers) do
        if not custom[server] then
            enable_with(server, {})
        end
    end

    ----------------------------------------------------------------
    -- 진단 UI
    ----------------------------------------------------------------
    vim.diagnostic.config({
        severity_sort = true,
        underline = false,
        float = { source = true },
    })

    ----------------------------------------------------------------
    -- hover / signatureHelp 등 플로팅 창 테두리 (Neovim 0.11+)
    ----------------------------------------------------------------
    vim.o.winborder = "rounded"
end

return nvim_lspconfig
