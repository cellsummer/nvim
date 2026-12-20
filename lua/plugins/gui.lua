-- lua/plugins/gui.lua
--
-- Frontend-aware visual polish for Neovide and nvim-gpui.
-- Leaves guifont, window opacity, and cursor animation settings untouched so
-- user preferences in config/options.lua and frontend configs stay intact.

local NEOVIDE_PADDING = {
  top = 8,
  bottom = 6,
  left = 10,
  right = 10,
}

local NEOVIDE_FLOAT = {
  shadow = true,
  z_height = 8,
  light_angle = 45,
  light_radius = 6,
  corner_radius = 0.25,
  blur_x = 2.0,
  blur_y = 2.0,
}

local function apply_neovide()
  vim.g.neovide_padding_top = NEOVIDE_PADDING.top
  vim.g.neovide_padding_bottom = NEOVIDE_PADDING.bottom
  vim.g.neovide_padding_left = NEOVIDE_PADDING.left
  vim.g.neovide_padding_right = NEOVIDE_PADDING.right

  vim.g.neovide_floating_shadow = NEOVIDE_FLOAT.shadow
  vim.g.neovide_floating_z_height = NEOVIDE_FLOAT.z_height
  vim.g.neovide_light_angle_degrees = NEOVIDE_FLOAT.light_angle
  vim.g.neovide_light_radius = NEOVIDE_FLOAT.light_radius
  vim.g.neovide_floating_corner_radius = NEOVIDE_FLOAT.corner_radius
  vim.g.neovide_floating_blur_amount_x = NEOVIDE_FLOAT.blur_x
  vim.g.neovide_floating_blur_amount_y = NEOVIDE_FLOAT.blur_y
end

local function is_nvim_gpui() return vim.g.nvim_gpui == true or vim.env.NVIM_GPUI == '1' end

-- Ensure GPUI multigrid floats never render with nil background holes.
local function apply_gpui()
  local normal = vim.api.nvim_get_hl(0, { name = 'Normal', link = false })
  if not normal.bg then return end

  local normal_float = vim.api.nvim_get_hl(0, { name = 'NormalFloat', link = false })
  if not normal_float.bg then
    normal_float.bg = normal.bg
    normal_float.fg = normal_float.fg or normal.fg
    vim.api.nvim_set_hl(0, 'NormalFloat', normal_float)
  end

  local float_border = vim.api.nvim_get_hl(0, { name = 'FloatBorder', link = false })
  if not float_border.bg then
    float_border.bg = normal_float.bg
    vim.api.nvim_set_hl(0, 'FloatBorder', float_border)
  end
end

local function apply_gui_polish()
  if vim.g.neovide then apply_neovide() end
  if is_nvim_gpui() then apply_gpui() end
end

apply_gui_polish()

vim.api.nvim_create_autocmd('UIEnter', {
  desc = 'Apply GUI frontend visual polish on late UI attach',
  group = vim.api.nvim_create_augroup('config-gui-polish', { clear = true }),
  callback = apply_gui_polish,
})

return {}
