-- ~/.config/nvim/lua/LnVim/lsp/config/clangd.lua

-- We define the configuration for 'clangd'.
-- Note: We do NOT need to pass on_attach or capabilities here.
-- They will be inherited from the global '*' config we set in lsp/init.lua.

vim.lsp.config("clangd", {
    cmd = {
        "clangd",
        "--offset-encoding=utf-16", -- Fixes the 'multiple different client offset_encodings' warning
        "--background-index",
        "--clang-tidy",
        "--header-insertion=iwyu",
        "--completion-style=bundled",
        "--cross-file-rename",
        "--log=verbose",
        -- Allow clangd to query the compiler in your SDK path
        "--query-driver=/opt/b2qt/**/*",
    },
    -- THIS IS THE KEY TO CONTEXT AWARENESS:
    -- Neovim will look for these files. The folder containing them becomes the "Root".
    root_markers = {
        ".clangd",
        ".clang-format",
        "compile_commands.json", -- standard for C++ projects
        ".git"
    },
    filetypes = { "c", "cpp", "objc", "objcpp", "cuda" },
})
