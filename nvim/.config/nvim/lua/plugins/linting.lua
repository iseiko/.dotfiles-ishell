-- Linting with nvim-lint. Lua, Java, Go and Rust already get diagnostics from their language servers,
-- so only filetypes that benefit from an external linter are listed.
-- Linters that are not installed are skipped quietly.
return {
  {
    "mfussenegger/nvim-lint",
    config = function()
      local lint = require("lint")

      lint.linters_by_ft = {
        python = { "ruff" },
        sh = { "shellcheck" },
        javascript = { "eslint_d" },
        javascriptreact = { "eslint_d" },
        typescript = { "eslint_d" },
        typescriptreact = { "eslint_d" },
      }

      local function run_linters()
        for _, name in ipairs(lint.linters_by_ft[vim.bo.filetype] or {}) do
          local linter = lint.linters[name]
          local cmd = linter and linter.cmd
          if type(cmd) == "function" then
            cmd = cmd()
          end
          if type(cmd) == "string" and vim.fn.executable(cmd) == 1 then
            lint.try_lint(name)
          end
        end
      end

      vim.api.nvim_create_autocmd({ "BufReadPost", "BufWritePost", "InsertLeave" }, {
        group = vim.api.nvim_create_augroup("user_lint", { clear = true }),
        callback = run_linters,
      })

      vim.keymap.set("n", "<leader>cl", run_linters, { silent = true, desc = "Lint current buffer" })
    end,
  },
}
