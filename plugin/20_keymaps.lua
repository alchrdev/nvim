-- stylua: ignore start
local opts = { noremap = true, silent = true }
local map = vim.keymap.set

-- General ====================================================================
map('n', '<Esc>', '<cmd>nohlsearch<CR>')
map('t', '<Esc><Esc>', '<C-\\><C-n>')

-- Window Navigation & Management =============================================
map('n', '<C-h>', '<C-w><C-h>')
map('n', '<C-l>', '<C-w><C-l>')
map('n', '<C-j>', '<C-w><C-j>')
map('n', '<C-k>', '<C-w><C-k>')

-- Resize splits
map('n', '<C-Up>', '<cmd>resize +2<cr>')
map('n', '<C-Down>', '<cmd>resize -2<cr>')
map('n', '<C-Left>', '<cmd>vertical resize -2<cr>')
map('n', '<C-Right>', '<cmd>vertical resize +2<cr>')

-- Split creation & close
map('n', '<leader>-', '<C-W>v')
map('n', '<leader>|', '<C-W>s')
map('n', '<leader>x', '<C-w>c')

-- Tabs =======================================================================
map('n', '<leader>to', ':tabnew<CR>')
map('n', '<leader>tc', ':tabclose<CR>')
map('n', '<leader>tn', ':tabn<CR>')
map('n', '<leader>tp', ':tabp<CR>')

-- Buffers & Files ============================================================
map('n', '<leader>bn', '<cmd>enew<cr>')
map('n', '<leader>w', '<cmd>w<cr><esc>')
map('n', '<leader>q', ':q!<CR>', opts)
map('n', '<leader>Q', 'qa!<CR>', opts)
map('n', '<Right>', '<cmd>bprevious<cr>')
map('n', '<Left>', '<cmd>bnext<cr>')
map('n', '<leader>bb', '<cmd>e #<cr>')

-- Buffer delete via Snacks (safe delete, preserves window splits)
map('n', '<leader>bd', function() Snacks.bufdelete() end, { desc = 'Delete buffer safely' })
map('n', 'Q', function() Snacks.bufdelete() end, { desc = 'Delete buffer safely' })

-- Editing & Movement =========================================================
-- Move lines natively (Alt + Arrows, zero plugins, bspwm compatible)
map('n', '<M-Down>', '<cmd>m .+1<cr>==', { desc = 'Move line down' })
map('n', '<M-Up>', '<cmd>m .-2<cr>==', { desc = 'Move line up' })
map('v', '<M-Down>', ":m '>+1<cr>gv=gv", { desc = 'Move selection down' })
map('v', '<M-Up>', ":m '<-2<cr>gv=gv", { desc = 'Move selection up' })
map('v', '<M-Left>', '<gv', { desc = 'Indent left' })
map('v', '<M-Right>', '>gv', { desc = 'Indent right' })

-- Remap j/k to move visually over wrapped lines
map('n', 'j', "v:count == 0 ? 'gj' : 'j'", { expr = true, silent = true })
map('n', 'k', "v:count == 0 ? 'gk' : 'k'", { expr = true, silent = true })

-- Insert empty line above/below without entering insert mode
map('n', '<A-O>', 'O<Esc>')
map('n', '<A-o>', 'o<Esc>')

-- Indentation in visual mode
map('v', '<', '<gv')
map('v', '>', '>gv')

-- Delete without clobbering register
map('n', 'x', '"_x', { silent = true })
map('n', 'X', ':keeppatterns substitute/\\s*\\%#\\s*/\\r/e <bar> normal! ==^<cr>', { silent = true })

-- Insert mode escape shortcuts
map('i', '<CR>', function()
  return vim.fn.pumvisible() == 1 and '<C-y>' or '<CR>'
end, { expr = true, silent = true })
map('i', 'jj', '<ESC>', opts)
map('i', 'jk', '<ESC>', opts)

-- Line start/end quick navigation
map({ 'n', 'x', 'o' }, 'H', '^', opts)
map({ 'n', 'x', 'o' }, 'L', '$', opts)

-- Select entire buffer
map('n', '<C-a>', 'gg<S-v>G', { silent = true })

-- Spell check toggles
map('n', '<leader>es', '<cmd>setlocal spell spelllang=es<cr>')
map('n', '<leader>en', '<cmd>setlocal spell spelllang=en<cr>')

-- Toggle relative numbers
function ToggleRelativeLineNumber()
  vim.wo.relativenumber = not vim.wo.relativenumber
  vim.wo.number = true
end

map('n', '<leader>ct', '<cmd>lua ToggleRelativeLineNumber()<cr>')

-- Snacks: Explorer ===========================================================
map('n', '<leader>e', function() Snacks.explorer() end, { desc = 'File Explorer' })

-- Snacks: Pickers ============================================================
map('n', '<leader><space>', function() Snacks.picker.smart() end, { desc = 'Smart Find Files' })
map('n', '<leader>ff', function() Snacks.picker.files({ layout = { preset = 'vscode' } }) end, { desc = 'Find Files' })
map('n', '<leader>fc', function() Snacks.picker.files({ cwd = vim.fn.stdpath('config') }) end,
  { desc = 'Find Config File' })
