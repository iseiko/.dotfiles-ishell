-- This uses the `main` branch of nvim-treesitter (your lazy-lock.json pins it), which is a full
-- rewrite: `require("nvim-treesitter.configs")` no longer exists, so highlighting and indenting
-- are started by hand. It needs the `tree-sitter` CLI and a C compiler to build parsers.
return {
  {
    "nvim-treesitter/nvim-treesitter",
    branch = "main",
    lazy = false, -- this plugin does not support lazy-loading
    build = ":TSUpdate",
    config = function()
      -- Parsers to install (runs in the background, skips the ones already installed)
      require("nvim-treesitter").install({
        "bash", "c", "cpp", "css", "diff", "dockerfile", "git_config", "git_rebase", "gitcommit",
        "gitignore", "go", "html", "ini", "java", "javascript", "json", "lua", "make", "markdown",
        "markdown_inline", "nix", "properties", "python", "query", "regex", "rust", "sql", "toml",
        "tsx", "typescript", "vim", "vimdoc", "xml", "yaml",
      })

      -- Highlighting and indentation for every file type that has a parser
      vim.api.nvim_create_autocmd("FileType", {
        group = vim.api.nvim_create_augroup("user_treesitter", { clear = true }),
        callback = function(args)
          if pcall(vim.treesitter.start, args.buf) then
            vim.bo[args.buf].indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
          end
        end,
      })
    end,
  },
}
