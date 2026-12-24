-- LSP setup for Neovim 0.11+ (vim.lsp.config + vim.lsp.enable).
--
-- The server definitions (command, file types, root markers) come from the nvim-lspconfig plugin.
-- The language servers themselves are programs you install on your system (lua-language-server,
-- pyright, rust-analyzer, gopls, typescript-language-server...). Servers that are not installed are
-- skipped quietly, so you only get what you have installed.

-- Capabilities for all servers (nvim-cmp integration)
local capabilities = vim.lsp.protocol.make_client_capabilities()
local ok_cmp, cmp_lsp = pcall(require, "cmp_nvim_lsp")
if ok_cmp then
  capabilities = cmp_lsp.default_capabilities(capabilities)
end
vim.lsp.config("*", { capabilities = capabilities })

-- Diagnostics
vim.diagnostic.config({
  virtual_text = true,
  underline = true,
  signs = true,
  update_in_insert = false,
  severity_sort = true,
  float = { border = "rounded" },
})

-- Keymaps, only in buffers that have a language server
vim.api.nvim_create_autocmd("LspAttach", {
  callback = function(args)
    local map = function(mode, lhs, rhs, desc)
      vim.keymap.set(mode, lhs, rhs, { buffer = args.buf, silent = true, desc = desc })
    end

    map("n", "gd", vim.lsp.buf.definition, "LSP: Go to definition")
    map("n", "gD", vim.lsp.buf.declaration, "LSP: Go to declaration")
    map("n", "gi", vim.lsp.buf.implementation, "LSP: Go to implementation")
    map("n", "gr", vim.lsp.buf.references, "LSP: References")
    map("n", "K", vim.lsp.buf.hover, "LSP: Hover")
    map("n", "<leader>rn", vim.lsp.buf.rename, "LSP: Rename")
    map({ "n", "v" }, "<leader>ca", vim.lsp.buf.code_action, "LSP: Code action")
    -- <leader>cf (format) lives in plugins/formatting.lua: conform.nvim, with the LSP as fallback.
    map("n", "[d", function() vim.diagnostic.jump({ count = -1, float = true }) end, "Diagnostics: Prev")
    map("n", "]d", function() vim.diagnostic.jump({ count = 1, float = true }) end, "Diagnostics: Next")
    map("n", "<leader>dl", vim.diagnostic.open_float, "Diagnostics: Line")
  end,
})

-- Settings that differ from the defaults
vim.lsp.config("lua_ls", {
  settings = {
    Lua = {
      diagnostics = { globals = { "vim" } },
      workspace = { checkThirdParty = false },
      telemetry = { enable = false },
    },
  },
})

-- Servers to use. Add a name here after installing its server.
-- Java is not here on purpose: nvim-jdtls (plugins/java.lua) starts jdtls itself.
local servers = { "lua_ls", "nil_ls", "pyright", "rust_analyzer", "gopls", "ts_ls" }

for _, name in ipairs(servers) do
  local cmd = vim.lsp.config[name] and vim.lsp.config[name].cmd
  -- Skip servers whose program is not installed (otherwise every file shows a startup error)
  if type(cmd) ~= "table" or vim.fn.executable(cmd[1]) == 1 then
    vim.lsp.enable(name)
  end
end

-- :LspClients lists the servers attached to the current buffer
vim.api.nvim_create_user_command("LspClients", function()
  local clients = vim.lsp.get_clients({ bufnr = vim.api.nvim_get_current_buf() })
  if #clients == 0 then
    print("No LSP clients attached to this buffer.")
    return
  end
  for _, c in ipairs(clients) do
    print(("LSP: %s (id=%d)"):format(c.name, c.id))
  end
end, {})
