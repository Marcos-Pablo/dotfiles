-- Theme setup: a picker (<leader>ut / :Theme) that selects among named themes,
-- kept in sync with Ghostty via the ~/.config/ghostty/theme-active symlink.
-- The symlink's basename is the theme id (theme-active -> theme-<id>); a freshly
-- launched nvim reads it and matches. Selecting a theme repoints the symlink and
-- reloads both Ghostty (via SIGUSR2) and herdr automatically.
--
--   tokyo-night -> tokyonight (moon), or vague via `dark_theme` below
--   rose-pine   -> rose-pine (dawn)
--   gruvbox     -> gruvbox (+ outer-wilds background)

-- Which colorscheme the `dark` theme uses: 'tokyonight' or 'vague' (internal
-- alternate; not a separate picker entry).
local dark_theme = 'tokyonight'

-- tokyonight options (single source of truth, referenced by the dark theme).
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
  -- Transparent float backgrounds, but KEEP each group's fg. nvim_set_hl
  -- replaces the whole group, so dropping fg makes borders render bright white
  -- instead of the theme's subtle color (e.g. cyberdream's #3c4048).
  for _, group in ipairs { 'NormalFloat', 'FloatBorder' } do
    local fg = vim.api.nvim_get_hl(0, { name = group, link = false }).fg
    vim.api.nvim_set_hl(0, group, { fg = fg, bg = 'none' })
  end
end

local function set_pmenu(bg, sel)
  vim.api.nvim_set_hl(0, 'Pmenu', { bg = bg })
  vim.api.nvim_set_hl(0, 'PmenuSel', { bg = sel, bold = true })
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

-- Reload Ghostty so it re-reads the theme-active symlink. Ghostty reloads its
-- config on SIGUSR2 (there is no CLI for it), so signal the process directly.
local function reload_ghostty()
  vim.system { 'pkill', '-USR2', '-x', 'ghostty' } -- async, fire-and-forget
end

-- Theme registry (ordered; drives the picker). Each `load` owns everything
-- colorscheme-specific: lazy-loading its plugin, selecting the scheme, and its
-- Pmenu tones. `background` is set before load so themes that key off
-- vim.o.background (e.g. tokyonight) pick the right variant. `herdr` is the
-- matching herdr built-in theme name.
local themes = {
  {
    id = 'tokyo-night',
    background = 'dark',
    herdr = 'tokyo-night',
    load = function()
      if dark_theme == 'vague' then
        with_plugin('vague', function()
          require('vague').setup {}
          vim.cmd 'colorscheme vague'
        end)
        set_pmenu('#252535', '#3a3a52')
      else
        with_plugin('tokyonight', function()
          require('tokyonight').setup(vim.tbl_extend('force', tokyonight_opts, { style = 'moon' }))
          vim.cmd 'colorscheme tokyonight'
        end)
        set_pmenu('#1e2030', '#2f334d')
      end
    end,
  },
  {
    id = 'rose-pine',
    background = 'light',
    herdr = 'rose-pine-dawn',
    load = function()
      with_plugin('rose-pine', function()
        require('rose-pine').setup { variant = 'dawn', styles = { transparency = true } }
        vim.cmd 'colorscheme rose-pine-dawn'
      end)
      set_pmenu('#f2e9e1', '#dfdad9')
    end,
  },
  {
    id = 'gruvbox',
    background = 'dark',
    herdr = 'gruvbox',
    load = function()
      with_plugin('gruvbox', function()
        require('gruvbox').setup { transparent_mode = true }
        vim.cmd 'colorscheme gruvbox'
      end)
      set_pmenu('#3c3836', '#504945')
    end,
  },
  {
    id = 'cyberdream',
    background = 'dark',
    herdr = 'tokyo-night', -- no cyberdream built-in; nearest coherent dark
    load = function()
      with_plugin('cyberdream', function()
        require('cyberdream').setup { transparent = true }
        vim.cmd 'colorscheme cyberdream'
      end)
      -- No set_pmenu: keep cyberdream's native transparent completion menu
      -- (its "transparency-first" look, and what the author gets). Selection
      -- stays cyberdream's own BlinkCmpMenuSelection (#3c4048).
      -- Lighten the float border from the native #3c4048 (a touch too grey) to
      -- cyberdream's `grey` token; apply_transparency() then preserves this fg.
      vim.api.nvim_set_hl(0, 'FloatBorder', { fg = '#7b8496' })
    end,
  },
}

