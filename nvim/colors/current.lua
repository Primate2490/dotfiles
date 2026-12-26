vim.cmd("hi clear")
if vim.fn.exists("syntax_on") == 1 then vim.cmd("syntax reset") end
vim.g.colors_name = "rice"
vim.o.termguicolors = true
vim.o.background = "dark"

local c = {
  bg = "#2e3440", bg_alt = "#3b4252", fg = "#d8dee9", dim = "#7b88a1",
  accent = "#88c0d0", urgent = "#bf616a", green = "#a3be8c", yellow = "#ebcb8b",
}
local function hi(g, o) vim.api.nvim_set_hl(0, g, o) end

hi("Normal",       { fg = c.fg, bg = c.bg })
hi("NormalFloat",  { fg = c.fg, bg = c.bg_alt })
hi("FloatBorder",  { fg = c.accent, bg = c.bg_alt })
hi("CursorLine",   { bg = c.bg_alt })
hi("CursorLineNr", { fg = c.accent, bold = true })
hi("LineNr",       { fg = c.dim })
hi("Visual",       { bg = c.bg_alt })
hi("Search",       { fg = c.bg, bg = c.yellow })
hi("IncSearch",    { fg = c.bg, bg = c.accent })
hi("StatusLine",   { fg = c.fg, bg = c.bg_alt })
hi("StatusLineNC", { fg = c.dim, bg = c.bg_alt })
hi("VertSplit",    { fg = c.bg_alt })
hi("WinSeparator", { fg = c.bg_alt })
hi("Pmenu",        { fg = c.fg, bg = c.bg_alt })
hi("PmenuSel",     { fg = c.bg, bg = c.accent })
hi("MatchParen",   { fg = c.accent, bold = true })
hi("Comment",      { fg = c.dim, italic = true })
hi("Constant",     { fg = c.yellow })
hi("String",       { fg = c.green })
hi("Identifier",   { fg = c.fg })
hi("Function",     { fg = c.accent })
hi("Statement",    { fg = c.accent })
hi("Keyword",      { fg = c.accent })
hi("Type",         { fg = c.yellow })
hi("Special",      { fg = c.urgent })
hi("DiagnosticError", { fg = c.urgent })
hi("DiagnosticWarn",  { fg = c.yellow })
hi("DiagnosticInfo",  { fg = c.accent })
hi("DiagnosticHint",  { fg = c.green })
hi("GitSignsAdd",     { fg = c.green })
hi("GitSignsChange",  { fg = c.yellow })
hi("GitSignsDelete",  { fg = c.urgent })
