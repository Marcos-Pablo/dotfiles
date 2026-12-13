-- Theme setup: a picker (<leader>ut / :Theme) that selects among named themes
-- and persists the active theme in Neovim's state directory.
--
--   tokyo-night      -> tokyonight (moon), or vague via `dark_theme` below
--   rose-pine        -> rose-pine (dawn)
--   gruvbox          -> gruvbox
--   cyberdream       -> cyberdream (dark)
--   cyberdream-light -> cyberdream (light)

-- Which colorscheme the `tokyo-night` theme uses: 'tokyonight' or 'vague'.
local dark_theme = 'tokyonight'
-- Flip to `true` to re-enable transparent backgrounds (e.g. for terminal backdrops).
local transparent = true

local tokyonight_opts = {
  style = 'moon', -- 'storm' | 'moon' | 'night' | 'day'
  transparent = transparent,
  styles = transparent and { sidebars = 'transparent', floats = 'transparent' } or {},
}

local theme_state_file = vim.fs.joinpath(vim.fn.stdpath 'state', 'theme')

-- Force transparent backgrounds so the Rex terminal backdrop shows through,
-- on top of whatever the colorscheme set. Re-run after every colorscheme change.
local function apply_transparency()
  vim.opt.termguicolors = true
  vim.cmd 'highlight Normal guibg=NONE ctermbg=NONE'
  vim.cmd 'highlight NormalNC guibg=NONE ctermbg=NONE'
  -- Transparent float backgrounds, preserving each group's fg.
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

local themes = {
  {
    id = 'tokyo-night',
    background = 'dark',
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
    load = function()
      with_plugin('rose-pine', function()
        require('rose-pine').setup { variant = 'dawn', styles = { transparency = transparent } }
        vim.cmd 'colorscheme rose-pine-dawn'
      end)
      set_pmenu('#f2e9e1', '#dfdad9')
    end,
  },
  {
    id = 'gruvbox',
    background = 'dark',
    load = function()
      with_plugin('gruvbox', function()
        require('gruvbox').setup { transparent_mode = transparent }
        vim.cmd 'colorscheme gruvbox'
      end)
      set_pmenu('#3c3836', '#504945')
    end,
  },
  {
    id = 'cyberdream',
    background = 'dark',
    load = function()
      with_plugin('cyberdream', function()
        require('cyberdream').setup { variant = 'default', transparent = transparent }
        vim.cmd 'colorscheme cyberdream'
      end)
      local border = vim.api.nvim_get_hl(0, { name = 'FloatBorder', link = false })
      vim.api.nvim_set_hl(0, 'FloatBorder', vim.tbl_extend('force', border, { fg = '#7b8496' }))
    end,
  },
  {
    id = 'cyberdream-light',
    background = 'light',
    load = function()
      with_plugin('cyberdream', function()
        require('cyberdream').setup { variant = 'light', transparent = transparent }
        vim.cmd 'colorscheme cyberdream-light'
      end)
      set_pmenu('#eaeaea', '#acacac')
      local border = vim.api.nvim_get_hl(0, { name = 'FloatBorder', link = false })
      vim.api.nvim_set_hl(0, 'FloatBorder', vim.tbl_extend('force', border, { fg = '#7b8496' }))
    end,
  },
}

local themes_by_id, theme_ids = {}, {}
for _, t in ipairs(themes) do
  themes_by_id[t.id] = t
  theme_ids[#theme_ids + 1] = t.id
end

local Theme = {}

function Theme.apply(id)
  local t = themes_by_id[id] or themes_by_id['tokyo-night']
  vim.o.background = t.background
  t.load()
  if transparent then
    apply_transparency()
  end
end

function Theme.current()
  if vim.fn.filereadable(theme_state_file) == 1 then
    local lines = vim.fn.readfile(theme_state_file)
    local id = lines[1] and vim.trim(lines[1])
    if id and themes_by_id[id] then
      return id
    end
  end
  return 'tokyo-night'
end

function Theme.select(id)
  if not themes_by_id[id] then
    vim.notify('Unknown theme: ' .. tostring(id), vim.log.levels.WARN)
    return
  end
  Theme.apply(id)
  vim.fn.mkdir(vim.fn.fnamemodify(theme_state_file, ':h'), 'p')
  vim.fn.writefile({ id }, theme_state_file)
  vim.notify('Theme → ' .. id, vim.log.levels.INFO)
end

function Theme.pick()
  vim.ui.select(theme_ids, { prompt = 'Theme:' }, function(choice)
    if choice then
      Theme.select(choice)
    end
  end)
end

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
  {
    'folke/tokyonight.nvim',
    name = 'tokyonight',
    lazy = false,
    priority = 1000,
    config = function()
      Theme.bootstrap()
    end,
  },
  {
    'rose-pine/neovim',
    name = 'rose-pine',
    lazy = true,
    priority = 1000,
  },
  {
    'vague2k/vague.nvim',
    name = 'vague',
    lazy = true,
    priority = 1000,
  },
  {
    'ellisonleao/gruvbox.nvim',
    name = 'gruvbox',
    lazy = true,
    priority = 1000,
  },
  {
    'scottmckendry/cyberdream.nvim',
    name = 'cyberdream',
    lazy = true,
    priority = 1000,
  },
}
