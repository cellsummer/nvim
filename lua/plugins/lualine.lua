-- lua/plugins/lualine.lua
--
-- Statusline replacing mini.statusline. Uses flat tonal blocks with hairline
-- dividers so Neovide and nvim-gpui avoid Powerline wedge seams.

local s = require 'config.settings'

local STATUSLINE_REFRESH_MS = 200
local COMPONENT_SEP = '│'

local ICONS = s.nerd_font and {
  branch = '',
  diff = { added = '+', modified = '~', removed = '-' },
  diag = { error = ' ', warn = ' ', info = ' ', hint = '󰌵 ' },
  file = { modified = '●', readonly = '󰌾', unnamed = '[No Name]', newfile = '[New]' },
  macro = '󰑋 ',
} or {
  branch = '',
  diff = { added = '+', modified = '~', removed = '-' },
  diag = { error = 'E:', warn = 'W:', info = 'I:', hint = 'H:' },
  file = { modified = '●', readonly = '[RO]', unnamed = '[No Name]', newfile = '[New]' },
  macro = 'REC ',
}

local DISABLED_STATUSLINE_FTS = {
  'snacks_dashboard',
  'snacks_picker_list',
  'snacks_layout_box',
}

local function format_mode(mode)
  if mode == 'NORMAL' then return 'NORM' end
  if mode == 'INSERT' then return 'INS' end
  if mode == 'VISUAL' then return 'VIS' end
  if mode == 'V-LINE' then return 'V-LN' end
  if mode == 'V-BLOCK' then return 'V-BLK' end
  if mode == 'COMMAND' then return 'CMD' end
  if mode == 'REPLACE' then return 'RPL' end
  if mode == 'TERMINAL' then return 'TERM' end
  return mode:sub(1, 4)
end

local function is_recording() return vim.fn.reg_recording() ~= '' end

local function macro_label() return ICONS.macro .. '@' .. vim.fn.reg_recording() end

local function coc_status()
  local ok, status = pcall(vim.fn['coc#status'])
  if not ok or type(status) ~= 'string' then return '' end
  return vim.trim(status)
end

local function has_coc_status() return coc_status() ~= '' end

local function is_non_utf8() return vim.bo.fileencoding ~= '' and vim.bo.fileencoding ~= 'utf-8' end

local function is_non_unix() return vim.bo.fileformat ~= '' and vim.bo.fileformat ~= 'unix' end

local function indent_label()
  if vim.bo.expandtab then return vim.bo.shiftwidth .. 'sp' end
  return 'tab' .. vim.bo.tabstop
end

local function cursor_loc() return '%2l:%-2v' end

local function setup_lualine_au()
  local group = vim.api.nvim_create_augroup('config-lualine-refresh', { clear = true })

  vim.api.nvim_create_autocmd('RecordingEnter', {
    desc = 'Refresh lualine when macro recording starts',
    group = group,
    callback = function() require('lualine').refresh { place = { 'statusline' } } end,
  })

  vim.api.nvim_create_autocmd('RecordingLeave', {
    desc = 'Refresh lualine after macro recording stops',
    group = group,
    callback = function()
      -- reg_recording() still returns the register until the event finishes.
      vim.schedule(function() require('lualine').refresh { place = { 'statusline' } } end)
    end,
  })

  vim.api.nvim_create_autocmd('User', {
    desc = 'Refresh lualine on coc status updates',
    group = group,
    pattern = { 'CocStatusChange', 'CocDiagnosticChange' },
    callback = function() require('lualine').refresh { place = { 'statusline' } } end,
  })
end

---@module 'lazy'
---@type LazySpec
return {
  {
    'nvim-lualine/lualine.nvim',
    lazy = false,
    dependencies = { 'nvim-mini/mini.nvim' },
    config = function()
      require('lualine').setup {
        options = {
          theme = 'auto',
          icons_enabled = s.nerd_font,
          -- Keep per-window statuslines so unfocused splits dim cleanly and
          -- laststatus stays at the value configured in options.lua.
          globalstatus = false,
          -- Flat tonal blocks avoid 1px subpixel gaps in Neovide and nvim-gpui
          -- when fallback Nerd Fonts render Powerline wedges.
          section_separators = { left = '', right = '' },
          component_separators = { left = COMPONENT_SEP, right = COMPONENT_SEP },
          disabled_filetypes = { statusline = DISABLED_STATUSLINE_FTS },
          refresh = { statusline = STATUSLINE_REFRESH_MS },
        },
        sections = {
          lualine_a = { { 'mode', fmt = format_mode } },
          lualine_b = { { 'branch', icon = ICONS.branch }, { 'diff', symbols = ICONS.diff } },
          lualine_c = {
            { 'filetype', icon_only = true, separator = '', padding = { left = 1, right = 0 } },
            { 'filename', path = 1, symbols = ICONS.file },
            { macro_label, cond = is_recording },
          },
          lualine_x = {
            { 'diagnostics', sources = { 'coc', 'nvim_diagnostic' }, symbols = ICONS.diag },
            { coc_status, cond = has_coc_status },
            { 'searchcount' },
            { 'encoding', cond = is_non_utf8 },
            { 'fileformat', cond = is_non_unix },
          },
          lualine_y = {
            { indent_label },
            { 'filetype', icons_enabled = false },
          },
          lualine_z = {
            { 'progress', padding = { left = 1, right = 0 } },
            { cursor_loc },
          },
        },
        inactive_sections = {
          lualine_a = {},
          lualine_b = {},
          lualine_c = { { 'filename', path = 1, symbols = ICONS.file } },
          lualine_x = { { cursor_loc } },
          lualine_y = {},
          lualine_z = {},
        },
        extensions = { 'fugitive', 'quickfix', 'lazy', 'mason', 'nvim-dap-ui' },
      }

      setup_lualine_au()
    end,
  },
}
