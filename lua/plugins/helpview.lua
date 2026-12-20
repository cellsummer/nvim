-- lua/plugins/helpview.lua
--
-- Rich rendering for :help pages via treesitter vimdoc.

---@module 'lazy'
---@type LazySpec
return {
  {
    'OXY2DEV/helpview.nvim',
    ft = 'help',
    dependencies = { 'nvim-treesitter/nvim-treesitter', 'nvim-mini/mini.nvim' },
    opts = {
      preview = { icon_provider = 'mini' },
    },
  },
}
