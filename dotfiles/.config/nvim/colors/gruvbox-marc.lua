-- gruvbox-marc: Omarchy gruvbox palette as a dependency-free colorscheme
vim.cmd("highlight clear")
vim.g.colors_name = "gruvbox-marc"
vim.o.background = "dark"

local c = {
  bg = "#282828", bg1 = "#3c3836", bg2 = "#504945", bg3 = "#665c54",
  dark = "#1e1e1e", fg = "#d4be98", fg2 = "#bdae93", gray = "#7c6f64",
  red = "#ea6962", orange = "#e1875c", yellow = "#d8a657", green = "#a9b665",
  aqua = "#89b482", blue = "#7daea3", purple = "#d3869b",
}

local groups = {
  Normal = { fg = c.fg, bg = c.bg },
  NormalFloat = { fg = c.fg, bg = c.bg1 },
  FloatBorder = { fg = c.bg3, bg = c.bg1 },
  Comment = { fg = c.gray, italic = true },
  Constant = { fg = c.purple },
  String = { fg = c.green },
  Character = { fg = c.green },
  Number = { fg = c.purple },
  Boolean = { fg = c.purple },
  Identifier = { fg = c.blue },
  Function = { fg = c.green, bold = true },
  Statement = { fg = c.red },
  Keyword = { fg = c.red },
  Operator = { fg = c.orange },
  PreProc = { fg = c.aqua },
  Type = { fg = c.yellow },
  Special = { fg = c.orange },
  Delimiter = { fg = c.fg2 },
  Underlined = { fg = c.blue, underline = true },
  Error = { fg = c.red, bold = true },
  Todo = { fg = c.bg, bg = c.yellow, bold = true },
  Title = { fg = c.green, bold = true },
  Directory = { fg = c.blue },
  LineNr = { fg = c.bg3 },
  CursorLineNr = { fg = c.yellow, bold = true },
  CursorLine = { bg = c.bg1 },
  ColorColumn = { bg = c.bg1 },
  SignColumn = { bg = c.bg },
  Visual = { bg = c.bg2 },
  Search = { fg = c.bg, bg = c.yellow },
  IncSearch = { fg = c.bg, bg = c.red },
  CurSearch = { fg = c.bg, bg = c.red },
  MatchParen = { bg = c.bg2, bold = true },
  NonText = { fg = c.bg2 },
  Whitespace = { fg = c.bg2 },
  WinSeparator = { fg = c.bg2 },
  StatusLine = { fg = c.fg, bg = c.bg1 },
  StatusLineNC = { fg = c.gray, bg = c.dark },
  TabLine = { fg = c.gray, bg = c.bg1 },
  TabLineSel = { fg = c.bg, bg = c.blue },
  TabLineFill = { bg = c.dark },
  Pmenu = { fg = c.fg, bg = c.bg1 },
  PmenuSel = { fg = c.bg, bg = c.blue },
  PmenuSbar = { bg = c.bg2 },
  PmenuThumb = { bg = c.bg3 },
  Folded = { fg = c.gray, bg = c.bg1 },
  DiffAdd = { bg = "#34381b" },
  DiffChange = { bg = "#3b3423" },
  DiffDelete = { bg = "#402120" },
  DiffText = { bg = "#4f422e" },
  DiagnosticError = { fg = c.red },
  DiagnosticWarn = { fg = c.yellow },
  DiagnosticInfo = { fg = c.blue },
  DiagnosticHint = { fg = c.aqua },
  ErrorMsg = { fg = c.red, bold = true },
  WarningMsg = { fg = c.yellow },
  ModeMsg = { fg = c.yellow, bold = true },
  ["@variable"] = { fg = c.fg },
  ["@variable.member"] = { fg = c.blue },
  ["@property"] = { fg = c.blue },
  ["@function.builtin"] = { fg = c.green },
  ["@constructor"] = { fg = c.yellow },
  ["@tag"] = { fg = c.orange },
  ["@tag.attribute"] = { fg = c.yellow },
}

for name, spec in pairs(groups) do
  vim.api.nvim_set_hl(0, name, spec)
end

local term = { c.bg, c.red, c.green, c.yellow, c.blue, c.purple, c.aqua, c.fg,
               c.bg3, c.red, c.green, c.yellow, c.blue, c.purple, c.aqua, c.fg }
for i, col in ipairs(term) do
  vim.g["terminal_color_" .. (i - 1)] = col
end
