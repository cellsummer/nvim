-- lua/plugins/bufferline.lua
--
-- Tab-local bufferline scoped by scope.nvim, hidden when a single buffer is
-- open in the current tab.

local s = require 'config.settings'

local INDICATOR_BAR = '▎'
local MODIFIED_DOT = '●'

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
          -- Stay hidden when only a single buffer exists in the tab.
          always_show_bufferline = false,
          diagnostics = 'coc',
          diagnostics_indicator = diag_indicator,
          indicator = { icon = INDICATOR_BAR, style = 'icon' },
          separator_style = 'thin',
          show_buffer_icons = s.nerd_font,
          show_buffer_close_icons = false,
          show_close_icon = false,
          show_tab_indicators = true,
          modified_icon = MODIFIED_DOT,
          offsets = {
            { filetype = 'snacks_layout_box', text = 'Explorer', text_align = 'left', highlight = 'Directory', separator = true },
            { filetype = 'dapui_scopes', text = 'Debug', text_align = 'left', highlight = 'Directory', separator = true },
          },
        },
      }
    end,
  },
}
