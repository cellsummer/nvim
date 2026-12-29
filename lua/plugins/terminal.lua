-- lua/plugins/terminal.lua
--
-- Floating and split terminals scoped to tabnv workspaces. Each floaterm
-- records its owning workspace ID in b:floaterm_ws so opening, toggling,
-- cycling, killing, and sending never leak across workspaces.
--
-- Keymaps
--   <C-/>       toggle workspace floaterm   <C-q>  kill workspace floaterm
--   <leader>uf  new floating terminal       <leader>ub / <leader>ur  split below / right
--   <leader>ul  last terminal               <leader>ui  first terminal
--   <leader>un  next terminal               <leader>up  previous terminal
--   <leader>u1 / u2 / u3  toggle fixed workspace terminal: right / bottom / float
--   <C-R>       (visual) send selection to workspace terminal
--   <leader>la  (visual) send the selection's file:lines to workspace terminal
--   <leader>le  (python) run the current file with `uv run --env-file .env`
--
-- Plain :term splits on <leader>bb and <leader>br live in config/keymaps.lua.

local s = require 'config.settings'

local FLOATERM_FT = 'floaterm'
local DEFAULT_WS_ID = 1
local VISUAL_RANGE = 2

local WINTYPE = {
  FLOAT = 'float',
  SPLIT = 'split',
  VSPLIT = 'vsplit',
}

local CYCLE_DIR = {
  NEXT = 'next',
  PREV = 'prev',
  FIRST = 'first',
  LAST = 'last',
}

local HIDE_SCOPE = {
  ALL_IN_TAB = 'all',
  SAME_WINTYPE = 'same_wintype',
}

local SLOT_NAMES = {
  TERM1 = 'term1',
  TERM2 = 'term2',
  TERM3 = 'term3',
}

-- Track the last active floaterm buffer per workspace so switching workspaces
-- and toggling back resumes the right terminal.
local ws_curr = {}

local function active_ws_id()
  local ok, ws = pcall(require, 'tabnv.workspace')
  if ok and ws.state and ws.state.active_workspace and ws.state.active_workspace.id then return ws.state.active_workspace.id end
  return DEFAULT_WS_ID
end

local function stamp_ws(bufnr)
  if not bufnr or bufnr <= 0 or not vim.api.nvim_buf_is_valid(bufnr) then return end
  if vim.bo[bufnr].filetype ~= FLOATERM_FT then return end

  if vim.b[bufnr].floaterm_ws == nil then vim.b[bufnr].floaterm_ws = active_ws_id() end
  ws_curr[vim.b[bufnr].floaterm_ws] = bufnr
end

local function ws_bufs(ws_id)
  local target_ws = ws_id or active_ws_id()
  local result = {}

  for _, bufnr in ipairs(vim.fn['floaterm#buflist#gather']()) do
    if vim.b[bufnr].floaterm_ws == target_ws then table.insert(result, bufnr) end
  end

  return result
end

-- Make bufnr the target of FloatermSend. Floaterm has no setter, so walk its
-- buffer list. These calls move only the mark and leave windows as they are.
local function mark_current(bufnr)
  local count = #vim.fn['floaterm#buflist#gather']()
  if count == 0 then return end

  local node = vim.fn['floaterm#buflist#first']()
  if node == bufnr then return end

  for _ = 2, count do
    node = vim.fn['floaterm#buflist#next']()
    if node == bufnr then return end
  end
end

local function current_ws_buf(ws_id)
  local target_ws = ws_id or active_ws_id()
  local curr = vim.api.nvim_get_current_buf()

  if vim.bo[curr].filetype == FLOATERM_FT and vim.b[curr].floaterm_ws == target_ws then return curr end

  local bufs = ws_bufs(target_ws)
  for _, bufnr in ipairs(bufs) do
    if vim.fn.bufwinnr(bufnr) > 0 then return bufnr end
  end

  local remembered = ws_curr[target_ws]
  if remembered and vim.tbl_contains(bufs, remembered) then return remembered end

  return bufs[1]
end

