-- lua/plugins/statuscolumn.lua
--
-- Statuscolumn gutter layout extending folke/snacks.nvim.

---@module 'lazy'
---@type LazySpec
return {
  {
    'folke/snacks.nvim',
    opts = {
      statuscolumn = {
        enabled = true,
        left = { 'mark', 'sign' },
        right = { 'fold', 'git' },
        folds = { open = false, git_hl = false },
        git = { patterns = { 'GitSign', 'MiniDiffSign' } },
      },
    },
  },
}