local themes_by_id, theme_ids = {}, {}
for _, t in ipairs(themes) do
  themes_by_id[t.id] = t
  theme_ids[#theme_ids + 1] = t.id
end

local Theme = {}

-- Apply a theme's visuals in this nvim instance and sync herdr. Idempotent-ish;
-- does NOT touch the symlink (that's select()). Unknown id falls back to tokyo-night.
function Theme.apply(id)
  local t = themes_by_id[id] or themes_by_id['tokyo-night']
  vim.o.background = t.background
  t.load()
  apply_transparency()
  set_herdr_theme(t.herdr)
end

-- The symlink is the single source of truth: ".../theme-<id>" -> id.
function Theme.current()
  local id = vim.fn.resolve(ghostty_link):match 'theme%-([%w_-]+)$'
  return (id and themes_by_id[id]) and id or 'tokyo-night'
end

-- Select a theme: apply it, repoint the symlink, and reload Ghostty + herdr.
function Theme.select(id)
  if not themes_by_id[id] then
    vim.notify('Unknown theme: ' .. tostring(id), vim.log.levels.WARN)
    return
  end
  Theme.apply(id) -- also drives herdr
  vim.fn.system { 'ln', '-sf', 'theme-' .. id, ghostty_link }
  reload_ghostty()
  vim.notify('Theme → ' .. id, vim.log.levels.INFO)
end

function Theme.pick()
  vim.ui.select(theme_ids, { prompt = 'Theme:' }, function(choice)
    if choice then
      Theme.select(choice)
    end
  end)
end

-- Run once at startup: fidget popup styling, command + keymap, apply current theme.
function Theme.bootstrap()
  pcall(function()
    require('fidget').setup {
      notification = {
        window = { normal_hl = 'NormalFloat', border = 'none', winblend = 0, zindex = 60 },
      },
    }
  end)
  vim.api.nvim_create_user_command('Theme', function(o)
    if o.args ~= '' then
      Theme.select(o.args)
    else
      Theme.pick()
    end
  end, {
    nargs = '?',
    complete = function()
      return theme_ids
    end,
    desc = 'Select theme (no arg = picker)',
  })
  vim.keymap.set('n', '<leader>ut', Theme.pick, { desc = 'UI: pick [t]heme' })
  Theme.apply(Theme.current())
end

return {
  -- Dark (default) + bootstrap anchor: loads eagerly so there's no theme flash
  -- at startup, and its config kicks off the picker wiring for the whole file.
  {
    'folke/tokyonight.nvim',
    name = 'tokyonight',
    lazy = false,
    priority = 1000,
    config = function()
      Theme.bootstrap()
    end,
  },

  -- Light theme. Loaded on demand the first time you select it.
  {
    'rose-pine/neovim',
    name = 'rose-pine',
    lazy = true,
    priority = 1000,
  },

  -- Alternate dark colorscheme for the `dark` theme (set `dark_theme = 'vague'`).
  {
    'vague2k/vague.nvim',
    name = 'vague',
    lazy = true,
    priority = 1000,
  },

  -- Gruvbox theme (paired with the outer-wilds Ghostty backdrop).
  {
    'ellisonleao/gruvbox.nvim',
    name = 'gruvbox',
    lazy = true,
    priority = 1000,
  },

  -- Cyberdream theme (neon-on-black, paired with the cyberdream Ghostty backdrop).
  {
    'scottmckendry/cyberdream.nvim',
    name = 'cyberdream',
    lazy = true,
    priority = 1000,
  },
}