-- floaterm_autohide='never' prevents vim-floaterm from hiding visible
-- terminals in other workspace tabpages; hide overlapping windows only here.
local function hide_in_tab(except_buf, scope, wintype)
  for _, winid in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
    local bufnr = vim.api.nvim_win_get_buf(winid)
    if bufnr ~= except_buf and vim.bo[bufnr].filetype == FLOATERM_FT then
      local buf_wintype = vim.fn['floaterm#config#get'](bufnr, 'wintype', vim.g.floaterm_wintype)
      if scope == HIDE_SCOPE.ALL_IN_TAB or buf_wintype == wintype then vim.fn['floaterm#window#hide'](bufnr) end
    end
  end
end

local function size_arg(wintype)
  if wintype == WINTYPE.FLOAT then return ('--width=%s'):format(s.floaterm.float_width) end
  if wintype == WINTYPE.SPLIT then return ('--height=%s'):format(s.floaterm.split_height) end
  return ('--width=%s'):format(s.floaterm.width)
end

local function new_term(wintype, slot_name)
  hide_in_tab(nil, HIDE_SCOPE.SAME_WINTYPE, wintype)

  local parts = { 'FloatermNew' }
  if slot_name then table.insert(parts, '--name=' .. slot_name) end
  table.insert(parts, '--wintype=' .. wintype)
  table.insert(parts, size_arg(wintype))

  vim.cmd(table.concat(parts, ' '))

  local bufnr = vim.fn['floaterm#buflist#curr']()
  stamp_ws(bufnr)
  return bufnr
end

local function open_ws_term(bufnr, hide_scope)
  -- Close the buffer's window in another tab of the same workspace first so
  -- handing a terminal between sibling tabs leaves only one window.
  if vim.fn.bufwinnr(bufnr) == -1 then vim.fn['floaterm#window#hide'](bufnr) end

  local wintype = vim.fn['floaterm#config#get'](bufnr, 'wintype', vim.g.floaterm_wintype)
  hide_in_tab(bufnr, hide_scope, wintype)

  mark_current(bufnr)
  ws_curr[active_ws_id()] = bufnr
  vim.fn['floaterm#terminal#open_existing'](bufnr)
end

local function toggle_term()
  if vim.fn.mode() == 't' then vim.cmd 'stopinsert' end

  local curr = vim.api.nvim_get_current_buf()
  if vim.bo[curr].filetype == FLOATERM_FT then
    vim.fn['floaterm#window#hide'](curr)
    return
  end

  local ws_id = active_ws_id()
  for _, bufnr in ipairs(ws_bufs(ws_id)) do
    local winnr = vim.fn.bufwinnr(bufnr)
    if winnr > 0 then
      mark_current(bufnr)
      ws_curr[ws_id] = bufnr
      vim.api.nvim_set_current_win(vim.fn.win_getid(winnr))
      return
    end
  end

  local target = current_ws_buf(ws_id)
  if target then
    open_ws_term(target, HIDE_SCOPE.SAME_WINTYPE)
  else
    new_term(WINTYPE.VSPLIT)
  end
end

local function kill_term()
  if vim.fn.mode() == 't' then vim.cmd 'stopinsert' end

  local ws_id = active_ws_id()
  local curr = vim.api.nvim_get_current_buf()
  local target = vim.bo[curr].filetype == FLOATERM_FT and curr or current_ws_buf(ws_id)

  if not target then
    vim.notify('No floaterm in this workspace', vim.log.levels.INFO)
    return
  end

  if ws_curr[ws_id] == target then ws_curr[ws_id] = nil end
  vim.fn['floaterm#terminal#kill'](target)
end

