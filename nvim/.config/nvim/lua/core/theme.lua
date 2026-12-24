-- Neovim colors that follow the shell.
--
-- Reads ~/.config/quickshell/colors.json (the file matugen writes whenever you pick a wallpaper),
-- builds every highlight group from it, and applies them again by itself when the file changes,
-- so all open Neovim windows recolor live.

local M = {}

local path = vim.fn.expand("~/.config/quickshell/colors.json")

-- Used when colors.json is missing or broken
local fallback = {
  base = "#1e1e2e", surface = "#313244", overlay = "#45475a",
  text = "#cdd6f4", subtext = "#a6adc8", muted = "#6c7086",
  accent = "#89b4fa", danger = "#f38ba8", success = "#a6e3a1",
}

local listeners = {}

---------------------------------------------------------------------------
-- Color helpers
---------------------------------------------------------------------------

local function to_rgb(hex)
  hex = hex:gsub("#", "")
  return tonumber(hex:sub(1, 2), 16) / 255,
         tonumber(hex:sub(3, 4), 16) / 255,
         tonumber(hex:sub(5, 6), 16) / 255
end

local function to_hex(r, g, b)
  local function channel(v)
    return math.floor(math.max(0, math.min(1, v)) * 255 + 0.5)
  end
  return string.format("#%02x%02x%02x", channel(r), channel(g), channel(b))
end

local function rgb_to_hsl(r, g, b)
  local max, min = math.max(r, g, b), math.min(r, g, b)
  local l = (max + min) / 2
  if max == min then
    return 0, 0, l
  end
  local d = max - min
  local s = l > 0.5 and d / (2 - max - min) or d / (max + min)
  local h
  if max == r then
    h = (g - b) / d + (g < b and 6 or 0)
  elseif max == g then
    h = (b - r) / d + 2
  else
    h = (r - g) / d + 4
  end
  return h / 6, s, l
end

local function hue_to_rgb(p, q, t)
  if t < 0 then t = t + 1 end
  if t > 1 then t = t - 1 end
  if t < 1 / 6 then return p + (q - p) * 6 * t end
  if t < 1 / 2 then return q end
  if t < 2 / 3 then return p + (q - p) * (2 / 3 - t) * 6 end
  return p
end

local function hsl_to_rgb(h, s, l)
  if s == 0 then
    return l, l, l
  end
  local q = l < 0.5 and l * (1 + s) or l + s - l * s
  local p = 2 * l - q
  return hue_to_rgb(p, q, h + 1 / 3), hue_to_rgb(p, q, h), hue_to_rgb(p, q, h - 1 / 3)
end

-- The same saturation and lightness as `hex`, with another hue (in degrees)
local function with_hue(hex, degrees)
  local _, s, l = rgb_to_hsl(to_rgb(hex))
  return to_hex(hsl_to_rgb(degrees / 360, s, l))
end

-- t = 0 gives a, t = 1 gives b
local function mix(a, b, t)
  local ar, ag, ab = to_rgb(a)
  local br, bg, bb = to_rgb(b)
  return to_hex(ar + (br - ar) * t, ag + (bg - ag) * t, ab + (bb - ab) * t)
end

---------------------------------------------------------------------------
-- Palette
---------------------------------------------------------------------------

local function read_colors()
  local ok, lines = pcall(vim.fn.readfile, path)
  if ok then
    local ok_json, data = pcall(vim.json.decode, table.concat(lines, "\n"))
    if ok_json and type(data) == "table" then
      return vim.tbl_extend("force", fallback, data)
    end
  end
  return fallback
end

-- Your 9 shell colors, plus the syntax colors. Red and green come from the theme, the others are
-- the accent color with another hue (the same colors kitty uses), so they stay easy to tell apart
-- whatever the wallpaper is.
local function build_palette()
  local c = read_colors()
  local p = vim.deepcopy(c)
  p.red = c.danger
  p.green = c.success
  p.blue = with_hue(c.accent, 215)
  p.yellow = with_hue(c.accent, 45)
  p.orange = with_hue(c.accent, 25)
  p.magenta = with_hue(c.accent, 300)
  p.cyan = with_hue(c.accent, 180)
  return p
end

---------------------------------------------------------------------------
-- Highlight groups
---------------------------------------------------------------------------

