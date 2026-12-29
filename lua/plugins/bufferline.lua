-- lua/plugins/bufferline.lua
--
-- Tab-local bufferline scoped by scope.nvim, always visible so the tabnv
-- workspace badge stays anchored on the top right.

local s = require 'config.settings'

local INDICATOR_BAR = '▎'
local MODIFIED_DOT = '●'
local WORKSPACE_SEP = '│'

local WS_HL = {
  ACTIVE_ID = 'BufferLineTabSelected',
  INACTIVE_ID = 'BufferLineTab',
  NAME = 'BufferLineBufferVisible',
  SEP = 'BufferLineTabSeparator',
}

local DIAG_ICONS = s.nerd_font and {
  error = ' ',
  warn = ' ',
} or {
  error = 'E:',
  warn = 'W:',
}

local function diag_indicator(_, _, diagnostics_dict)
  local parts = {}
  if diagnostics_dict.error and diagnostics_dict.error > 0 then table.insert(parts, DIAG_ICONS.error .. diagnostics_dict.error) end
  if diagnostics_dict.warning and diagnostics_dict.warning > 0 then table.insert(parts, DIAG_ICONS.warn .. diagnostics_dict.warning) end
  return table.concat(parts, ' ')
end

local function workspace_tab_pos(active)
  local cur_tab = vim.api.nvim_get_current_tabpage()
  local cur_idx = 0
  local total = 0

  for _, tab in ipairs(active.tabs or {}) do
    if vim.api.nvim_tabpage_is_valid(tab) then
      total = total + 1
      if tab == cur_tab then cur_idx = total end
    end
  end

  return cur_idx, total
end

-- Use link instead of raw fg/bg so highlights follow workspace switches;
-- bufferline sets default=true on generated custom-area highlight groups.
local function workspace_items()
  local ok, ws = pcall(require, 'tabnv.workspace')
  if not ok or not ws.state or not ws.state.active_workspace then return {} end

  local active = ws.state.active_workspace
  local ids = vim.tbl_keys(ws.state.all_workspaces or {})
  table.sort(ids)

  local items = { { text = WORKSPACE_SEP, link = WS_HL.SEP } }
  for _, id in ipairs(ids) do
    local is_active = id == active.id
    local hl_group = is_active and WS_HL.ACTIVE_ID or WS_HL.INACTIVE_ID
    local label = is_active and (' [%d] '):format(id) or (' %d '):format(id)
    table.insert(items, { text = label, link = hl_group })
  end

  -- Escape literal '%' so nvim_eval_statusline renders the raw character.
  local name = (active.name or ''):gsub('%%', '%%%%')
  local cur_idx, total = workspace_tab_pos(active)
  if total > 1 and cur_idx > 0 then
    local suffix = ('(%d/%d)'):format(cur_idx, total)
    name = name ~= '' and (name .. ' ' .. suffix) or suffix
  end

  if name ~= '' then
    if #ids > 1 then table.insert(items, { text = WORKSPACE_SEP, link = WS_HL.SEP }) end
    table.insert(items, { text = (' %s '):format(name), link = WS_HL.NAME })
  end

  return items
end

local function setup_tabline_au()
  local group = vim.api.nvim_create_augroup('config-bufferline-workspace', { clear = true })
  vim.api.nvim_create_autocmd({ 'DirChanged', 'TabEnter', 'TabClosed' }, {
    desc = 'Refresh workspace badge in bufferline',
    group = group,
    callback = function() vim.cmd 'redrawtabline' end,
  })
end

---@module 'lazy'
---@type LazySpec
return {
  {
    'akinsho/bufferline.nvim',
    version = '*',
    lazy = false,
    dependencies = { 'nvim-mini/mini.nvim', 'tiagovla/scope.nvim' },
    config = function()
      local bufferline = require 'bufferline'
      bufferline.setup {
        options = {
          mode = 'buffers',
          style_preset = {
            bufferline.style_preset.no_italic,
            bufferline.style_preset.minimal,
          },
          themable = true,
          -- Keep the top bar visible so the workspace badge stays on screen.
          always_show_bufferline = true,
          diagnostics = 'coc',
          diagnostics_indicator = diag_indicator,
          indicator = { icon = INDICATOR_BAR, style = 'icon' },
          separator_style = 'thin',
          show_buffer_icons = s.nerd_font,
          show_buffer_close_icons = false,
          show_close_icon = false,
          show_tab_indicators = false,
          modified_icon = MODIFIED_DOT,
          custom_areas = {
            right = workspace_items,
          },
          offsets = {
            { filetype = 'snacks_layout_box', text = 'Explorer', text_align = 'left', highlight = 'Directory', separator = true },
            { filetype = 'dapui_scopes', text = 'Debug', text_align = 'left', highlight = 'Directory', separator = true },
          },
        },
      }

      setup_tabline_au()
    end,
  },
}
