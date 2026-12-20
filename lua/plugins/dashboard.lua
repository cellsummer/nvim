-- lua/plugins/dashboard.lua
--
-- Minimal startup dashboard extending folke/snacks.nvim.

local s = require 'config.settings'

local DASHBOARD_HEADER = [[
╭─────────────────────────────────────╮
│                                     │
│             N E O V I M             │
│                                     │
╰─────────────────────────────────────╯]]

local DASHBOARD_KEYS = s.nerd_font and {
  { icon = ' ', key = 'f', desc = 'Find Files', action = function() Snacks.picker.files { ignored = true } end },
  { icon = ' ', key = 'g', desc = 'Grep Text', action = function() Snacks.picker.grep() end },
  { icon = ' ', key = 'r', desc = 'Recent Files', action = function() Snacks.picker.recent() end },
  { icon = ' ', key = 'e', desc = 'Explorer', action = function() Snacks.explorer() end },
  { icon = ' ', key = 'c', desc = 'Config', action = function() Snacks.picker.files { cwd = vim.fn.stdpath 'config', ignored = true } end },
  { icon = '󰒲 ', key = 'l', desc = 'Lazy', action = ':Lazy', enabled = package.loaded.lazy ~= nil },
  { icon = ' ', key = 'q', desc = 'Quit', action = ':qa' },
} or {
  { icon = ' ', key = 'f', desc = 'Find Files', action = function() Snacks.picker.files { ignored = true } end },
  { icon = ' ', key = 'g', desc = 'Grep Text', action = function() Snacks.picker.grep() end },
  { icon = ' ', key = 'r', desc = 'Recent Files', action = function() Snacks.picker.recent() end },
  { icon = ' ', key = 'e', desc = 'Explorer', action = function() Snacks.explorer() end },
  { icon = ' ', key = 'c', desc = 'Config', action = function() Snacks.picker.files { cwd = vim.fn.stdpath 'config', ignored = true } end },
  { icon = ' ', key = 'l', desc = 'Lazy', action = ':Lazy', enabled = package.loaded.lazy ~= nil },
  { icon = ' ', key = 'q', desc = 'Quit', action = ':qa' },
}

---@module 'lazy'
---@type LazySpec
return {
  {
    'folke/snacks.nvim',
    opts = {
      dashboard = {
        enabled = true,
        preset = {
          header = DASHBOARD_HEADER,
          keys = DASHBOARD_KEYS,
        },
        -- Pure-Lua sections only: a terminal section would trigger the
        -- TermOpen autoinsert autocmd in config/autocmds.lua.
        sections = {
          { section = 'header' },
          { section = 'keys', gap = 1, padding = 1 },
          { section = 'recent_files', cwd = true, limit = 5, indent = 2, padding = 1 },
          { section = 'startup' },
        },
      },
    },
  },
}
