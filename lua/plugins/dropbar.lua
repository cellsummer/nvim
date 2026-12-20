-- lua/plugins/dropbar.lua
--
-- Breadcrumb winbar using native window grid space instead of floating overlays.

local s = require 'config.settings'

local BORDER_STYLE = 'rounded'
local CRUMB_SEP = s.nerd_font and '  ' or ' › '

local EXCLUDED_DROPBAR_FTS = {
  snacks_dashboard = true,
  snacks_picker_list = true,
  snacks_picker_input = true,
  snacks_layout_box = true,
  floaterm = true,
  qf = true,
  help = true,
  gitcommit = true,
  fugitive = true,
}

local function dropbar_enabled(buf, win)
  if vim.api.nvim_win_get_config(win).relative ~= '' then return false end
  if vim.bo[buf].buftype ~= '' then return false end
  if vim.api.nvim_buf_get_name(buf) == '' then return false end
  if vim.wo[win].diff then return false end
  return not EXCLUDED_DROPBAR_FTS[vim.bo[buf].filetype]
end

local function dropbar_sources(buf)
  local sources = require 'dropbar.sources'
  if vim.bo[buf].filetype == 'markdown' then return { sources.path, sources.markdown } end
  -- Omit sources.lsp because coc.nvim owns LSP rather than vim.lsp.
  return { sources.path, sources.treesitter }
end

---@module 'lazy'
---@type LazySpec
return {
  {
    'Bekaboo/dropbar.nvim',
    event = { 'BufReadPost', 'BufNewFile' },
    dependencies = { 'nvim-mini/mini.nvim' },
    opts = {
      icons = {
        enable = s.nerd_font,
        ui = {
          bar = {
            separator = CRUMB_SEP,
            extends = '…',
          },
        },
      },
      bar = {
        enable = dropbar_enabled,
        sources = dropbar_sources,
      },
      menu = {
        win_configs = { border = BORDER_STYLE },
      },
    },
  },
}
