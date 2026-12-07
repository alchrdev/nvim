-- stylua: ignore start
local add = vim.pack.add

-- Colorscheme (Rosé Pine Main) ===============================================
add({ 'https://github.com/rose-pine/neovim' })

require('rose-pine').setup({
  variant = 'main',
  dark_variant = 'main',
  styles = {
    transparency = true,
  },
  highlight_groups = {
    -- Native statusline highlights
    StatusLineMode = { bg = 'iris', fg = 'base', bold = true },
    StatusLineFile = { bg = 'none', fg = 'text' },
    StatusLineInfo = { bg = 'none', fg = 'subtle' },
    StatusLineLoc  = { bg = 'none', fg = 'rose' },
  },
})

local ok, _ = pcall(vim.cmd.colorscheme, 'rose-pine-main')
if not ok then
  vim.notify('failed to load rose-pine-main', vim.log.levels.ERROR)
end

-- Snacks.nvim ================================================================
add({ 'https://github.com/folke/snacks.nvim' })

require('snacks').setup({
  bigfile      = { enabled = true },
  explorer     = { enabled = true },
  image        = { enabled = false },
  indent       = { enabled = false },
  input        = { enabled = true },
  notifier     = { enabled = true, timeout = 3000 },
  quickfile    = { enabled = true },
  scope        = { enabled = true },
  scroll       = { enabled = false },
  statuscolumn = { enabled = true },
  words        = { enabled = true },
  scratch      = {
    enabled = true,
    win = { position = 'right', backdrop = false, width = 70 },
  },
  picker       = {
    enabled = true,
    sources = {
      explorer = {
        icons = {
          git = {
            enabled    = true,
            commit     = '',
            staged     = '',
            added      = '',
            deleted    = '',
            modified   = '',
            renamed    = '',
            unmerged   = '',
            untracked  = '',
            ignored    = '',
            highlights = {
              commit    = 'SnacksExplorerGitCommit',
              staged    = 'SnacksExplorerGitStaged',
              added     = 'SnacksExplorerGitAdded',
              deleted   = 'SnacksExplorerGitDeleted',
              modified  = 'SnacksExplorerGitModified',
              renamed   = 'SnacksExplorerGitRenamed',
              unmerged  = 'SnacksExplorerGitUnmerged',
              untracked = 'SnacksExplorerGitUntracked',
              ignored   = 'SnacksExplorerGitIgnored',
            },
          },
        },
      },
    },
  },
})

_G.dd = function(...) Snacks.debug.inspect(...) end
_G.bt = function() Snacks.debug.backtrace() end
vim.print = _G.dd

Snacks.toggle.option('spell', { name = 'Spelling' }):map('<leader>us')
Snacks.toggle.option('wrap', { name = 'Wrap' }):map('<leader>uw')
Snacks.toggle.option('relativenumber', { name = 'Relative Number' }):map('<leader>uL')
Snacks.toggle.diagnostics():map('<leader>ud')
Snacks.toggle.line_number():map('<leader>ul')
Snacks.toggle.option('conceallevel', { off = 0, on = vim.o.conceallevel > 0 and vim.o.conceallevel or 2 }):map(
  '<leader>uc')
Snacks.toggle.treesitter():map('<leader>uT')
Snacks.toggle.option('background', { off = 'light', on = 'dark', name = 'Dark Background' }):map('<leader>ub')
Snacks.toggle.inlay_hints():map('<leader>uh')
Snacks.toggle.dim():map('<leader>uD')

-- Tree-sitter ================================================================
Config.on_packchanged('nvim-treesitter', { 'install', 'update' }, function()
  vim.cmd('TSUpdate')
end, 'Update tree-sitter parsers')

add({ 'https://github.com/nvim-treesitter/nvim-treesitter' })

local status_ok, ts_configs = pcall(require, 'nvim-treesitter.configs')
if status_ok then
  ts_configs.setup({
    ensure_installed = { 'html', 'css', 'yaml', 'typescript', 'tsx', 'javascript' },
    sync_install = false,
    auto_install = true,
    highlight = { enable = true },
  })
end

-- Language Servers ===========================================================
add({ 'https://github.com/neovim/nvim-lspconfig' })

local servers = { 'html', 'cssls', 'emmet_language_server', 'ts_ls', 'lua_ls' }

vim.lsp.config.lua_ls = vim.tbl_deep_extend('force', vim.lsp.config.lua_ls or {}, {
  settings = {
    Lua = {
      diagnostics = { globals = { 'vim' } },
      workspace = {
        library = vim.api.nvim_get_runtime_file('', true),
        checkThirdParty = false,
      },
    },
  },
})

vim.lsp.config.emmet_language_server = vim.tbl_deep_extend('force', vim.lsp.config.emmet_language_server or {}, {
  init_options = {
    showUnknownAbbreviations = false,
  },
})

for _, lsp in ipairs(servers) do
  vim.lsp.enable(lsp)
end

