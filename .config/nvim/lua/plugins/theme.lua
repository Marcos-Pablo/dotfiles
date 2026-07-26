-- Theme setup: a light/dark toggle (<leader>ut / :ThemeToggle) kept in sync
-- with Ghostty via the ~/.config/ghostty/theme-active symlink.
--
--   light -> rose-pine (dawn)
--   dark  -> tokyonight (moon), or vague — pick via `dark_theme` below
--
-- Ghostty reads the same symlink, so a freshly launched nvim always matches
-- whatever Ghostty is set to. Toggling in nvim repoints the symlink and then
-- asks you to reload Ghostty (cmd+shift+,).

-- Which colorscheme the DARK side uses: 'tokyonight' or 'vague'.
local dark_theme = 'tokyonight'

-- tokyonight options (single source of truth, referenced by apply()).
local tokyonight_opts = {
  style = 'moon', -- 'storm' | 'moon' | 'night' | 'day'
  transparent = true,
  styles = { sidebars = 'transparent', floats = 'transparent' },
}

local ghostty_link = vim.fn.expand '~/.config/ghostty/theme-active'

-- Force transparent backgrounds so the Ghostty backdrop shows through, on top
-- of whatever the colorscheme set. Re-run after every colorscheme change.
local function apply_transparency()
  vim.opt.termguicolors = true
  vim.cmd 'highlight Normal guibg=NONE ctermbg=NONE'
  vim.cmd 'highlight NormalNC guibg=NONE ctermbg=NONE'
  vim.api.nvim_set_hl(0, 'NormalFloat', { bg = 'none' })
  vim.api.nvim_set_hl(0, 'FloatBorder', { bg = 'none' })
end

-- Ensure a lazy-loaded plugin is on the runtimepath, then run fn.
local function with_plugin(name, fn)
  require('lazy').load { plugins = { name } }
  fn()
end

-- Drive herdr's UI theme explicitly by rewriting [theme] name in its config and
-- live-reloading. herdr's OSC 11 auto-detection is unreliable for the light->dark
-- direction with our background-image, so we set it by name instead. No-op if the
-- value is already correct or herdr isn't installed.
local function set_herdr_theme(theme)
  local path = vim.fn.expand '~/.config/herdr/config.toml'
  if vim.fn.filereadable(path) == 0 then
    return
  end
  local lines = vim.fn.readfile(path)
  local in_theme, idx, current = false, nil, nil
  for i, line in ipairs(lines) do
    local section = line:match '^%s*%[(.-)%]'
    if section then
      in_theme = section == 'theme'
    end
    if in_theme and not idx then
      local v = line:match '^%s*name%s*=%s*"(.-)"'
      if v ~= nil then
        idx, current = i, v
      end
    end
  end
  if not idx or current == theme then
    return
  end
  lines[idx] = 'name = "' .. theme .. '"'
  vim.fn.writefile(lines, path)
  vim.system { 'herdr', 'server', 'reload-config' } -- async, fire-and-forget
end

local Theme = {}

function Theme.apply(mode)
  if mode == 'light' then
    vim.o.background = 'light'
    with_plugin('rose-pine', function()
      require('rose-pine').setup { variant = 'dawn', styles = { transparency = true } }
      vim.cmd 'colorscheme rose-pine-dawn'
    end)
    apply_transparency()
    vim.api.nvim_set_hl(0, 'Pmenu', { bg = '#f2e9e1' })
    vim.api.nvim_set_hl(0, 'PmenuSel', { bg = '#dfdad9', bold = true })
  elseif dark_theme == 'vague' then
    vim.o.background = 'dark'
    with_plugin('vague', function()
      require('vague').setup {}
      vim.cmd 'colorscheme vague'
    end)
    apply_transparency()
    vim.api.nvim_set_hl(0, 'Pmenu', { bg = '#252535' })
    vim.api.nvim_set_hl(0, 'PmenuSel', { bg = '#3a3a52', bold = true })
  else
    -- tokyonight forces its light_style ('day') when background=light, so pin
    -- it back to dark before selecting the moon style.
    vim.o.background = 'dark'
    with_plugin('tokyonight', function()
      require('tokyonight').setup(vim.tbl_extend('force', tokyonight_opts, { style = 'moon' }))
      vim.cmd 'colorscheme tokyonight'
    end)
    apply_transparency()
    vim.api.nvim_set_hl(0, 'Pmenu', { bg = '#1e2030' })
    vim.api.nvim_set_hl(0, 'PmenuSel', { bg = '#2f334d', bold = true })
  end

  -- Keep herdr's UI chrome in sync (rose-pine-dawn for light, tokyo-night for dark).
  set_herdr_theme(mode == 'light' and 'rose-pine-dawn' or 'tokyo-night')
end

-- The symlink is the single source of truth: ".../theme-light" -> light.
function Theme.current()
  return vim.fn.resolve(ghostty_link):match 'light$' and 'light' or 'dark'
end

function Theme.toggle()
  local mode = Theme.current() == 'light' and 'dark' or 'light'
  Theme.apply(mode)
  vim.fn.system { 'ln', '-sf', 'theme-' .. mode, ghostty_link }
  vim.notify('Theme → ' .. mode .. '   (press cmd+shift+, to reload Ghostty)', vim.log.levels.INFO)
end

-- Run once at startup: fidget popup styling, keymaps, and apply the current mode.
function Theme.bootstrap()
  pcall(function()
    require('fidget').setup {
      notification = {
        window = { normal_hl = 'NormalFloat', border = 'none', winblend = 0, zindex = 60 },
      },
    }
  end)
  vim.api.nvim_create_user_command('ThemeToggle', Theme.toggle, { desc = 'Toggle light/dark theme' })
  vim.keymap.set('n', '<leader>ut', Theme.toggle, { desc = 'UI: Toggle [t]heme light/dark' })
  Theme.apply(Theme.current())
end

return {
  -- Dark (default) + bootstrap anchor: loads eagerly so there's no theme flash
  -- at startup, and its config kicks off the toggle for the whole file.
  {
    'folke/tokyonight.nvim',
    name = 'tokyonight',
    lazy = false,
    priority = 1000,
    config = function()
      Theme.bootstrap()
    end,
  },

  -- Light theme. Loaded on demand the first time you switch to light.
  {
    'rose-pine/neovim',
    name = 'rose-pine',
    lazy = true,
    priority = 1000,
  },

  -- Alternate dark theme. Set `dark_theme = 'vague'` above to use it.
  {
    'vague2k/vague.nvim',
    name = 'vague',
    lazy = true,
    priority = 1000,
  },
}