local function cycle_term(dir)
  local ws_id = active_ws_id()
  local bufs = ws_bufs(ws_id)
  if #bufs == 0 then return end

  if #bufs == 1 then
    open_ws_term(bufs[1], HIDE_SCOPE.ALL_IN_TAB)
    return
  end

  local curr = current_ws_buf(ws_id)
  local idx = 1
  for i, bufnr in ipairs(bufs) do
    if bufnr == curr then
      idx = i
      break
    end
  end

  local target_idx = idx
  if dir == CYCLE_DIR.FIRST then
    target_idx = 1
  elseif dir == CYCLE_DIR.LAST then
    target_idx = #bufs
  elseif dir == CYCLE_DIR.NEXT then
    target_idx = (idx % #bufs) + 1
  elseif dir == CYCLE_DIR.PREV then
    target_idx = ((idx - 2) % #bufs) + 1
  end

  open_ws_term(bufs[target_idx], HIDE_SCOPE.ALL_IN_TAB)
end

-- Namespace fixed terminal slots per workspace so every workspace gets its own
-- right, bottom, and floating slot without stealing another workspace's window.
local function toggle_slot(slot, wintype)
  if vim.fn.mode() == 't' then vim.cmd 'stopinsert' end

  local ws_id = active_ws_id()
  local scoped = ('ws%d_%s'):format(ws_id, slot)
  local bufnr = vim.fn['floaterm#terminal#get_bufnr'](scoped)

  if bufnr == -1 then
    new_term(wintype, scoped)
    return
  end

  if vim.api.nvim_get_current_buf() == bufnr then
    vim.fn['floaterm#window#hide'](bufnr)
    return
  end

  local winnr = vim.fn.bufwinnr(bufnr)
  if winnr > 0 then
    mark_current(bufnr)
    ws_curr[ws_id] = bufnr
    vim.api.nvim_set_current_win(vim.fn.win_getid(winnr))
    return
  end

  open_ws_term(bufnr, HIDE_SCOPE.SAME_WINTYPE)
end

local function focus_term()
  local ws_id = active_ws_id()
  local bufnr = current_ws_buf(ws_id)

  if not bufnr then return new_term(WINTYPE.VSPLIT) end

  local winnr = vim.fn.bufwinnr(bufnr)
  if winnr > 0 then
    mark_current(bufnr)
    ws_curr[ws_id] = bufnr
    vim.api.nvim_set_current_win(vim.fn.win_getid(winnr))
  else
    open_ws_term(bufnr, HIDE_SCOPE.SAME_WINTYPE)
  end

  return bufnr
end

local function send_selection()
  -- Leave visual mode first so '<, '>, and visualmode() reflect this selection.
  vim.cmd 'normal! \27'

  local lines = vim.fn['floaterm#util#get_selected_text'](vim.fn.visualmode(), VISUAL_RANGE, vim.fn.line "'<", vim.fn.line "'>")
  if not lines or #lines == 0 then return end

  vim.fn['floaterm#terminal#send'](focus_term(), lines)
end

-- Tell a coding agent which code the next message is about: paste the
-- selection's file and line range at its prompt and leave the cursor there.
-- Nothing is submitted, so the user types the question after the reference.
local function send_code_ref()
  -- Forward slashes sidestep floaterm's backslash unescaping.
  local file = (vim.fn.expand '%:.'):gsub('\\', '/')
  if file == '' then
    vim.notify('Buffer has no file name', vim.log.levels.WARN)
    return
  end

  -- The '< and '> marks are only written on leaving visual mode, so read the
  -- live ends instead: 'v' is the anchor, '.' the cursor.
  local first, last = vim.fn.line 'v', vim.fn.line '.'
  if first > last then first, last = last, first end

  local fmt = s.floaterm.code_ref
  local ref = first == last and fmt.line:format(file, first) or fmt.range:format(file, first, last)

  -- Leave visual mode before changing window, else the selection follows.
  vim.cmd 'normal! \27'

  -- A third argument of 0 suppresses the newline floaterm#send would add.
  vim.fn['floaterm#terminal#send'](focus_term(), { ref .. ' ' }, 0)
end

local function cleanup_orphans()
  local ok, ws = pcall(require, 'tabnv.workspace')
  if not ok or not ws.state or not ws.state.all_workspaces then return end

  local workspaces = ws.state.all_workspaces
  if next(workspaces) == nil then return end

  for _, bufnr in ipairs(vim.fn['floaterm#buflist#gather']()) do
    local buf_ws = vim.b[bufnr].floaterm_ws
    if buf_ws and workspaces[buf_ws] == nil then
      if ws_curr[buf_ws] == bufnr then ws_curr[buf_ws] = nil end
      vim.fn['floaterm#terminal#kill'](bufnr)
    end
  end
end

local function setup_autocmds()
  local ws_group = vim.api.nvim_create_augroup('config-floaterm-workspace', { clear = true })

  vim.api.nvim_create_autocmd('TermOpen', {
    group = ws_group,
    pattern = '*',
    callback = function(args)
      if vim.bo[args.buf].filetype == FLOATERM_FT then stamp_ws(args.buf) end
    end,
  })

  vim.api.nvim_create_autocmd('User', {
    group = ws_group,
    pattern = 'FloatermOpen',
    callback = function() stamp_ws(vim.api.nvim_get_current_buf()) end,
  })

  vim.api.nvim_create_autocmd('TabEnter', {
    group = ws_group,
    callback = function()
      local bufnr = current_ws_buf()
      if bufnr then mark_current(bufnr) end
    end,
  })

  -- Defer cleanup so tabnv finishes removing an emptied workspace first.
  vim.api.nvim_create_autocmd('TabClosed', {
    group = ws_group,
    callback = function() vim.schedule(cleanup_orphans) end,
  })

  -- Python files get <leader>le to run themselves in the workspace terminal.
  -- Buffer-local so the key stays free elsewhere.
  vim.api.nvim_create_autocmd('FileType', {
    desc = 'Python: run current file with uv',
    group = vim.api.nvim_create_augroup('floaterm-python-run', { clear = true }),
    pattern = 'python',
    callback = function(args)
      vim.keymap.set('n', '<leader>le', function()
        -- ':.' is relative to Vim's cwd, matching the bare `.env` below.
        -- Forward slashes sidestep floaterm's backslash unescaping.
        local file = (vim.fn.expand '%:.'):gsub('\\', '/')
        vim.fn['floaterm#terminal#send'](focus_term(), { ('uv run --frozen --env-file .env %s'):format(file) })
      end, { buffer = args.buf, desc = 'Run with Env' })
    end,
  })
end

---@module 'lazy'
---@type LazySpec
return {
  {
    'voldikss/vim-floaterm',
    lazy = false,
    keys = {
      { '<C-/>', toggle_term, mode = { 'n', 't' }, desc = 'Toggle floaterm' },
      { '<C-q>', kill_term, mode = { 'n', 't' }, desc = 'Kill floaterm' },
      { '<leader>uf', function() new_term(WINTYPE.FLOAT) end, desc = '[U]I: new floating term' },
      { '<leader>ub', function() new_term(WINTYPE.SPLIT) end, desc = '[U]I: new term below' },
      { '<leader>ur', function() new_term(WINTYPE.VSPLIT) end, desc = '[U]I: new term right' },
      { '<leader>u1', function() toggle_slot(SLOT_NAMES.TERM1, WINTYPE.VSPLIT) end, desc = '[U]I: term [1] (right)' },
      { '<leader>u2', function() toggle_slot(SLOT_NAMES.TERM2, WINTYPE.SPLIT) end, desc = '[U]I: term [2] (bottom)' },
      { '<leader>u3', function() toggle_slot(SLOT_NAMES.TERM3, WINTYPE.FLOAT) end, desc = '[U]I: term [3] (float)' },
      { '<leader>ul', function() cycle_term(CYCLE_DIR.LAST) end, desc = '[U]I: [L]ast term' },
      { '<leader>ui', function() cycle_term(CYCLE_DIR.FIRST) end, desc = '[U]I: F[i]rst term' },
      { '<leader>un', function() cycle_term(CYCLE_DIR.NEXT) end, desc = '[U]I: [N]ext term' },
      { '<leader>up', function() cycle_term(CYCLE_DIR.PREV) end, desc = '[U]I: [P]revious term' },
      { '<C-R>', send_selection, mode = 'x', silent = true, desc = 'Send selection to terminal' },
      { '<leader>la', send_code_ref, mode = 'x', desc = 'Send selection to [A]gent' },
    },
    init = function()
      -- Disable vim-floaterm's global toggle/kill bindings and cross-tab
      -- autohide so every action stays within the active workspace.
      vim.g.floaterm_keymap_toggle = ''
      vim.g.floaterm_keymap_kill = ''
      vim.g.floaterm_autohide = 'never'
      vim.g.floaterm_shell = s.shell
      vim.g.floaterm_opener = 'edit'
      vim.g.floaterm_wintype = WINTYPE.VSPLIT
      vim.g.floaterm_width = s.floaterm.width
      vim.g.floaterm_borderchars = '─│─│╭╮╯╰'
      vim.g.floaterm_title = s.nerd_font and '  $1/$2 ' or ' term $1/$2 '
      vim.g.floaterm_titleposition = 'center'

      setup_autocmds()
    end,
  },
}
