-- ============================================================================
-- Seamless Ctrl+hjkl navigation between Rex panes and Neovim splits
-- ============================================================================
-- When the focused terminal runs (n)vim, Ctrl+hjkl passes through to Neovim
-- (which moves its own splits and calls `rex focus <dir>` at edge splits).
-- Otherwise Rex moves focus directly to the neighboring pane.
local terminal = 'com.superlogical.terminal'

local function is_vim_name(name)
  if not name or name == '' then
    return false
  end
  -- Strip Unix (/) or Windows (\) directory prefix, lowercase, and drop .exe
  name = name:match('[^/\\]*$'):lower():gsub('%.exe$', ''):gsub('^g', ''):gsub('diff$', '')
  return name == 'view' or name:match('^n?vim?x?$') ~= nil
end

local function is_vim(block_id)
  local ok, p = pcall(rex.block.call, terminal, 'process', { block_id = block_id })
  if not ok or not p or not p.foreground then
    return false
  end
  return is_vim_name(p.foreground.argv0) or is_vim_name(p.foreground.name)
end

local function navigate(direction)
  return function(ctx)
    if is_vim(ctx.block_id) then
      return false -- pass Ctrl+hjkl through to Neovim
    end
    rex.session.focus_direction { direction = direction }
    return true
  end
end

rex.bind('ctrl+h', navigate('left'))
rex.bind('ctrl+j', navigate('down'))
rex.bind('ctrl+k', navigate('up'))
rex.bind('ctrl+l', navigate('right'))

-- ============================================================================
-- Unbind Windows Rex defaults that collide with Neovim / shell
-- ============================================================================
rex.unbind('ctrl+d') -- pane.split.right    -> use Ctrl+B v
rex.unbind('ctrl+n') -- client.window.new   -> Command Palette (Ctrl+Shift+P)
rex.unbind('ctrl+p') -- pane.go_to          -> Command Palette (Ctrl+Shift+P)
rex.unbind('ctrl+g') -- favorite_picker     -> Command Palette (Ctrl+Shift+P)
rex.unbind('ctrl+[') -- pane.focus_previous -> use Ctrl+h/j/k/l or Ctrl+B o
rex.unbind('ctrl+]') -- pane.focus_next     -> use Ctrl+h/j/k/l or Ctrl+B o

-- ============================================================================
-- Tmux-style prefix bindings (Ctrl+B)
-- ============================================================================
local prefix = 'ctrl+b'

-- Double-tap prefix to send a literal Ctrl+B to the focused terminal
rex.bind(prefix .. '>' .. prefix, 'pane.send_key', { key = prefix })

-- Splits (v = vertical divider / split right, - = horizontal divider / split down)
rex.bind(prefix .. '>v', 'pane.split.right')
rex.bind(prefix .. '>-', 'pane.split.down')

-- Panes
rex.bind(prefix .. '>z', 'pane.zoom')
rex.bind(prefix .. '>x', 'pane.close')
rex.bind(prefix .. '>shift+p', 'pane.rename')
rex.bind(prefix .. '>h', 'pane.focus.left')
rex.bind(prefix .. '>j', 'pane.focus.down')
rex.bind(prefix .. '>k', 'pane.focus.up')
rex.bind(prefix .. '>l', 'pane.focus.right')
rex.bind(prefix .. '>o', 'pane.focus_next')
rex.bind(prefix .. '>[', 'pane.copy_mode.enter')

-- Tabs (tmux windows)
rex.bind(prefix .. '>c', 'client.tab.new')
rex.bind(prefix .. '>n', 'client.tab.next')
rex.bind(prefix .. '>p', 'client.tab.previous')
rex.bind(prefix .. '>shift+t', 'client.tab.rename')
rex.bind(prefix .. '>shift+x', 'client.tab.close')
for i = 1, 9 do
  rex.bind(prefix .. '>' .. i, 'client.tab.goto', { index = i })
  rex.bind('ctrl+' .. i, 'client.tab.goto', { index = i })
end

-- Sessions & config reload
rex.bind(prefix .. '>s', 'session.switch')
rex.bind(prefix .. '>shift+s', 'session.rename')
rex.bind(prefix .. '>shift+n', 'session.new')
rex.bind(prefix .. '>r', 'client.config.reload')

-- ============================================================================
-- Resize mode (Ctrl+B then Shift+R -> h/j/k/l, Shift+h/j/k/l, =, Esc/Enter)
-- ============================================================================
rex.mode('resize', { exclusive = true })
rex.bind(prefix .. '>shift+r', 'client.mode.enter', { name = 'resize' })

rex.bind('resize/h', 'pane.resize', { direction = 'left' })
rex.bind('resize/j', 'pane.resize', { direction = 'down' })
rex.bind('resize/k', 'pane.resize', { direction = 'up' })
rex.bind('resize/l', 'pane.resize', { direction = 'right' })

rex.bind('resize/shift+h', 'pane.resize', { direction = 'left', amount = 15 })
rex.bind('resize/shift+j', 'pane.resize', { direction = 'down', amount = 15 })
rex.bind('resize/shift+k', 'pane.resize', { direction = 'up', amount = 15 })
rex.bind('resize/shift+l', 'pane.resize', { direction = 'right', amount = 15 })

rex.bind('resize/=', 'pane.balance')
rex.bind('resize/enter', 'client.mode.exit')
