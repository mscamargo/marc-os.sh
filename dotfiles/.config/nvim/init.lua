-- marc-os neovim: no plugins, gruvbox colors
vim.g.mapleader = " "

local o = vim.opt
o.number = true
o.relativenumber = true
o.cursorline = true
o.termguicolors = true
o.signcolumn = "yes"
o.expandtab = true
o.shiftwidth = 2
o.tabstop = 2
o.smartindent = true
o.ignorecase = true
o.smartcase = true
o.undofile = true
o.scrolloff = 6
o.splitright = true
o.splitbelow = true
o.clipboard = "unnamedplus"
o.list = true
o.listchars = { tab = "» ", trail = "·", nbsp = "␣" }

vim.cmd.colorscheme("gruvbox-marc")

local map = vim.keymap.set
map("n", "<Esc>", "<cmd>nohlsearch<CR>")
map("n", "<leader>w", "<cmd>write<CR>")
map("n", "<leader>q", "<cmd>quit<CR>")
map("n", "<leader>e", "<cmd>Explore<CR>")
