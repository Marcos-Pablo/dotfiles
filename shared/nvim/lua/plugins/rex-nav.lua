-- Seamless Ctrl+hjkl navigation between Neovim splits and Rex panes.
-- Pairs with %AppData%\rex\init.lua (Rex passes Ctrl+hjkl through when nvim
-- is foreground; at an edge split, nvim hands focus back to Rex).
local dirs = { h = 'left', j = 'down', k = 'up', l = 'right' }

local function resolve_rex()
  if vim.fn.executable 'rex' == 1 then
    return 'rex'
  end
  if vim.env.LOCALAPPDATA then
    local fallback = vim.env.LOCALAPPDATA .. '\\Superlogical\\Rex\\rex.exe'
    if vim.fn.executable(fallback) == 1 then
      return fallback
    end
  end
  return nil
end

local function nav(key)
  local before = vim.api.nvim_get_current_win()
  vim.cmd('wincmd ' .. key)
  if vim.api.nvim_get_current_win() == before and vim.env.REX_BLOCK then
    local rex = resolve_rex()
    if rex then
      vim.system { rex, 'focus', dirs[key] }
    end
  end
end

vim.api.nvim_create_user_command('RexNav', function(o)
  nav(o.args)
end, { nargs = 1 })

for key, dir in pairs(dirs) do
  vim.keymap.set('n', '<C-' .. key .. '>', '<cmd>RexNav ' .. key .. '<cr>', {
    silent = true,
    desc = 'Nav split / Rex pane ' .. dir,
  })
  vim.keymap.set('t', '<C-' .. key .. '>', [[<C-\><C-n><cmd>RexNav ]] .. key .. '<cr>', {
    silent = true,
    desc = 'Nav split / Rex pane ' .. dir,
  })
end

-- This file configures keymaps only; it registers no lazy.nvim plugin.
return {}
