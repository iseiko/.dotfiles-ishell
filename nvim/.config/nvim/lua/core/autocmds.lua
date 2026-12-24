local aug = vim.api.nvim_create_augroup("user_autocmds", { clear = true })

vim.api.nvim_create_autocmd("TextYankPost", {
  group = aug,
  callback = function()
    (vim.hl or vim.highlight).on_yank({ timeout = 120 })
  end,
})

-- :terminal buffers (like the one <leader>jr opens): no line numbers, start in insert mode.
-- Leave terminal mode with <Esc><Esc>.
vim.api.nvim_create_autocmd("TermOpen", {
  group = aug,
  callback = function()
    vim.wo.number = false
    vim.wo.relativenumber = false
    vim.wo.signcolumn = "no"
    vim.cmd("startinsert")
  end,
})