function M.apply()
  local p = build_palette()
  M.palette = p

  vim.o.background = "dark"
  vim.g.colors_name = "shell"

  local groups = {
    -- Editor
    Normal = { fg = p.text, bg = p.base },
    NormalNC = { fg = p.text, bg = p.base },
    NormalFloat = { fg = p.text, bg = p.surface },
    FloatBorder = { fg = p.muted, bg = p.surface },
    FloatTitle = { fg = p.accent, bg = p.surface, bold = true },
    Cursor = { fg = p.base, bg = p.accent },
    lCursor = { fg = p.base, bg = p.accent },
    CursorLine = { bg = p.surface },
    CursorColumn = { bg = p.surface },
    ColorColumn = { bg = p.surface },
    CursorLineNr = { fg = p.accent, bold = true },
    LineNr = { fg = p.muted },
    SignColumn = { fg = p.muted, bg = p.base },
    FoldColumn = { fg = p.muted, bg = p.base },
    Folded = { fg = p.subtext, bg = p.surface },
    EndOfBuffer = { fg = p.base },
    NonText = { fg = p.overlay },
    Whitespace = { fg = p.overlay },
    SpecialKey = { fg = p.overlay },
    Conceal = { fg = p.muted },
    Visual = { bg = p.overlay },
    VisualNOS = { bg = p.overlay },
    Search = { fg = p.base, bg = p.yellow },
    CurSearch = { fg = p.base, bg = p.orange },
    IncSearch = { fg = p.base, bg = p.orange },
    Substitute = { fg = p.base, bg = p.red },
    MatchParen = { fg = p.accent, bg = p.overlay, bold = true },
    WinSeparator = { fg = p.overlay },
    VertSplit = { fg = p.overlay },
    Pmenu = { fg = p.text, bg = p.surface },
    PmenuSel = { fg = p.text, bg = p.overlay, bold = true },
    PmenuSbar = { bg = p.surface },
    PmenuThumb = { bg = p.muted },
    StatusLine = { fg = p.text, bg = p.surface },
    StatusLineNC = { fg = p.muted, bg = p.surface },
    TabLine = { fg = p.subtext, bg = p.surface },
    TabLineFill = { bg = p.base },
    TabLineSel = { fg = p.base, bg = p.accent, bold = true },
    WildMenu = { fg = p.base, bg = p.accent },
    Directory = { fg = p.accent },
    Title = { fg = p.accent, bold = true },
    ErrorMsg = { fg = p.red, bold = true },
    WarningMsg = { fg = p.yellow },
    ModeMsg = { fg = p.text, bold = true },
    MoreMsg = { fg = p.green },
    Question = { fg = p.green },
    SpellBad = { sp = p.red, undercurl = true },
    SpellCap = { sp = p.yellow, undercurl = true },
    SpellRare = { sp = p.cyan, undercurl = true },
    SpellLocal = { sp = p.blue, undercurl = true },

    -- Syntax
    Comment = { fg = p.muted, italic = true },
    Constant = { fg = p.orange },
    String = { fg = p.green },
    Character = { fg = p.green },
    Number = { fg = p.orange },
    Boolean = { fg = p.orange },
    Float = { fg = p.orange },
    Identifier = { fg = p.text },
    Function = { fg = p.blue },
    Statement = { fg = p.magenta },
    Conditional = { fg = p.magenta },
    Repeat = { fg = p.magenta },
    Label = { fg = p.magenta },
    Keyword = { fg = p.magenta },
    Exception = { fg = p.magenta },
    Operator = { fg = p.cyan },
    PreProc = { fg = p.cyan },
    Include = { fg = p.magenta },
    Define = { fg = p.magenta },
    Macro = { fg = p.cyan },
    PreCondit = { fg = p.cyan },
    Type = { fg = p.yellow },
    StorageClass = { fg = p.yellow },
    Structure = { fg = p.yellow },
    Typedef = { fg = p.yellow },
    Special = { fg = p.cyan },
    SpecialChar = { fg = p.cyan },
    Tag = { fg = p.red },
    Delimiter = { fg = p.subtext },
    SpecialComment = { fg = p.muted, italic = true },
    Debug = { fg = p.red },
    Underlined = { fg = p.accent, underline = true },
    Ignore = { fg = p.muted },
    Error = { fg = p.red },
    Todo = { fg = p.base, bg = p.yellow, bold = true },
    Added = { fg = p.green },
    Changed = { fg = p.yellow },
    Removed = { fg = p.red },

    -- Diff
    DiffAdd = { bg = mix(p.base, p.green, 0.2) },
    DiffChange = { bg = mix(p.base, p.yellow, 0.15) },
    DiffDelete = { fg = p.red, bg = mix(p.base, p.red, 0.2) },
    DiffText = { bg = mix(p.base, p.yellow, 0.3) },

    -- Diagnostics
    DiagnosticError = { fg = p.red },
    DiagnosticWarn = { fg = p.yellow },
    DiagnosticInfo = { fg = p.blue },
    DiagnosticHint = { fg = p.cyan },
    DiagnosticOk = { fg = p.green },
    DiagnosticUnderlineError = { sp = p.red, undercurl = true },
    DiagnosticUnderlineWarn = { sp = p.yellow, undercurl = true },
    DiagnosticUnderlineInfo = { sp = p.blue, undercurl = true },
    DiagnosticUnderlineHint = { sp = p.cyan, undercurl = true },
    DiagnosticUnnecessary = { fg = p.muted },

    -- Treesitter (everything else falls back to the groups above)
    ["@variable"] = { fg = p.text },
    ["@variable.builtin"] = { fg = p.red },
    ["@variable.parameter"] = { fg = p.orange },
    ["@constant.builtin"] = { fg = p.orange },
    ["@module"] = { fg = p.yellow },
    ["@punctuation.delimiter"] = { fg = p.subtext },
    ["@punctuation.bracket"] = { fg = p.subtext },
    ["@tag"] = { fg = p.red },
    ["@tag.attribute"] = { fg = p.yellow },
    ["@tag.delimiter"] = { fg = p.subtext },
    ["@markup.heading"] = { fg = p.accent, bold = true },
    ["@markup.strong"] = { bold = true },
    ["@markup.italic"] = { italic = true },
    ["@markup.link.url"] = { fg = p.accent, underline = true },

    -- nvim-tree
    NvimTreeNormal = { fg = p.text, bg = p.base },
    NvimTreeRootFolder = { fg = p.accent, bold = true },
    NvimTreeFolderName = { fg = p.text },
    NvimTreeOpenedFolderName = { fg = p.accent },
    NvimTreeIndentMarker = { fg = p.overlay },
    NvimTreeWinSeparator = { fg = p.overlay, bg = p.base },

    -- Telescope
    TelescopeNormal = { fg = p.text, bg = p.surface },
    TelescopeBorder = { fg = p.muted, bg = p.surface },
    TelescopeTitle = { fg = p.accent, bg = p.surface, bold = true },
    TelescopePromptNormal = { fg = p.text, bg = p.overlay },
    TelescopePromptBorder = { fg = p.overlay, bg = p.overlay },
    TelescopeSelection = { bg = p.overlay },
    TelescopeMatching = { fg = p.accent, bold = true },

    -- Completion
    CmpItemAbbr = { fg = p.text },
    CmpItemAbbrMatch = { fg = p.accent, bold = true },
    CmpItemAbbrMatchFuzzy = { fg = p.accent, bold = true },
    CmpItemAbbrDeprecated = { fg = p.muted, strikethrough = true },
    CmpItemMenu = { fg = p.muted },
    CmpItemKind = { fg = p.blue },

    -- Git signs
    GitSignsAdd = { fg = p.green },
    GitSignsChange = { fg = p.yellow },
    GitSignsDelete = { fg = p.red },

    -- Debugging (nvim-dap)
    DapBreakpoint = { fg = p.red },
    DapBreakpointCondition = { fg = p.yellow },
    DapBreakpointRejected = { fg = p.muted },
    DapLogPoint = { fg = p.blue },
    DapStopped = { fg = p.green },
    DapStoppedLine = { bg = mix(p.base, p.green, 0.15) },

    -- Indent guides and which-key
    IblIndent = { fg = p.overlay },
    IblScope = { fg = p.muted },
    WhichKey = { fg = p.accent },
    WhichKeyGroup = { fg = p.blue },
    WhichKeyDesc = { fg = p.text },
    WhichKeySeparator = { fg = p.muted },
  }

  for group, spec in pairs(groups) do
    vim.api.nvim_set_hl(0, group, spec)
  end

  -- Colors of :terminal (the same mapping kitty uses)
  local ansi = {
    p.overlay, p.red, p.green, p.yellow, p.blue, p.magenta, p.cyan, p.subtext,
    p.muted, p.red, p.green, p.yellow, p.blue, p.magenta, p.cyan, p.text,
  }
  for i, color in ipairs(ansi) do
    vim.g["terminal_color_" .. (i - 1)] = color
  end

  -- Let plugins that compute their own colors (bufferline...) update, then our own listeners
  vim.api.nvim_exec_autocmds("ColorScheme", { pattern = "shell", modeline = false })
  for _, fn in ipairs(listeners) do
    pcall(fn)
  end
end

-- Run `fn` every time the colors are applied again (used by lualine)
function M.on_change(fn)
  table.insert(listeners, fn)
end

-- The lualine theme, built from the same palette
function M.lualine()
  local p = M.palette or build_palette()

  local function mode(color)
    return {
      a = { fg = p.base, bg = color, gui = "bold" },
      b = { fg = p.text, bg = p.overlay },
      c = { fg = p.subtext, bg = p.surface },
    }
  end

  local inactive = { fg = p.muted, bg = p.surface }
  return {
    normal = mode(p.accent),
    insert = mode(p.green),
    visual = mode(p.magenta),
    replace = mode(p.red),
    command = mode(p.yellow),
    inactive = { a = inactive, b = inactive, c = inactive },
  }
end

-- Apply the colors now and watch colors.json for changes
function M.setup()
  M.apply()

  local poll = vim.uv.new_fs_poll()
  if poll then
    M._poll = poll -- keep a reference so it isn't garbage collected
    poll:start(path, 1000, vim.schedule_wrap(function(err)
      if not err then
        M.apply()
      end
    end))
  end
end

return M
