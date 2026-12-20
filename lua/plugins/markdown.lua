-- lua/plugins/markdown.lua
--
-- Keymaps
--   <leader>mi  paste an image from the clipboard as a markdown link
--   <leader>mp  open the coc markdown preview
--
-- Fenced code block languages and folding are set in config/options.lua.

local s = require 'config.settings'

local HEADING_ICONS = s.nerd_font and { '󰲡 ', '󰲣 ', '󰲥 ', '󰲧 ', '󰲩 ', '󰲫 ' } or { '# ', '## ', '### ', '#### ', '##### ', '###### ' }
local CHECK_UNCHECKED = s.nerd_font and '󰄱 ' or '[ ] '
local CHECK_CHECKED = s.nerd_font and '󰱒 ' or '[x] '

---@module 'lazy'
---@type LazySpec
return {
  {
    'HakonHarnes/img-clip.nvim',
    event = 'VeryLazy',
    opts = {},
    keys = {
      { '<leader>mi', '<cmd>PasteImage<cr>', desc = 'Paste [M]arkdown [I]mage' },
      {
        '<leader>mp',
        '<cmd>CocCommand markdown-preview-enhanced.openPreview<cr>',
        silent = true,
        desc = '[M]arkdown [P]review',
      },
    },
  },

  -- In-buffer rendering for headings, code blocks, checklists, quotes, and tables.
  {
    'MeanderingProgrammer/render-markdown.nvim',
    ft = { 'markdown' },
    dependencies = { 'nvim-treesitter/nvim-treesitter', 'nvim-mini/mini.nvim' },
    ---@module 'render-markdown'
    ---@type render.md.UserConfig
    opts = {
      render_modes = { 'n', 'c', 't' },
      anti_conceal = { enabled = true, above = 0, below = 0 },
      heading = { sign = false, icons = HEADING_ICONS, border = false },
      code = {
        style = 'full',
        sign = false,
        border = 'thin',
        left_pad = 1,
        right_pad = 1,
        language_icon = s.nerd_font,
        language_name = true,
      },
      bullet = { icons = { '●', '○', '◆', '◇' } },
      checkbox = {
        unchecked = { icon = CHECK_UNCHECKED },
        checked = { icon = CHECK_CHECKED },
      },
      quote = { icon = '▎' },
      dash = { icon = '─' },
      pipe_table = { preset = 'round' },
    },
  },
}
