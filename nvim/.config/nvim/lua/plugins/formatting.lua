-- Formatting with conform.nvim.
-- Filetypes without a formatter below (java, go via gopls, nix...) fall back to the language server.
-- Formatters are programs you install on your system (stylua, prettier, ruff, shfmt, rustfmt...);
-- the ones that are not installed are skipped.
return {
  {
    "stevearc/conform.nvim",
    config = function()
      local conform = require("conform")

      conform.setup({
        formatters_by_ft = {
          lua = { "stylua" },
          python = { "ruff_organize_imports", "ruff_format" },
          javascript = { "prettier" },
          javascriptreact = { "prettier" },
          typescript = { "prettier" },
          typescriptreact = { "prettier" },
          json = { "prettier" },
          jsonc = { "prettier" },
          yaml = { "prettier" },
          css = { "prettier" },
          html = { "prettier" },
          markdown = { "prettier" },
          sh = { "shfmt" },
          go = { "gofmt" },
          rust = { "rustfmt" },
        },
        default_format_opts = { lsp_format = "fallback" },
        format_on_save = function(bufnr)
          if vim.g.disable_autoformat or vim.b[bufnr].disable_autoformat then
            return
          end
          return { timeout_ms = 1500, lsp_format = "fallback" }
        end,
        notify_on_error = false,
        notify_no_formatters = false,
      })

      vim.keymap.set("n", "<leader>cf", function()
        conform.format({ async = true, lsp_format = "fallback" })
      end, { silent = true, desc = "Format buffer" })

      -- :FormatToggle turns format on save off/on everywhere, :FormatToggle! only in this buffer
      vim.api.nvim_create_user_command("FormatToggle", function(args)
        if args.bang then
          vim.b.disable_autoformat = not vim.b.disable_autoformat
          print("Format on save (this buffer): " .. (vim.b.disable_autoformat and "off" or "on"))
        else
          vim.g.disable_autoformat = not vim.g.disable_autoformat
          print("Format on save (everywhere): " .. (vim.g.disable_autoformat and "off" or "on"))
        end
      end, { bang = true, desc = "Toggle format on save" })

      vim.keymap.set("n", "<leader>tf", "<cmd>FormatToggle<cr>", { silent = true, desc = "Toggle format on save" })
    end,
  },
}
