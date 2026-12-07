-- stylua: ignore start
-- General ====================================================================
vim.o.clipboard      = 'unnamedplus' -- sync with system clipboard
vim.o.mouse          = 'a'           -- enable mouse support for all modes
vim.o.undofile       = true          -- persistent undo history across sessions
vim.o.swapfile       = false         -- avoid swap files (.swp)
vim.o.backup         = false         -- avoid backup files
vim.o.writebackup    = false         -- do not keep backup while overwriting
vim.o.updatetime     = 100           -- faster completion triggers and diagnostic refresh
vim.o.timeoutlen     = 1000          -- milliseconds to wait for a mapped sequence
vim.o.confirm        = true          -- prompt to save changes instead of failing on exit

-- UI =========================================================================
vim.o.number         = true           -- show line numbers in gutter
vim.o.relativenumber = true           -- relative numbers for efficient jumping
vim.o.numberwidth    = 4              -- fixed gutter width to prevent layout shifts
vim.o.signcolumn     = 'yes:1'        -- reserved sign column for git & diagnostics
vim.o.cursorline     = true           -- enable current line tracking
vim.o.cursorlineopt  = 'number'       -- highlight line number only; preserves background transparency

vim.o.wrap           = true           -- soft wrap long lines visually
vim.o.linebreak      = true           -- wrap at word boundaries (breakat chars)
vim.o.breakindent    = true           -- maintain indentation level on wrapped lines

vim.o.scrolloff      = 8              -- vertical context lines above/below cursor
vim.o.sidescrolloff  = 8              -- horizontal context columns left/right of cursor

vim.o.splitbelow     = true           -- open horizontal splits below current window
vim.o.splitright     = true           -- open vertical splits to the right
vim.o.splitkeep      = 'screen'       -- keep text position stable when opening/closing splits

vim.o.showmode       = false          -- hide default mode (handled by custom statusline)
vim.o.showcmd        = false          -- hide partial command in bottom bar
vim.o.ruler          = false          -- hide default cursor coordinates
vim.o.showtabline    = 0              -- hide tabline (minimal chrome)
vim.o.termguicolors  = true           -- enable 24-bit RGB colors
vim.o.guifont        = 'monospace:h17'
vim.o.fillchars      = 'eob: ,fold: ' -- remove '~' on empty lines at end of buffer

-- Editing ====================================================================
vim.o.expandtab      = true    -- use spaces instead of tab characters
vim.o.shiftwidth     = 2       -- size of an indent
vim.o.tabstop        = 2       -- number of spaces a tab counts for
vim.o.smartindent    = true    -- syntax-aware autoindenting
vim.o.virtualedit    = 'block' -- allow cursor to move anywhere in visual block mode

vim.o.ignorecase     = true    -- case-insensitive searching
vim.o.smartcase      = true    -- switch to case-sensitive if uppercase is typed
vim.o.incsearch      = true    -- preview search matches incrementally while typing
vim.o.hlsearch       = true    -- highlight all matches of last search pattern

vim.o.pumheight      = 10      -- maximum items in popup completion menu
vim.o.completeopt    = 'menu,menuone,popup,noinsert'

vim.o.formatoptions  = 'rqnl1j' -- clean comment wrapping and auto-formatting

-- Diagnostics ================================================================
vim.diagnostic.config({
  signs = { priority = 9999, severity = { min = vim.diagnostic.severity.WARN } },
  underline = { severity = { min = vim.diagnostic.severity.HINT } },
  virtual_lines = false,
  virtual_text = {
    current_line = true,
    severity = vim.diagnostic.severity.ERROR,
  },
  update_in_insert = false,
})

-- Native Statusline ==========================================================
local short_modes = {
  ['n']   = 'N',
  ['no']  = 'N',
  ['v']   = 'V',
  ['V']   = 'VL',
  ['\22'] = 'VB',
  ['s']   = 'S',
  ['S']   = 'SL',
  ['i']   = 'I',
  ['ic']  = 'I',
  ['R']   = 'R',
  ['c']   = 'C',
  ['t']   = 'T',
}

function _G.custom_statusline()
  local m = vim.api.nvim_get_mode().mode
  local mode = short_modes[m] or m:upper()
  local file = vim.fn.expand('%:~:.')
  if file == '' then file = '[No Name]' end
  if vim.bo.modified then file = file .. ' [+]' end
  if vim.bo.readonly then file = file .. ' [RO]' end

  local ft = vim.bo.filetype
  local enc = (vim.bo.fileencoding ~= '' and vim.bo.fileencoding) or vim.o.encoding or 'utf-8'
  local fileinfo = ft ~= '' and string.format('%s/%s', ft, enc) or ''

  return string.format(
    ' %%#StatusLineMode# %s %%* %%#StatusLineFile# %s %%*%%=%%#StatusLineInfo# %s %%* %%#StatusLineLoc# %%2l:%%-2v %%*',
    mode, file, fileinfo)
end

vim.o.statusline = '%!v:lua.custom_statusline()'
-- stylua: ignore end
