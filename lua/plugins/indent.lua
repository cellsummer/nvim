-- lua/plugins/indent.lua
--
-- Non-animated indent and scope guides extending folke/snacks.nvim.

local INDENT_CHAR = '▏'

local EXCLUDED_INDENT_FTS = {
  markdown = true,
  text = true,
  help = true,
  snacks_dashboard = true,
  qf = true,
  floaterm = true,
}

local function indent_filter(buf)
  if vim.bo[buf].buftype ~= '' then return false end
  if vim.b[buf].snacks_indent == false or vim.g.snacks_indent == false then return false end
  return not EXCLUDED_INDENT_FTS[vim.bo[buf].filetype]
end

---@module 'lazy'
---@type LazySpec
return {
  {
    'folke/snacks.nvim',
    opts = {
      indent = {
        enabled = true,
        indent = { char = INDENT_CHAR, hl = 'SnacksIndent' },
        scope = { enabled = true, char = INDENT_CHAR, underline = false, hl = 'SnacksIndentScope' },
        animate = { enabled = false },
        filter = indent_filter,
      },
    },
  },
}
