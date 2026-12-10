-- gruvbox-marc: classic gruvbox palette as a dependency-free colorscheme
vim.cmd("highlight clear")
vim.g.colors_name = "gruvbox-marc"
vim.o.background = "dark"

local c = {
  bg = "#282828", bg1 = "#3c3836", bg2 = "#504945", bg3 = "#665c54",
  dark = "#1d2021", fg = "#ebdbb2", fg2 = "#bdae93", fg4 = "#a89984", gray = "#928374",
  red = "#fb4934", orange = "#fe8019", yellow = "#fabd2f", green = "#b8bb26",
  aqua = "#8ec07c", blue = "#83a598", purple = "#d3869b",
  -- neutral (darker) accents, for terminal colors 1-6
  n_red = "#cc241d", n_green = "#98971a", n_yellow = "#d79921",
  n_blue = "#458588", n_purple = "#b16286", n_aqua = "#689d6a",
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
  DiffAdd = { bg = "#62693e" },
  DiffChange = { bg = "#49503b" },
  DiffDelete = { bg = "#722529" },
  DiffText = { fg = c.bg, bg = c.yellow },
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

local term = { c.bg, c.n_red, c.n_green, c.n_yellow, c.n_blue, c.n_purple, c.n_aqua, c.fg4,
               c.gray, c.red, c.green, c.yellow, c.blue, c.purple, c.aqua, c.fg }
for i, col in ipairs(term) do
  vim.g["terminal_color_" .. (i - 1)] = col
end
