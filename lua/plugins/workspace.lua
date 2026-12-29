-- lua/plugins/workspace.lua
--
-- Project-level workspaces via thiru/tabnv.nvim, hardened so global
-- vim-floaterm windows keep working without mode fights, :tcd corruption, or
-- accidental tab closes.
--
-- Keymaps (all leaves under <leader>w to satisfy mini.clue)
--   <C-1>..<C-9>, <leader>w1..w9, <leader>w0   jump to workspace 1..10
--   <C-,> / <C-.>, <leader>wp / <leader>wn     prev / next workspace
--   <leader>wl  last workspace      <leader>wr  rename workspace
--   <leader>wd  dir picker (tcd)    <leader>wm  move tab to workspace
--   <leader>ws  SSH picker          <leader>wt  rename tab
--   <leader>w< / <leader>w>         move tab left / right

local FLOATERM_FT = 'floaterm'
local WORKSPACE_MAX = 10
local DIRECT_WS_MAX = 9

-- config-terminal-insert in config/autocmds.lua already owns terminal insert
-- entry; tabnv's winleave/winenter pair saves 'nt' on <C-h> or <C-/> and then
-- kicks floaterm back to normal mode when re-entering.
local CLEARED_GROUPS = { 'tabnv_winleave', 'tabnv_winenter' }

-- Guard these against floaterm so a shared floaterm never runs :tcd on the
-- active workspace or causes TermLeave to auto-close an editor tab.
local GUARDED_GROUPS = { 'tabnv_bufenter', 'tabnv_termrequest', 'tabnv_termleave' }

local function is_floaterm(buf)
  local target = buf
  if not target or target == 0 or not vim.api.nvim_buf_is_valid(target) then target = vim.api.nvim_get_current_buf() end
  return vim.bo[target].filetype == FLOATERM_FT
end

local function guard_group(group_name)
  local existing = vim.api.nvim_get_autocmds { group = group_name }
  vim.api.nvim_create_augroup(group_name, { clear = true })

  for _, ac in ipairs(existing) do
    local cb = ac.callback
    if cb then
      local opts = {
        group = group_name,
        callback = function(ev)
          if is_floaterm(ev.buf) then return end
          return cb(ev)
        end,
      }
      if ac.pattern and ac.pattern ~= '' and not ac.buffer then opts.pattern = ac.pattern end
      if ac.buffer then opts.buffer = ac.buffer end
      if ac.desc then opts.desc = ac.desc end
      vim.api.nvim_create_autocmd(ac.event, opts)
    end
  end
end

local function patch_tabenter()
  vim.api.nvim_create_augroup('tabnv_tabenter', { clear = true })
  vim.api.nvim_create_autocmd('TabEnter', {
    group = 'tabnv_tabenter',
    callback = function()
      require('tabnv.workspace').update_window_title()
      vim.schedule(function()
        require('tabnv.core').state.is_term_tab = (not is_floaterm()) and require('tabnv.utils').is_terminal_buf()
      end)
    end,
  })
end

local function patch_tabnv()
  for _, group_name in ipairs(CLEARED_GROUPS) do
    vim.api.nvim_create_augroup(group_name, { clear = true })
  end

  for _, group_name in ipairs(GUARDED_GROUPS) do
    guard_group(group_name)
  end

  patch_tabenter()
end

local function ws_action(name, arg)
  return function()
    local actions = require('tabnv').actions
    if arg ~= nil then
      actions[name](arg)
    else
      actions[name]()
    end
    vim.cmd 'redrawtabline'
  end
end

local function move_tab_prompt()
  vim.ui.input({ prompt = 'Move tab to workspace (1-10): ' }, function(input)
    if not input or input == '' then return end
    local idx = tonumber(input)
    if not idx or idx % 1 ~= 0 or idx < 1 or idx > WORKSPACE_MAX then
      vim.notify(('Invalid workspace: %s (expected 1-%d)'):format(input, WORKSPACE_MAX), vim.log.levels.WARN)
      return
    end

    -- Retag visible floaterms in this tab so they move with it to the target workspace.
    for _, winid in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
      local bufnr = vim.api.nvim_win_get_buf(winid)
      if vim.bo[bufnr].filetype == FLOATERM_FT then vim.b[bufnr].floaterm_ws = idx end
    end

    require('tabnv').actions.move_tab_to_workspace(idx)
    vim.cmd 'redrawtabline'
  end)
end

local function build_keys()
  local keys = {
    { '<leader>wn', ws_action 'next_workspace', desc = '[W]orkspace [N]ext' },
    { '<leader>wp', ws_action 'previous_workspace', desc = '[W]orkspace [P]rev' },
    { '<leader>wl', ws_action 'last_active_workspace', desc = '[W]orkspace [L]ast' },
    { '<leader>wr', ws_action 'rename_workspace', desc = '[W]orkspace [R]ename' },
    { '<leader>wd', ws_action 'change_directory', desc = '[W]orkspace [D]ir picker' },
    { '<leader>wm', move_tab_prompt, desc = '[W]orkspace [M]ove tab' },
    { '<leader>ws', ws_action 'open_ssh_picker', desc = '[W]orkspace [S]SH picker' },
    { '<leader>wt', ws_action 'rename_tab', desc = '[W]orkspace rename [T]ab' },
    { '<leader>w<', ws_action 'move_tab_left', desc = '[W]orkspace move tab left' },
    { '<leader>w>', ws_action 'move_tab_right', desc = '[W]orkspace move tab right' },
    { '<C-,>', ws_action 'previous_workspace', mode = 'n', desc = 'Workspace prev' },
    { '<C-.>', ws_action 'next_workspace', mode = 'n', desc = 'Workspace next' },
  }

  for i = 1, WORKSPACE_MAX do
    local digit = tostring(i % 10)
    table.insert(keys, { '<leader>w' .. digit, ws_action('go_to_workspace', i), desc = '[W]orkspace ' .. i })
  end

  -- Leave <C-0> unbound so Neovide keeps its zoom-reset mapping in options.lua.
  for i = 1, DIRECT_WS_MAX do
    table.insert(keys, { '<C-' .. i .. '>', ws_action('go_to_workspace', i), mode = 'n', desc = 'Workspace ' .. i })
  end

  return keys
end

---@module 'lazy'
---@type LazySpec
return {
  {
    'thiru/tabnv.nvim',
    lazy = false,
    dependencies = { 'tiagovla/scope.nvim' },
    keys = build_keys(),
    config = function()
      -- Keep default keymaps and tabnv's lualine override off so snacks,
      -- bufferline, dropbar, and window-focus bindings stay intact.
      require('tabnv').setup {
        default_keymaps_enabled = false,
        lualine_enabled = false,
        os_notifications = true,
      }
      patch_tabnv()
    end,
  },
}