map('n', '<leader>fg', function() Snacks.picker.git_files({ layout = { preset = 'vscode' } }) end,
  { desc = 'Find Git Files' })
map('n', '<leader>o', function() Snacks.picker.buffers({ layout = { preset = 'vscode' } }) end, { desc = 'Buffers' })

map('n', '<leader>sg', function() Snacks.picker.grep() end, { desc = 'Grep' })
map({ 'n', 'x' }, '<leader>sw', function() Snacks.picker.grep_word() end, { desc = 'Grep Word' })
map('n', '<C-s>', function() Snacks.picker.grep_buffers() end, { desc = 'Grep Open Buffers' })
map('n', '<leader>sb', function() Snacks.picker.lines() end, { desc = 'Buffer Lines' })

map('n', '<leader>sh', function() Snacks.picker.help() end, { desc = 'Help Pages' })
map('n', '<leader>sR', function() Snacks.picker.resume() end, { desc = 'Resume' })
map('n', '<leader>sd', function() Snacks.picker.diagnostics() end, { desc = 'Diagnostics' })
map('n', '<leader>sD', function() Snacks.picker.diagnostics_buffer() end, { desc = 'Buffer Diagnostics' })
map('n', 'z=', function() Snacks.picker.spelling() end, { desc = 'Spelling Suggestions' })

-- Snacks: Utilities ==========================================================
map('n', '<leader>z', function() Snacks.zen() end, { desc = 'Toggle Zen Mode' })
map('n', '<leader>Z', function() Snacks.zen.zoom() end, { desc = 'Toggle Zoom' })
map('n', '<leader>.', function() Snacks.scratch() end, { desc = 'Toggle Scratch Buffer' })
map('n', '<leader>S', function() Snacks.scratch.select() end, { desc = 'Select Scratch Buffer' })
map('n', '<c-/>', function() Snacks.terminal() end, { desc = 'Toggle Terminal' })
map('n', '<leader>n', function() Snacks.notifier.show_history() end, { desc = 'Notification History' })
map('n', '<leader>nh', function() Snacks.notifier.hide() end, { desc = 'Dismiss Notifications' })

-- Snacks: Git ================================================================
map('n', '<leader>gb', function() Snacks.picker.git_branches() end, { desc = 'Git Branches' })
map('n', '<leader>gl', function() Snacks.picker.git_log() end, { desc = 'Git Log' })
map('n', '<leader>gL', function() Snacks.picker.git_log_line() end, { desc = 'Git Log Line' })
map('n', '<leader>gs', function() Snacks.picker.git_status() end, { desc = 'Git Status' })
map('n', '<leader>gS', function() Snacks.picker.git_stash() end, { desc = 'Git Stash' })
map('n', '<leader>gd', function() Snacks.picker.git_diff() end, { desc = 'Git Diff (Hunks)' })
map('n', '<leader>gf', function() Snacks.picker.git_log_file() end, { desc = 'Git Log File' })
map({ 'n', 'v' }, '<leader>gB', function() Snacks.gitbrowse() end, { desc = 'Git Browse' })

-- Snacks: LSP Pickers ========================================================
map('n', 'gd', function() Snacks.picker.lsp_definitions() end, { desc = 'Goto Definition' })
map('n', 'gD', function() Snacks.picker.lsp_declarations() end, { desc = 'Goto Declaration' })
map('n', 'gr', function() Snacks.picker.lsp_references() end, { desc = 'References' })
map('n', 'gI', function() Snacks.picker.lsp_implementations() end, { desc = 'Goto Implementation' })
map('n', 'gy', function() Snacks.picker.lsp_type_definitions() end, { desc = 'Goto Type Definition' })
map('n', '<leader>p', function() Snacks.picker.lsp_symbols() end, { desc = 'LSP Symbols' })
map('n', '<leader>WS', function() Snacks.picker.lsp_workspace_symbols() end, { desc = 'LSP Workspace Symbols' })

-- Autocommands ===============================================================
Config.new_autocmd('BufEnter', '*', function()
  vim.opt_local.formatoptions:remove({ 'c', 'r', 'o' })
end, 'Disable automatic comment leader on new lines')

Config.new_autocmd('TextYankPost', '*', function()
  vim.highlight.on_yank()
end, 'Highlight yanked text')

Config.new_autocmd({ 'BufRead', 'BufNewFile' }, { '*.txt', '*.md', '*.tex' }, function()
  vim.opt_local.spell = false
  vim.opt_local.spelllang = 'es'
end, 'Set default spell language for text files')

Config.new_autocmd({ 'FocusGained', 'TermClose', 'TermLeave' }, '*', function()
  vim.cmd('checktime')
end, 'Check if file changed outside of neovim')

Config.new_autocmd('VimResized', '*', function()
  vim.cmd('wincmd =')
end, 'Equalize window sizes on terminal resize')
-- stylua: ignore end
