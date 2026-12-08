return { -- Fuzzy Finder (files, lsp, etc)
  'nvim-telescope/telescope.nvim',
  event = 'VimEnter',
  dependencies = {
    'nvim-lua/plenary.nvim',
    { -- If encountering errors, see telescope-fzf-native README for installation instructions
      'nvim-telescope/telescope-fzf-native.nvim',

      -- `build` is used to run some command when the plugin is installed/updated.
      -- This is only run then, not every time Neovim starts up.
      build = vim.fn.has 'win32' == 1
          and function(plugin)
            local cfg = vim.system({
              'cmake', '-S.', '-Bbuild', '-G', 'MinGW Makefiles', '-DCMAKE_BUILD_TYPE=Release',
            }, { cwd = plugin.dir }):wait()
            if cfg.code ~= 0 then
              error('telescope-fzf-native cmake configure failed:\n' .. (cfg.stderr or cfg.stdout or ''))
            end
            local bld = vim.system({
              'cmake', '--build', 'build', '--config', 'Release',
            }, { cwd = plugin.dir }):wait()
            if bld.code ~= 0 then
              error('telescope-fzf-native cmake build failed:\n' .. (bld.stderr or bld.stdout or ''))
            end
          end
        or 'make',

      -- `cond` is a condition used to determine whether this plugin should be
      -- installed and loaded.
      cond = function()
        if vim.fn.has 'win32' == 1 then
          return vim.fn.executable 'cmake' == 1 and vim.fn.executable 'gcc' == 1
        end
        return vim.fn.executable 'make' == 1
      end,
    },
    { 'nvim-telescope/telescope-ui-select.nvim' },

    -- Useful for getting pretty icons, but requires a Nerd Font.
    { 'nvim-tree/nvim-web-devicons', enabled = vim.g.have_nerd_font },
  },
  config = function()

    -- Telescope is a fuzzy finder that comes with a lot of different things that
    -- it can fuzzy find! It's more than just a "file finder", it can search
    -- many different aspects of Neovim, your workspace, LSP, and more!
    --
    -- The easiest way to use Telescope, is to start by doing something like:
    --  :Telescope help_tags
    --
    -- After running this command, a window will open up and you're able to
    -- type in the prompt window. You'll see a list of `help_tags` options and
    -- a corresponding preview of the help.
    --
    -- Two important keymaps to use while in Telescope are:
    --  - Insert mode: <c-/>
    --  - Normal mode: ?
    --
    -- This opens a window that shows you all of the keymaps for the current
    -- Telescope picker. This is really useful to discover what Telescope can
    -- do as well as how to actually do it!

    -- [[ Configure Telescope ]]
    -- See `:help telescope` and `:help telescope.setup()`
    local layout_actions = require 'telescope.actions.layout'
    require('telescope').setup {
      defaults = {
        -- <M-p> (right-Option+p) toggles the preview in any picker.
        mappings = {
          i = { ['<M-p>'] = layout_actions.toggle_preview },
          n = { ['<M-p>'] = layout_actions.toggle_preview },
        },
      },
      extensions = {
        ['ui-select'] = {
          require('telescope.themes').get_dropdown(),
        },
      },
    }

    -- Enable Telescope extensions if they are installed
    pcall(require('telescope').load_extension, 'fzf')
    pcall(require('telescope').load_extension, 'ui-select')

    -- See `:help telescope.builtin`
    local builtin = require 'telescope.builtin'

    -- <M-h> (right-Option+h) inside the file/grep finders toggles hidden +
    -- gitignored files, relaunching the picker and keeping whatever you typed.
    local actions = require 'telescope.actions'
    local action_state = require 'telescope.actions.state'
    local function with_hidden_toggle(run) -- run(hidden, default_text, attach_mappings)
      local function launch(hidden, text)
        run(hidden, text, function(_, map)
          map({ 'i', 'n' }, '<M-h>', function(bufnr)
            local prompt = action_state.get_current_line()
            actions.close(bufnr)
            launch(not hidden, prompt)
          end)
          return true
        end)
      end
      return function()
        launch(false, nil)
      end
    end

    local find_files = with_hidden_toggle(function(hidden, text, attach)
      builtin.find_files {
        hidden = hidden,
        no_ignore = hidden,
        default_text = text,
        attach_mappings = attach,
        prompt_title = hidden and 'Find Files (+hidden/ignored)' or 'Find Files',
      }
    end)

    local live_grep = with_hidden_toggle(function(hidden, text, attach)
      builtin.live_grep {
        additional_args = hidden and { '--hidden', '--no-ignore' } or nil,
        default_text = text,
        attach_mappings = attach,
        prompt_title = hidden and 'Live Grep (+hidden/ignored)' or 'Live Grep',
      }
    end)

    vim.keymap.set('n', '<leader>sh', builtin.help_tags, { desc = '[S]earch [H]elp' })
    vim.keymap.set('n', '<leader>sk', builtin.keymaps, { desc = '[S]earch [K]eymaps' })
    vim.keymap.set('n', '<leader>sf', find_files, { desc = '[S]earch [F]iles (<M-h> hidden)' })
    vim.keymap.set('n', '<leader>ss', builtin.builtin, { desc = '[S]earch [S]elect Telescope' })
    vim.keymap.set('n', '<leader>sw', builtin.grep_string, { desc = '[S]earch current [W]ord' })
    vim.keymap.set('n', '<leader>sg', live_grep, { desc = '[S]earch by [G]rep (<M-h> hidden)' })
    vim.keymap.set('n', '<leader>sd', builtin.diagnostics, { desc = '[S]earch [D]iagnostics' })
    vim.keymap.set('n', '<leader>sr', builtin.resume, { desc = '[S]earch [R]esume' })
    vim.keymap.set('n', '<leader>s.', builtin.oldfiles, { desc = '[S]earch Recent Files ("." for repeat)' })
    vim.keymap.set('n', '<leader><leader>', builtin.buffers, { desc = '[ ] Find existing buffers' })

    -- Slightly advanced example of overriding default behavior and theme
    vim.keymap.set('n', '<leader>/', function()
      -- You can pass additional configuration to Telescope to change the theme, layout, etc.
      builtin.current_buffer_fuzzy_find(require('telescope.themes').get_dropdown {
        winblend = 10,
        previewer = false,
      })
    end, { desc = '[/] Fuzzily search in current buffer' })

    -- It's also possible to pass additional configuration options.
    --  See `:help telescope.builtin.live_grep()` for information about particular keys
    vim.keymap.set('n', '<leader>s/', function()
      builtin.live_grep {
        grep_open_files = true,
        prompt_title = 'Live Grep in Open Files',
      }
    end, { desc = '[S]earch [/] in Open Files' })

    -- Shortcut for searching your Neovim configuration files
    vim.keymap.set('n', '<leader>sn', function()
      builtin.find_files { cwd = vim.fn.stdpath 'config' }
    end, { desc = '[S]earch [N]eovim files' })
  end,
}
