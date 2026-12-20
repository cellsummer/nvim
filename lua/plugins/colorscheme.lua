-- lua/plugins/colorscheme.lua
--
-- Themes. Every one is lazy except the active choice, so switching costs a
-- single edit in config/settings.lua (`M.colorscheme`) and a restart.
-- Preview them live first with <leader>ft.
--
-- Available: token, token-flint, token-ultra, token-meridian, token-temper,
--            predawn, nordic, ember, ember-soft, ember-light, codedark

local s = require 'config.settings'

local SEPARATOR_ALPHA = 0.22
local INDENT_ALPHA = 0.10
local FLOAT_SURFACE_ALPHA = 0.05

-- Keep UI surfaces free of italics to match the active theme's italic gate.
local NO_ITALIC_GROUPS = {
  'DropBarIconUISeparator',
  'DropBarCurrentContext',
  'DropBarMenuCurrentContext',
  'SnacksDashboardFooter',
  'RenderMarkdownQuote',
}

local FLOAT_LINKS = {
  Floaterm = 'NormalFloat',
  FloatermBorder = 'FloatBorder',
  FloatermTitle = 'FloatTitle',
  MiniClueBorder = 'FloatBorder',
  MiniClueTitle = 'FloatTitle',
  CocFloating = 'NormalFloat',
  CocFloatBorder = 'FloatBorder',
  CocFloatDividingLine = 'FloatBorder',
}

local DASHBOARD_LINKS = {
  SnacksDashboardHeader = 'Title',
  SnacksDashboardIcon = 'Special',
  SnacksDashboardKey = 'Special',
  SnacksDashboardDesc = 'Normal',
}

local function get_hl(name) return vim.api.nvim_get_hl(0, { name = name, link = false }) end

local function blend_color(fg, bg, alpha)
  if not fg or not bg then return nil end

  local function chan(c, shift) return math.floor(c / shift) % 256 end

  local function mix(a, b) return math.floor(a * alpha + b * (1 - alpha) + 0.5) end

  local r = mix(chan(fg, 65536), chan(bg, 65536))
  local g = mix(chan(fg, 256), chan(bg, 256))
  local b = mix(chan(fg, 1), chan(bg, 1))
  return r * 65536 + g * 256 + b
end

local function set_no_italic(name)
  local hl = get_hl(name)
  if next(hl) == nil then return end

  hl.italic = false
  vim.api.nvim_set_hl(0, name, hl)
end

-- Normalize floats, separators, and plugin groups dynamically so switching
-- themes via <leader>ft stays coherent in terminals, Neovide, and nvim-gpui.
local function apply_ui_polish()
  local hl = vim.api.nvim_set_hl
  local normal = get_hl 'Normal'
  local normal_float = get_hl 'NormalFloat'
  local float_border = get_hl 'FloatBorder'

  -- Give floats explicit fg/bg when a theme omits either, preventing
  -- see-through patches under Neovide shadows or nvim-gpui multigrid layers.
  if normal.bg then
    local float_bg = normal_float.bg or blend_color(normal.fg, normal.bg, FLOAT_SURFACE_ALPHA) or normal.bg
    if not normal_float.bg or not normal_float.fg then
      normal_float.bg = float_bg
      normal_float.fg = normal_float.fg or normal.fg
      hl(0, 'NormalFloat', normal_float)
    end
    if not float_border.bg or not float_border.fg then
      float_border.bg = float_border.bg or float_bg
      float_border.fg = float_border.fg or blend_color(normal.fg, normal.bg, SEPARATOR_ALPHA)
      hl(0, 'FloatBorder', float_border)
    end
  end

  for group, target in pairs(FLOAT_LINKS) do
    hl(0, group, { link = target })
  end

  for group, target in pairs(DASHBOARD_LINKS) do
    hl(0, group, { link = target })
  end

  hl(0, 'DapBreak', { link = 'DiagnosticError' })
  hl(0, 'DapStop', { link = 'DiagnosticWarn' })

  local win_sep = get_hl 'WinSeparator'
  if normal.fg and normal.bg and (not win_sep.fg or win_sep.fg == normal.fg) then
    hl(0, 'WinSeparator', { fg = blend_color(normal.fg, normal.bg, SEPARATOR_ALPHA), bg = normal.bg })
  end

  local cl_nr = get_hl 'CursorLineNr'
  cl_nr.bold = true
  cl_nr.italic = false
  hl(0, 'CursorLineNr', cl_nr)

  local indent = get_hl 'SnacksIndent'
  if not indent.fg and normal.fg and normal.bg then
    hl(0, 'SnacksIndent', { fg = blend_color(normal.fg, normal.bg, INDENT_ALPHA) })
  end

  local comment = get_hl 'Comment'
  if comment.fg then hl(0, 'SnacksDashboardFooter', { fg = comment.fg, italic = false }) end

  for _, group in ipairs(NO_ITALIC_GROUPS) do
    set_no_italic(group)
  end
