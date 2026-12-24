-- Debugging with nvim-dap.
-- Java: configured in plugins/java.lua (needs the java-debug jar, see the comment there).
-- Python: needs `debugpy` installed for python3. Go: needs `dlv` (delve) in your PATH.
-- Rust/C/C++ need a debugger adapter (codelldb or lldb-dap) configured here when you want them.
return {
  {
    "mfussenegger/nvim-dap",
    dependencies = {
      "rcarriga/nvim-dap-ui",
      "nvim-neotest/nvim-nio",
      "theHamsta/nvim-dap-virtual-text",
      "mfussenegger/nvim-dap-python",
      "leoluz/nvim-dap-go",
    },
    config = function()
      local dap = require("dap")
      local dapui = require("dapui")

      dapui.setup()
      require("nvim-dap-virtual-text").setup({})
      require("dap-python").setup("python3")
      require("dap-go").setup()

      -- Signs (colors come from core/theme.lua)
      vim.fn.sign_define("DapBreakpoint", { text = "●", texthl = "DapBreakpoint" })
      vim.fn.sign_define("DapBreakpointCondition", { text = "◆", texthl = "DapBreakpointCondition" })
      vim.fn.sign_define("DapBreakpointRejected", { text = "○", texthl = "DapBreakpointRejected" })
      vim.fn.sign_define("DapLogPoint", { text = "◇", texthl = "DapLogPoint" })
      vim.fn.sign_define("DapStopped", { text = "▶", texthl = "DapStopped", linehl = "DapStoppedLine" })

      -- Open the UI when a session starts, close it when it ends
      dap.listeners.before.attach.dapui_config = function() dapui.open() end
      dap.listeners.before.launch.dapui_config = function() dapui.open() end
      dap.listeners.before.event_terminated.dapui_config = function() dapui.close() end
      dap.listeners.before.event_exited.dapui_config = function() dapui.close() end

      local function map(mode, lhs, rhs, desc)
        vim.keymap.set(mode, lhs, rhs, { silent = true, desc = desc })
      end

      -- Function keys, the usual debugger layout
      map("n", "<F5>", dap.continue, "Debug: Continue / start")
      map("n", "<F10>", dap.step_over, "Debug: Step over")
      map("n", "<F11>", dap.step_into, "Debug: Step into")
      map("n", "<F12>", dap.step_out, "Debug: Step out")

      map("n", "<leader>db", dap.toggle_breakpoint, "Debug: Toggle breakpoint")
      map("n", "<leader>dB", function()
        dap.set_breakpoint(vim.fn.input("Breakpoint condition: "))
      end, "Debug: Conditional breakpoint")
      map("n", "<leader>dc", dap.continue, "Debug: Continue / start")
      map("n", "<leader>di", dap.step_into, "Debug: Step into")
      map("n", "<leader>do", dap.step_over, "Debug: Step over")
      map("n", "<leader>dO", dap.step_out, "Debug: Step out")
      map("n", "<leader>dC", dap.run_to_cursor, "Debug: Run to cursor")
      map("n", "<leader>dL", dap.run_last, "Debug: Run last")
      map("n", "<leader>dr", dap.repl.toggle, "Debug: Toggle REPL")
      map("n", "<leader>dx", dap.terminate, "Debug: Stop")
      map("n", "<leader>du", dapui.toggle, "Debug: Toggle UI")
      map({ "n", "v" }, "<leader>de", dapui.eval, "Debug: Evaluate")
    end,
  },
}
