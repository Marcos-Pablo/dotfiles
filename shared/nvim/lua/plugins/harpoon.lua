local function normalize_path(buf_name, root)
  if not buf_name or buf_name == '' then
    return ''
  end
  return vim.fs.relpath(root, buf_name) or vim.fs.normalize(buf_name)
end

return {
  'ThePrimeagen/harpoon',
  branch = 'harpoon2',
  opts = {
    menu = {
      width = vim.api.nvim_win_get_width(0) - 4,
    },
    settings = {
      save_on_toggle = true,
    },
    -- Work around plenary.path:make_relative failing on Windows in Neovim 0.13
    -- where nvim_buf_get_name() returns forward slashes while cwd uses backslashes.
    default = {
      display = function(list_item)
        return normalize_path(list_item.value, vim.uv.cwd())
      end,
      create_list_item = function(config, name)
        name = name or normalize_path(vim.api.nvim_buf_get_name(vim.api.nvim_get_current_buf()), config.get_root_dir())

        local bufnr = vim.fn.bufnr(name, false)
        local pos = { 1, 0 }
        if bufnr ~= -1 then
          pos = vim.api.nvim_win_get_cursor(0)
        end

        return {
          value = name,
          context = {
            row = pos[1],
            col = pos[2],
          },
        }
      end,
      BufLeave = function(arg, list)
        local bufname = normalize_path(vim.api.nvim_buf_get_name(arg.buf), list.config.get_root_dir())
        local item = list:get_by_value(bufname)
        if item then
          local pos = vim.api.nvim_win_get_cursor(0)
          item.context.row = pos[1]
          item.context.col = pos[2]
        end
      end,
    },
  },
  keys = function()
    local keys = {
      {
        '<leader>H',
        function()
          require('harpoon'):list():add()
        end,
        desc = 'Harpoon File',
      },
      {
        '<leader>h',
        function()
          local harpoon = require 'harpoon'
          harpoon.ui:toggle_quick_menu(harpoon:list())
        end,
        desc = 'Harpoon Quick Menu',
      },
    }

    for i = 1, 8 do
      table.insert(keys, {
        '<leader>' .. i,
        function()
          require('harpoon'):list():select(i)
        end,
        -- desc = 'Harpoon to File ' .. i,
        desc = '',
      })
    end
    return keys
  end,
}