end

-- Predawn does not define float or picker groups, and leaves the statusline
-- emphasising the git branch over the file path. Fix both after it loads.
local function predawn_overrides()
  local hl = vim.api.nvim_set_hl
  hl(0, 'NormalFloat', { fg = '#F1F1F1', bg = '#232323' })
  hl(0, 'FloatBorder', { fg = '#777777', bg = '#232323' })
  hl(0, 'FloatTitle', { fg = '#F18260', bg = '#232323', bold = true })
  hl(0, 'SnacksPickerDir', { fg = '#92BFBF' })
  hl(0, 'MiniStatuslineFilename', { link = 'StatusLine' })
  hl(0, 'MiniStatuslineDevinfo', { link = 'StatusLineNC' })
end

vim.api.nvim_create_autocmd('ColorScheme', {
  desc = 'Apply cross-theme UI polish',
  group = vim.api.nvim_create_augroup('config-ui-polish', { clear = true }),
  callback = function()
    if vim.g.colors_name == 'predawn' then predawn_overrides() end
    apply_ui_polish()
    -- Re-apply after plugin ColorScheme hooks (such as coc's hi default) settle.
    vim.schedule(apply_ui_polish)
  end,
})

local active = s.colorscheme

---@module 'lazy'
---@type LazySpec
return {
  {
    'cellsummer/vim-colors', -- provides predawn
    lazy = active ~= 'predawn',
    priority = 1000,
    config = function()
      vim.o.termguicolors = true
      vim.g.predawn_disable_italic = 1
      if active == 'predawn' then
        vim.cmd.colorscheme 'predawn'
        predawn_overrides()
      end
    end,
  },

  {
    "wtfox/luna.nvim",
    lazy = false,
    priority = 1000,
    opts = {},
  },

  {
    'AlexvZyl/nordic.nvim',
    lazy = active ~= 'nordic',
    priority = 1000,
    config = function()
      local c = require 'nordic.colors'
      require('nordic').load {
        nordic = { reduced_blue = true },
        override = { Visual = { bg = c.gray2 } },
      }
    end,
  },

  {
    'ember-theme/nvim',
    name = 'ember',
    lazy = not vim.startswith(active, 'ember'),
    priority = 1000,
    config = function()
      local variant = vim.startswith(active, 'ember') and active or 'ember'
      require('ember').setup { variant = variant }
      if vim.startswith(active, 'ember') then vim.cmd.colorscheme 'ember' end
    end,
  },

  {
    'ThorstenRhau/token',
    version = '*', -- tagged releases, not untagged commits on main
    lazy = not vim.startswith(active, 'token'),
    priority = 1000,
    config = function()
      -- Integrations are opt-in since v2; these are the supported plugins
      -- this config actually loads. Dark or light comes from 'background'.
      require('token').setup {
        -- A global gate: applied last, so it also covers plugin groups and
        -- any override, not just the stock italic comments and quotes.
        attributes = { italic = false },
        plugins = {
          dap_ui = true,
          flash = true,
          fugitive = true,
          gitsigns = true,
          lazy = true,
          mason = true,
          mini = true,
          render_markdown = true,
          snacks = true,
          todo_comments = true,
        },
      }
      -- 'token', 'token-flint', 'token-ultra', ... are all valid names, so
      -- the setting doubles as the appearance.
      if vim.startswith(active, 'token') then vim.cmd.colorscheme(active) end
    end,
  },

  {
    'tomasiser/vim-code-dark',
    lazy = active ~= 'codedark',
    priority = 1000,
    config = function()
      if active == 'codedark' then vim.cmd.colorscheme 'codedark' end
    end,
  },

  -- Inline virtual color dots for hex/rgb/hsl literals without altering text bg.
  {
    'brenoprata10/nvim-highlight-colors',
    event = { 'BufReadPost', 'BufNewFile' },
    opts = {
      render = 'virtual',
      virtual_symbol = '●',
      virtual_symbol_prefix = '',
      virtual_symbol_suffix = ' ',
      virtual_symbol_position = 'inline',
      enable_hex = true,
      enable_short_hex = true,
      enable_rgb = true,
      enable_hsl = true,
      enable_named_colors = false,
    },
  },
}
