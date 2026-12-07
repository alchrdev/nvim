-- Niply — Minimalist Harpoon-inspired per-project file marks for Neovim 0.12+

local M = {}

local defaults = {
  max_marks = 9,
  persist_marks = true,
  data_dir = vim.fn.stdpath('data') .. '/niply',
  menu = {
    width = 64,
    height = 14,
    border = 'rounded',
    title = ' Niply Marks ',
  },
  highlights = {
    NiplyProjectName = { link = 'Title', default = true },
    NiplySeparator = { link = 'Comment', default = true },
    NiplyMarkNumber = { link = 'Number', default = true },
    NiplyMarkPath = { link = 'Normal', default = true },
  },
  keymaps = {
    add = '<leader>na',
    remove = '<leader>nr',
    menu = '<leader>nm',
    clear = '<leader>nx',
    show = '<leader>ns',
    goto = true, -- <leader>1..9
  },
}

M.config = vim.deepcopy(defaults)
M.state = {
  current_project = nil,
  marks_by_project = {},
  menu_win = nil,
  augroup = vim.api.nvim_create_augroup('NiplyCore', { clear = true }),
  ns = vim.api.nvim_create_namespace('niply_highlights'),
}

local function notify(msg, level)
  vim.notify('Niply: ' .. msg, level or vim.log.levels.INFO)
end

local function file_exists(path)
  return path ~= nil and path ~= '' and vim.uv.fs_stat(path) ~= nil
end

local function normalize_path(path)
  if not path or path == '' then return '' end
  return vim.fs.normalize(vim.fn.fnamemodify(path, ':p'))
end

local function format_path(path)
  local formatted = vim.fn.fnamemodify(path, ':~:.')
  return (formatted and formatted ~= '') and formatted or path
end

local function setup_highlights()
  for group, opts in pairs(M.config.highlights or {}) do
    vim.api.nvim_set_hl(0, group, opts)
  end
end

local function safe_project_name(path)
  return (path or ''):gsub('[/\\:]', '_'):gsub('^_+', '')
end

local function get_marks_file(project_root)
  if not (M.config.persist_marks and project_root and project_root ~= '') then
    return nil
  end
  return string.format('%s/%s_marks.json', M.config.data_dir, safe_project_name(project_root))
end

local function detect_project_root()
  for _, client in ipairs(vim.lsp.get_clients({ bufnr = 0 })) do
    local root = client.config and client.config.root_dir
    if root and root ~= '' then
      return vim.fs.normalize(root)
    end
  end

  local git_root = vim.fs.root(0, '.git')
  if git_root and git_root ~= '' then
    return vim.fs.normalize(git_root)
  end

  return vim.fs.normalize(vim.fn.getcwd())
end

local function load_marks_from_disk(project)
  local file = get_marks_file(project)
  if not file_exists(file) then return {} end

  local ok, lines = pcall(vim.fn.readfile, file)
  if not ok or type(lines) ~= 'table' or #lines == 0 then return {} end

  local ok2, data = pcall(vim.json.decode, table.concat(lines, '\n'))
  if not ok2 or type(data) ~= 'table' then return {} end

  local valid = {}
  for _, path in ipairs(data) do
    if type(path) == 'string' and file_exists(path) then
      table.insert(valid, normalize_path(path))
    end
  end
  return valid
end

local function save_marks_to_disk(project, marks)
  local file = get_marks_file(project)
  if not file then return end

  pcall(vim.fn.mkdir, M.config.data_dir, 'p')
  local ok, encoded = pcall(vim.json.encode, marks)
  if not ok then
    return notify('failed to encode marks', vim.log.levels.ERROR)
  end

  local tmp = file .. '.tmp'
  local ok_write = pcall(vim.fn.writefile, { encoded }, tmp)
  if not ok_write then
    return notify('failed to write marks file', vim.log.levels.ERROR)
  end
  local ok_ren = pcall(os.rename, tmp, file)
  if not ok_ren then
    pcall(vim.fn.writefile, { encoded }, file)
    pcall(os.remove, tmp)
  end
end

local function get_marks()
  local project = detect_project_root()
  if M.state.current_project ~= project then
    if M.state.current_project and M.state.marks_by_project[M.state.current_project] then
      save_marks_to_disk(M.state.current_project, M.state.marks_by_project[M.state.current_project])
    end
    M.state.current_project = project
    if not M.state.marks_by_project[project] then
      M.state.marks_by_project[project] = load_marks_from_disk(project)
    end
  end
  return M.state.marks_by_project[project], project
end

local function render_menu_lines(project, marks, width)
  local lines = {
    'Project: ' .. vim.fn.fnamemodify(project, ':t'),
    string.rep('─', math.max(2, width - 2)),
  }
  for idx, file in ipairs(marks) do
    local path = format_path(file)
    if #path > width - 8 then
      path = '…' .. path:sub(-(width - 9))
    end
    table.insert(lines, string.format('%d: %s', idx, path))
  end
  return lines
end

