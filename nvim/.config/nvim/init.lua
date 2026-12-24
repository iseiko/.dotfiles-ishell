require("core.options")
require("core.keymaps")
require("core.autocmds")
require("core.theme").setup() -- shell colors, before the plugins load
require("core.lazy")
require("core.lsp")
