return {
  {
    "lewis6991/gitsigns.nvim",
    event = { "BufReadPre", "BufNewFile" },
    config = function()
      require("gitsigns").setup({
        current_line_blame_opts = { delay = 500 },
        on_attach = function(bufnr)
          local gs = require("gitsigns")

          local function map(mode, lhs, rhs, desc)
            vim.keymap.set(mode, lhs, rhs, { buffer = bufnr, silent = true, desc = desc })
          end

          -- Move between hunks (in diff mode these stay the normal diff motions)
          map("n", "]c", function()
            if vim.wo.diff then
              vim.cmd.normal({ "]c", bang = true })
            else
              gs.nav_hunk("next")
            end
          end, "Git: Next hunk")
          map("n", "[c", function()
            if vim.wo.diff then
              vim.cmd.normal({ "[c", bang = true })
            else
              gs.nav_hunk("prev")
            end
          end, "Git: Prev hunk")

          -- Hunk actions (the visual mode versions work on the selected lines)
          map("n", "<leader>hs", gs.stage_hunk, "Git: Stage / unstage hunk")
          map("n", "<leader>hr", gs.reset_hunk, "Git: Reset hunk")
          map("v", "<leader>hs", function()
            gs.stage_hunk({ vim.fn.line("."), vim.fn.line("v") })
          end, "Git: Stage selected lines")
          map("v", "<leader>hr", function()
            gs.reset_hunk({ vim.fn.line("."), vim.fn.line("v") })
          end, "Git: Reset selected lines")
          map("n", "<leader>hS", gs.stage_buffer, "Git: Stage buffer")
          map("n", "<leader>hR", gs.reset_buffer, "Git: Reset buffer")
          map("n", "<leader>hp", gs.preview_hunk, "Git: Preview hunk")
          map("n", "<leader>hb", function() gs.blame_line({ full = true }) end, "Git: Blame line")
          map("n", "<leader>hd", gs.diffthis, "Git: Diff this file")
          map("n", "<leader>tb", gs.toggle_current_line_blame, "Toggle: Line blame")

          -- `ih` selects the hunk under the cursor (try dih, yih, vih)
          map({ "o", "x" }, "ih", function() gs.select_hunk() end, "Git: Select hunk")
        end,
      })
    end,
  },
}
