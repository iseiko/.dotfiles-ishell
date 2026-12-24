-- Commenting (gc, gcc) is built into Neovim 0.10+, so vim-commentary is not needed anymore.
return {
  { "tpope/vim-surround" },
  { "tpope/vim-repeat" },
  {
    "windwp/nvim-autopairs",
    config = function()
      require("nvim-autopairs").setup({})
    end,
  },
}