Config.new_autocmd('LspAttach', '*', function(args)
  local client = assert(vim.lsp.get_client_by_id(args.data.client_id))
  if client:supports_method('textDocument/completion') then
    vim.bo[args.buf].completeopt = 'menu,menuone,popup,noinsert'
    vim.lsp.completion.enable(true, client.id, args.buf, { autotrigger = true })
    vim.keymap.set('i', '<C-Space>', '<C-x><C-o>', { buffer = args.buf, desc = 'Trigger LSP completion' })
  end
end, 'Configure LSP completion on attach')

-- Formatting =================================================================
add({ 'https://github.com/stevearc/conform.nvim' })

require('conform').setup({
  notify_on_error = false,
  format_on_save = function(bufnr)
    local disable_filetypes = { c = true, cpp = true }
    if disable_filetypes[vim.bo[bufnr].filetype] then return end
    return { timeout_ms = 500, lsp_format = 'fallback' }
  end,
  formatters_by_ft = {
    lua = { 'stylua' },
    json = { 'jq' },
    jsonc = { 'jq' },
    javascript = { 'prettierd', 'prettier', stop_after_first = true },
    typescript = { 'prettierd', 'prettier', stop_after_first = true },
    javascriptreact = { 'prettierd', 'prettier', stop_after_first = true },
    typescriptreact = { 'prettierd', 'prettier', stop_after_first = true },
    css = { 'prettier' },
  },
  formatters = {
    jq = { args = { '--indent', '2', '.' } },
  },
})

vim.keymap.set('', '<leader>f', function()
  require('conform').format({ async = true, lsp_format = 'fallback' })
end, { desc = '[F]ormat buffer' })

-- Astereon ===================================================================
local astereon_dev = vim.env.ASTEREON_DEV_PATH
if astereon_dev and astereon_dev ~= '' and vim.uv.fs_stat(astereon_dev) then
  vim.opt.rtp:prepend(astereon_dev)
else
  add({ 'https://github.com/alchrdev/astereon.nvim' })
end

local blueprints = {
  default = function(title, slug, id)
    return string.format(
      [=[---
id: %q
title: %q
---

# %s

]=],
      id,
      title,
      title
    )
  end,
  vivre = {
    auto_title = true,
    template = function(title, slug, id)
      local y, m, d = title:match('^(%d%d%d%d)%-(%d%d)%-(%d%d)$')
      local ts = os.time()

      if y and m and d then
        ts = os.time({
          year = tonumber(y),
          month = tonumber(m),
          day = tonumber(d),
          hour = tonumber(os.date('%H')),
          min = tonumber(os.date('%M')),
          sec = 0,
        })
      end

      local sd = require('astereon').spanish_date(ts)
      local full_date = string.format("%s, %02d de %s del año %s a las %02d:%s %s",
        sd.day_name, sd.day, sd.month_name, sd.year, sd.hour12, sd.minute, sd.am_pm)

      return string.format(
        [=[---
id: %q
weather:
bed_time:
get_up:
tags: [vivre]
---

# %s

]=],
        id,
        full_date
      )
    end,
  },
  ohara = function(title, slug, id)
    return string.format(
      [=[---
id: %q
title: %q
url: ""
description: ""
categories:
status: active
tags:
cover: "[[.png]]"
---

# %s

]=],
      id,
      title,
      title
    )
  end,
  log_pose = function(title, slug, id)
    return string.format(
      [=[---
title: %q
id: %q
aliases: []
categories: "../"
status: "draft"
tags: []
---

# %s

]=],
      title,
      id,
      title
    )
  end,
  thousand_sunny = function(title, slug, id)
    return string.format(
      [=[---
id: %q
title: %q
tags:  [""]
cover: "[[]]"
---

]=],
      id,
      title
    )
  end,
}

require('astereon').setup({
  daily = {
    enable = true,
    folder = '10_vivre',
    template = function(date, heading)
      local id = os.date('%Y%m%d%H%M')
      return blueprints.vivre.template(date, date, id)
    end,
  },
  rename = {
    update_link_text = 'title',
    auto_prefers = 'title',
  },
  ids = {
    format = '%Y%m%d%H%M',
  },
  set_default_keymaps = true,
  open_new_note = false,
  new_note = {
    lowercase_filename = false,
  },
  media = {
    paste_folder = '99_cameko',
  },
  format = {
    snippets = {
      {
        name = 'Direction (tareas)',
        body = "## 🧭 DIRECTION\n\n- [ ] $0",
      },
      {
        name = 'Silent (bitácora con hora)',
        body = function()
          return string.format("## ♥️ SILENT\n\n- **%s** - $0", os.date('%H:%M'))
        end,
      },
      {
        name = 'Hora / Ronda',
        body = function()
          return string.format("- **%s** - $0", os.date('%H:%M'))
        end,
      },
    },
  },
  ignore_dirs = { '.obsidian', 'node_modules', '50_galley' },
  new_note_preferred_dirs = { '10_vivre', '20_nagi' },
  templates = blueprints,
  auto_refresh = {
    enable = true,
  },
})

-- Niply ======================================================================
require('niply').setup()
-- stylua: ignore end
