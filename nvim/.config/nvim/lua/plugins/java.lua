-- Java with nvim-jdtls. It starts and manages jdtls itself, so "jdtls" is NOT in the `servers`
-- list of core/lsp.lua (that would start a second client).
--
-- Needs: the `jdtls` launcher in your PATH and a JDK that jdtls supports (recent jdtls needs 21+).
--
-- Debugging (optional): build the Microsoft java-debug adapter once and the jar is picked up here:
--   git clone https://github.com/microsoft/java-debug ~/.local/share/java-debug
--   cd ~/.local/share/java-debug && ./mvnw clean install
return {
  {
    "mfussenegger/nvim-jdtls",
    ft = "java",
    dependencies = { "mfussenegger/nvim-dap" },
    config = function()
      local jdtls = require("jdtls")

      local markers = { "mvnw", "gradlew", "pom.xml", "build.gradle", "build.gradle.kts", ".git" }
      local debug_dir = vim.fn.expand("~/.local/share/java-debug")

      local function debug_bundles()
        return vim.fn.glob(
          debug_dir .. "/com.microsoft.java.debug.plugin/target/com.microsoft.java.debug.plugin-*.jar",
          true,
          true
        )
      end

      -- Commands to run / test a Maven or Gradle project (uses the wrapper when there is one)
      local function project_commands(root)
        local function has(file)
          return vim.uv.fs_stat(root .. "/" .. file) ~= nil
        end
        if has("pom.xml") then
          local mvn = has("mvnw") and "./mvnw" or "mvn"
          return { run = mvn .. " spring-boot:run", test = mvn .. " test" }
        elseif has("build.gradle") or has("build.gradle.kts") then
          local gradle = has("gradlew") and "./gradlew" or "gradle"
          return { run = gradle .. " bootRun", test = gradle .. " test" }
        end
      end

      local function start()
        if vim.fn.executable("jdtls") ~= 1 then
          return
        end
        local bufname = vim.api.nvim_buf_get_name(0)
        if bufname == "" then
          return
        end

        -- Without a project file, the folder of the file is the root (single-file programs)
        local root = vim.fs.root(0, markers) or vim.fs.dirname(bufname)
        local workspace = vim.fn.stdpath("data") .. "/jdtls-workspace/" .. (root:gsub("[/\\:]", "_"))

        local capabilities = vim.lsp.protocol.make_client_capabilities()
        local ok_cmp, cmp_lsp = pcall(require, "cmp_nvim_lsp")
        if ok_cmp then
          capabilities = cmp_lsp.default_capabilities(capabilities)
        end

        local bundles = debug_bundles()
        local extended = jdtls.extendedCapabilities
        extended.resolveAdditionalTextEditsSupport = true

        jdtls.start_or_attach({
          name = "jdtls",
          cmd = { "jdtls", "-data", workspace },
          root_dir = root,
          capabilities = capabilities,
          settings = {
            java = {
              signatureHelp = { enabled = true },
              completion = {
                favoriteStaticMembers = {
                  "org.junit.jupiter.api.Assertions.*",
                  "org.mockito.Mockito.*",
                },
              },
            },
          },
          init_options = { bundles = bundles, extendedCapabilities = extended },
          on_attach = function(_, bufnr)
            local function map(mode, lhs, rhs, desc)
              vim.keymap.set(mode, lhs, rhs, { buffer = bufnr, silent = true, desc = desc })
            end

            map("n", "<leader>jo", jdtls.organize_imports, "Java: Organize imports")
            map("n", "<leader>jv", jdtls.extract_variable, "Java: Extract variable")
            map("v", "<leader>jv", function() jdtls.extract_variable(true) end, "Java: Extract variable")
            map("n", "<leader>jc", jdtls.extract_constant, "Java: Extract constant")
            map("v", "<leader>jc", function() jdtls.extract_constant(true) end, "Java: Extract constant")
            map("v", "<leader>jm", function() jdtls.extract_method(true) end, "Java: Extract method")

            local function in_terminal(which)
              local cmds = project_commands(root)
              if not cmds then
                vim.notify("No Maven or Gradle project found", vim.log.levels.WARN)
                return
              end
              vim.cmd("split | terminal cd " .. vim.fn.shellescape(root) .. " && " .. cmds[which])
            end
            map("n", "<leader>js", function() in_terminal("run") end, "Java: Run project (Spring Boot)")
            map("n", "<leader>jt", function() in_terminal("test") end, "Java: Run project tests")

            -- Debugging: only when the java-debug jar was found
            if #bundles > 0 then
              jdtls.setup_dap({ hotcodereplace = "auto" })
              require("jdtls.dap").setup_dap_main_class_configs()
            end
          end,
        })
      end

      vim.api.nvim_create_autocmd("FileType", {
        group = vim.api.nvim_create_augroup("user_jdtls", { clear = true }),
        pattern = "java",
        callback = start,
      })
      start() -- the buffer that triggered the load
    end,
  },
}