local function apply_menu_highlights(buf, lines)
  vim.api.nvim_buf_clear_namespace(buf, M.state.ns, 0, -1)
  local function hl(row, col, end_col, group)
    vim.api.nvim_buf_set_extmark(buf, M.state.ns, row, col, {
      end_col = end_col,
      hl_group = group,
    })
  end

  if lines[1] then hl(0, 0, #lines[1], 'NiplyProjectName') end
  if lines[2] then hl(1, 0, #lines[2], 'NiplySeparator') end

  for row = 2, #lines - 1 do
    local text = lines[row + 1] or ''
    local colon = text:find(':')
    if colon then
      hl(row, 0, colon, 'NiplyMarkNumber')
      if colon + 1 < #text then
        hl(row, colon + 1, #text, 'NiplyMarkPath')
      end
    end
  end
end

local function close_menu()
  if M.state.menu_win and vim.api.nvim_win_is_valid(M.state.menu_win) then
    vim.api.nvim_win_close(M.state.menu_win, true)
  end
  M.state.menu_win = nil
end

function M.toggle_menu()
  if M.state.menu_win and vim.api.nvim_win_is_valid(M.state.menu_win) then
    return close_menu()
  end

  local marks, project = get_marks()
  if #marks == 0 then
    return notify('no marks in this project')
  end

  local buf = vim.api.nvim_create_buf(false, true)
  vim.bo[buf].bufhidden = 'wipe'
  vim.bo[buf].buftype = 'nofile'
  vim.bo[buf].swapfile = false
  vim.bo[buf].filetype = 'niplymenu'

  local width = math.min(M.config.menu.width, math.max(30, vim.o.columns - 4))
  local function compute_height()
    return math.min(#marks + 2, math.max(4, M.config.menu.height))
  end

  local height = compute_height()
  local lines = render_menu_lines(project, marks, width)
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
  vim.bo[buf].modifiable = false

  local win = vim.api.nvim_open_win(buf, true, {
    relative = 'editor',
    width = width,
    height = height,
    row = math.max(1, math.floor((vim.o.lines - height) / 2) - 1),
    col = math.max(0, math.floor((vim.o.columns - width) / 2)),
    style = 'minimal',
    border = M.config.menu.border,
    title = M.config.menu.title,
    title_pos = 'center',
    footer = ' <CR>:open  J/K:reorder  x:del  1-9:jump  q:close ',
    footer_pos = 'center',
  })

  M.state.menu_win = win
  vim.wo[win].cursorline = true
  vim.wo[win].wrap = false
  vim.api.nvim_win_set_cursor(win, { 3, 0 })
  apply_menu_highlights(buf, lines)

  local function refresh(target_row)
    local updated = render_menu_lines(project, marks, width)
    vim.bo[buf].modifiable = true
    vim.api.nvim_buf_set_lines(buf, 0, -1, false, updated)
    vim.bo[buf].modifiable = false
    apply_menu_highlights(buf, updated)

    if vim.api.nvim_win_is_valid(win) then
      local h = compute_height()
      pcall(vim.api.nvim_win_set_config, win, {
        relative = 'editor',
        width = width,
        height = h,
        row = math.max(1, math.floor((vim.o.lines - h) / 2) - 1),
        col = math.max(0, math.floor((vim.o.columns - width) / 2)),
      })
      local row = target_row or vim.api.nvim_win_get_cursor(win)[1]
      row = math.max(3, math.min(row, #marks + 2))
      vim.api.nvim_win_set_cursor(win, { row, 0 })
    end
  end

  local function open_at_cursor()
    local idx = vim.api.nvim_win_get_cursor(win)[1] - 2
    local file = marks[idx]
    if file then
      close_menu()
      if file_exists(file) then
        vim.cmd.edit(vim.fn.fnameescape(file))
      else
        notify('file no longer exists: ' .. format_path(file), vim.log.levels.WARN)
      end
    end
  end

  local function remove_at_cursor()
    local idx = vim.api.nvim_win_get_cursor(win)[1] - 2
    if idx < 1 or not marks[idx] then return end
    local removed = table.remove(marks, idx)
    save_marks_to_disk(project, marks)
    if #marks == 0 then
      close_menu()
      return notify('no marks left')
    end
    refresh(idx + 2)
    notify('removed mark ' .. format_path(removed))
  end

  local function move_cursor(delta)
    local row = vim.api.nvim_win_get_cursor(win)[1]
    local next_row = math.max(3, math.min(#marks + 2, row + delta))
    vim.api.nvim_win_set_cursor(win, { next_row, 0 })
  end

  local function reorder(delta)
    local idx = vim.api.nvim_win_get_cursor(win)[1] - 2
    local target = idx + delta
    if idx < 1 or target < 1 or target > #marks then return end
    marks[idx], marks[target] = marks[target], marks[idx]
    save_marks_to_disk(project, marks)
    refresh(target + 2)
  end

  local map_opts = { buffer = buf, nowait = true, silent = true }
  local keys = {
    ['<CR>'] = open_at_cursor,
    o = open_at_cursor,
    ['<Space>'] = open_at_cursor,
    q = close_menu,
    ['<Esc>'] = close_menu,
    ['<C-c>'] = close_menu,
    x = remove_at_cursor,
    dd = remove_at_cursor,
    ['<Del>'] = remove_at_cursor,
    j = function() move_cursor(1) end,
    k = function() move_cursor(-1) end,
    ['<Down>'] = function() move_cursor(1) end,
    ['<Up>'] = function() move_cursor(-1) end,
    J = function() reorder(1) end,
    K = function() reorder(-1) end,
    ['<M-Down>'] = function() reorder(1) end,
    ['<M-Up>'] = function() reorder(-1) end,
  }

  for lhs, rhs in pairs(keys) do
    vim.keymap.set('n', lhs, rhs, map_opts)
  end

  for i = 1, 9 do
    vim.keymap.set('n', tostring(i), function()
      if marks[i] then
        close_menu()
        M.nav_file(i)
      end
    end, map_opts)
  end

  vim.api.nvim_create_autocmd({ 'BufWipeout', 'WinLeave' }, {
    group = M.state.augroup,
    buffer = buf,
    once = true,
    callback = close_menu,
  })
end

function M.add_mark()
  local marks, project = get_marks()
  local file = normalize_path(vim.api.nvim_buf_get_name(0))
  if file == '' then
    return notify('cannot mark unnamed buffer', vim.log.levels.WARN)
  end
  for idx, path in ipairs(marks) do
    if path == file then
      return notify(string.format('file already marked (#%d)', idx))
    end
  end
  if #marks >= M.config.max_marks then
    return notify('maximum marks reached (' .. M.config.max_marks .. ')', vim.log.levels.WARN)
  end
  table.insert(marks, file)
  save_marks_to_disk(project, marks)
  notify('marked #' .. #marks .. ': ' .. format_path(file))
end

function M.remove_mark()
  local marks, project = get_marks()
  local file = normalize_path(vim.api.nvim_buf_get_name(0))
  for idx, path in ipairs(marks) do
    if path == file then
      table.remove(marks, idx)
      save_marks_to_disk(project, marks)
      return notify('unmarked: ' .. format_path(file))
    end
  end
  notify('file not in marks', vim.log.levels.WARN)
end

function M.nav_file(idx)
  local marks, project = get_marks()
  local target = marks[idx]
  if not target then
    return notify(string.format('mark #%d does not exist', idx), vim.log.levels.WARN)
  end
  if not file_exists(target) then
    table.remove(marks, idx)
    save_marks_to_disk(project, marks)
    return notify('removed stale mark: ' .. format_path(target), vim.log.levels.WARN)
  end
  vim.cmd.edit(vim.fn.fnameescape(target))
end

function M.clear_marks()
  local marks, project = get_marks()
  if #marks == 0 then
    return notify('no marks to clear')
  end
  local choice = vim.fn.confirm(string.format('Clear all %d marks?', #marks), '&Yes\n&No', 2)
  if choice == 1 then
    vim.tbl_clear(marks)
    save_marks_to_disk(project, marks)
    notify('cleared marks for project')
  end
end

function M.show_marks()
  local marks = get_marks()
  if #marks == 0 then
    return notify('no marks in this project')
  end
  local lines = { 'Marks for ' .. format_path(M.state.current_project) }
  for idx, file in ipairs(marks) do
    table.insert(lines, string.format('%d: %s', idx, format_path(file)))
  end
  notify(table.concat(lines, '\n'))
end

local function setup_keymaps()
  local maps = M.config.keymaps
  if maps == false then return end
  local function map(lhs, rhs, desc)
    if lhs then vim.keymap.set('n', lhs, rhs, { desc = desc, silent = true }) end
  end

  map(maps.add, M.add_mark, 'Niply: add mark')
  map(maps.remove, M.remove_mark, 'Niply: remove mark')
  map(maps.menu, M.toggle_menu, 'Niply: toggle menu')
  map(maps.clear, M.clear_marks, 'Niply: clear marks')
  map(maps.show, M.show_marks, 'Niply: list marks')

  if maps.goto then
    for i = 1, 9 do
      map(string.format('<leader>%d', i), function() M.nav_file(i) end, string.format('Niply: goto mark %d', i))
    end
  end
end

function M.setup(opts)
  M.config = vim.tbl_deep_extend('force', vim.deepcopy(defaults), opts or {})
  if M.config.persist_marks then
    pcall(vim.fn.mkdir, M.config.data_dir, 'p')
  end
  setup_highlights()

  vim.api.nvim_clear_autocmds({ group = M.state.augroup })
  vim.api.nvim_create_autocmd('ColorScheme', {
    group = M.state.augroup,
    callback = setup_highlights,
  })

  if M.config.persist_marks then
    vim.api.nvim_create_autocmd('VimLeavePre', {
      group = M.state.augroup,
      callback = function()
        local proj = M.state.current_project
        if proj and M.state.marks_by_project[proj] then
          save_marks_to_disk(proj, M.state.marks_by_project[proj])
        end
      end,
    })
  end

  setup_keymaps()
end

return M
