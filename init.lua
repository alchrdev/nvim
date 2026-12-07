-- stylua: ignore start
vim.loader.enable()
vim.g.mapleader = ' '

_G.Config = {}

local gr = vim.api.nvim_create_augroup('custom-config', { clear = true })
Config.new_autocmd = function(event, pattern, callback, desc)
  local opts = { group = gr, pattern = pattern, callback = callback, desc = desc }
  vim.api.nvim_create_autocmd(event, opts)
end

-- Hook for vim.pack.add() lifecycle (install/update)
Config.on_packchanged = function(plugin_name, kinds, callback, desc)
  local f = function(ev)
    local name, kind = ev.data.spec.name, ev.data.kind
    if not (name == plugin_name and vim.tbl_contains(kinds, kind)) then return end
    if not ev.data.active then vim.cmd.packadd(plugin_name) end
    callback(ev.data)
  end
  Config.new_autocmd('PackChanged', '*', f, desc)
end

-- Silence LSP progress notifications (prevents lua_ls diagnostics spam)
vim.lsp.handlers['$/progress'] = function() end
-- stylua: ignore end
