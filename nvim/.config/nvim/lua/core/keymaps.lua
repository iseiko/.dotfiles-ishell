local map = vim.keymap.set
local opts = { noremap = true, silent = true }

-- basic
map("n", "<leader>w", "<cmd>w<cr>", vim.tbl_extend("force", opts, { desc = "Save file" }))
map("n", "<leader>q", "<cmd>q<cr>", vim.tbl_extend("force", opts, { desc = "Quit window" }))

-- file tree
map("n", "<leader>e", "<cmd>NvimTreeToggle<cr>", vim.tbl_extend("force", opts, { desc = "Toggle file tree" }))

-- telescope
map("n", "<leader>ff", "<cmd>Telescope find_files<cr>", vim.tbl_extend("force", opts, { desc = "Find files" }))
map("n", "<leader>fg", "<cmd>Telescope live_grep<cr>", vim.tbl_extend("force", opts, { desc = "Live grep" }))
map("n", "<leader>fb", "<cmd>Telescope buffers<cr>", vim.tbl_extend("force", opts, { desc = "Buffers" }))
map("n", "<leader>fh", "<cmd>Telescope help_tags<cr>", vim.tbl_extend("force", opts, { desc = "Help tags" }))
map("n", "<leader>fr", "<cmd>Telescope oldfiles<cr>", vim.tbl_extend("force", opts, { desc = "Recent files" }))
map("n", "<leader>fw", "<cmd>Telescope grep_string<cr>", vim.tbl_extend("force", opts, { desc = "Grep word under cursor" }))
map("n", "<leader>fd", "<cmd>Telescope diagnostics<cr>", vim.tbl_extend("force", opts, { desc = "Diagnostics" }))
map("n", "<leader>fs", "<cmd>Telescope lsp_document_symbols<cr>", vim.tbl_extend("force", opts, { desc = "Document symbols" }))
map("n", "<leader>fS", "<cmd>Telescope lsp_dynamic_workspace_symbols<cr>", vim.tbl_extend("force", opts, { desc = "Workspace symbols" }))

-- buffers
map("n", "<S-l>", "<cmd>BufferLineCycleNext<cr>", vim.tbl_extend("force", opts, { desc = "Next buffer" }))
map("n", "<S-h>", "<cmd>BufferLineCyclePrev<cr>", vim.tbl_extend("force", opts, { desc = "Prev buffer" }))
map("n", "<leader>bd", "<cmd>bdelete<cr>", vim.tbl_extend("force", opts, { desc = "Delete buffer" }))

-- windows
map("n", "<C-h>", "<C-w>h", vim.tbl_extend("force", opts, { desc = "Go to left window" }))
map("n", "<C-j>", "<C-w>j", vim.tbl_extend("force", opts, { desc = "Go to lower window" }))
map("n", "<C-k>", "<C-w>k", vim.tbl_extend("force", opts, { desc = "Go to upper window" }))
map("n", "<C-l>", "<C-w>l", vim.tbl_extend("force", opts, { desc = "Go to right window" }))

-- search
map("n", "<Esc>", "<cmd>nohlsearch<cr>", vim.tbl_extend("force", opts, { desc = "Clear search highlight" }))
map("n", "n", "nzzzv", vim.tbl_extend("force", opts, { desc = "Next match (centered)" }))
map("n", "N", "Nzzzv", vim.tbl_extend("force", opts, { desc = "Prev match (centered)" }))

-- terminal
map("t", "<Esc><Esc>", "<C-\\><C-n>", vim.tbl_extend("force", opts, { desc = "Leave terminal mode" }))

-- editing
map("v", "<", "<gv", vim.tbl_extend("force", opts, { desc = "Indent left and keep selection" }))
map("v", ">", ">gv", vim.tbl_extend("force", opts, { desc = "Indent right and keep selection" }))
map("v", "J", ":m '>+1<cr>gv=gv", vim.tbl_extend("force", opts, { desc = "Move selection down" }))
map("v", "K", ":m '<-2<cr>gv=gv", vim.tbl_extend("force", opts, { desc = "Move selection up" }))
map("n", "<C-d>", "<C-d>zz", vim.tbl_extend("force", opts, { desc = "Half page down (centered)" }))
map("n", "<C-u>", "<C-u>zz", vim.tbl_extend("force", opts, { desc = "Half page up (centered)" }))

-- java (single file; for Maven/Gradle projects see <leader>js and <leader>jt in plugins/java.lua)
map("n", "<leader>jr", function()
  vim.cmd("write")
  local dir = vim.fn.shellescape(vim.fn.expand("%:p:h"))
  local cls = vim.fn.shellescape(vim.fn.expand("%:t:r"))
  vim.cmd("split | terminal cd " .. dir .. " && javac " .. cls .. ".java && java " .. cls)
end, vim.tbl_extend("force", opts, { desc = "Java: compile & run current file" }))
