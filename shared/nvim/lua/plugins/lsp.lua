-- LSP Plugins
return {
  {
    -- `lazydev` configures Lua LSP for your Neovim config, runtime and plugins
    -- used for completion, annotations and signatures of Neovim apis
    'folke/lazydev.nvim',
    ft = 'lua',
    opts = {
      library = {
        -- Load luvit types when the `vim.uv` word is found
        { path = 'luvit-meta/library', words = { 'vim%.uv' } },
      },
    },
  },
  { 'Bilal2453/luvit-meta', lazy = true },
  {
    -- Main LSP Configuration
    'neovim/nvim-lspconfig',
    dependencies = {
      -- Automatically install LSPs and related tools to stdpath for Neovim
      { 'williamboman/mason.nvim', config = true }, -- NOTE: Must be loaded before dependants
      { 'williamboman/mason-lspconfig.nvim' },
      'WhoIsSethDaniel/mason-tool-installer.nvim',

      -- Useful status updates for LSP.
      -- NOTE: `opts = {}` is the same as calling `require('fidget').setup({})`
      { 'j-hui/fidget.nvim', opts = {} },

      -- Allows extra capabilities provided by nvim-cmp
      'hrsh7th/cmp-nvim-lsp',
    },
    config = function()
      -- Brief aside: **What is LSP?**
      --
      -- LSP is an initialism you've probably heard, but might not understand what it is.
      --
      -- LSP stands for Language Server Protocol. It's a protocol that helps editors
      -- and language tooling communicate in a standardized fashion.
      --
      -- In general, you have a "server" which is some tool built to understand a particular
      -- language (such as `gopls`, `lua_ls`, `rust_analyzer`, etc.). These Language Servers
      -- (sometimes called LSP servers, but that's kind of like ATM Machine) are standalone
      -- processes that communicate with some "client" - in this case, Neovim!
      --
      -- LSP provides Neovim with features like:
      --  - Go to definition
      --  - Find references
      --  - Autocompletion
      --  - Symbol Search
      --  - and more!
      --
      -- Thus, Language Servers are external tools that must be installed separately from
      -- Neovim. This is where `mason` and related plugins come into play.
      --
      -- If you're wondering about lsp vs treesitter, you can check out the wonderfully
      -- and elegantly composed help section, `:help lsp-vs-treesitter`

      --  This function gets run when an LSP attaches to a particular buffer.
      --    That is to say, every time a new file is opened that is associated with
      --    an lsp (for example, opening `main.rs` is associated with `rust_analyzer`) this
      --    function will be executed to configure the current buffer
      vim.api.nvim_create_autocmd('LspAttach', {
        group = vim.api.nvim_create_augroup('kickstart-lsp-attach', { clear = true }),
        callback = function(event)
          -- NOTE: Remember that Lua is a real programming language, and as such it is possible
          -- to define small helper and utility functions so you don't have to repeat yourself.
          --
          -- In this case, we create a function that lets us more easily define mappings specific
          -- for LSP related items. It sets the mode, buffer and description for us each time.
          local map = function(keys, func, desc, mode)
            mode = mode or 'n'
            vim.keymap.set(mode, keys, func, { buffer = event.buf, desc = 'LSP: ' .. desc })
          end

          -- Jump to the definition of the word under your cursor.
          --  This is where a variable was first declared, or where a function is defined, etc.
          --  To jump back, press <C-t>.
          map('gd', require('telescope.builtin').lsp_definitions, '[G]oto [D]efinition')

          -- Find references for the word under your cursor.
          map('gr', require('telescope.builtin').lsp_references, '[G]oto [R]eferences')

          -- Jump to the implementation of the word under your cursor.
          --  Useful when your language has ways of declaring types without an actual implementation.
          map('gI', require('telescope.builtin').lsp_implementations, '[G]oto [I]mplementation')

          -- Fuzzy find all the symbols in your current workspace.
          --  Similar to document symbols, except searches over your entire project.
          map('<leader>ws', require('telescope.builtin').lsp_dynamic_workspace_symbols, '[W]orkspace [S]ymbols')

          -- Rename the variable under your cursor.
          --  Most Language Servers support renaming across files, etc.
          map('<leader>cr', vim.lsp.buf.rename, '[R]ename')

          -- Execute a code action, usually your cursor needs to be on top of an error
          -- or a suggestion from your LSP for this to activate.
          map('<leader>ca', vim.lsp.buf.code_action, '[C]ode [A]ction', { 'n', 'x' })

          -- Fuzzy find all the symbols in your current document.
          --  Symbols are things like variables, functions, types, etc.
          map('<leader>cs', require('telescope.builtin').lsp_document_symbols, '[C]ode [S]ymbols', { 'n', 'x' })

          -- WARN: This is not Goto Definition, this is Goto Declaration.
          --  For example, in C this would take you to the header.
          map('gD', vim.lsp.buf.declaration, '[G]oto [D]eclaration')

          -- The following two autocommands are used to highlight references of the
          -- word under your cursor when your cursor rests there for a little while.
          --    See `:help CursorHold` for information about when this is executed
          --
          -- When you move your cursor, the highlights will be cleared (the second autocommand).
          local client = vim.lsp.get_client_by_id(event.data.client_id)
          if client and client:supports_method(vim.lsp.protocol.Methods.textDocument_documentHighlight) then
            local highlight_augroup = vim.api.nvim_create_augroup('kickstart-lsp-highlight', { clear = false })
            vim.api.nvim_create_autocmd({ 'CursorHold', 'CursorHoldI' }, {
              buffer = event.buf,
              group = highlight_augroup,
              callback = vim.lsp.buf.document_highlight,
            })

            vim.api.nvim_create_autocmd({ 'CursorMoved', 'CursorMovedI' }, {
              buffer = event.buf,
              group = highlight_augroup,
              callback = vim.lsp.buf.clear_references,
            })

            vim.api.nvim_create_autocmd('LspDetach', {
              group = vim.api.nvim_create_augroup('kickstart-lsp-detach', { clear = true }),
              callback = function(event2)
                vim.lsp.buf.clear_references()
                vim.api.nvim_clear_autocmds { group = 'kickstart-lsp-highlight', buffer = event2.buf }
              end,
            })
          end

          -- The following code creates a keymap to toggle inlay hints in your
          -- code, if the language server you are using supports them
          --
          -- This may be unwanted, since they displace some of your code
          if client and client:supports_method(vim.lsp.protocol.Methods.textDocument_inlayHint) then
            map('<leader>uh', function()
              vim.lsp.inlay_hint.enable(not vim.lsp.inlay_hint.is_enabled { bufnr = event.buf })
            end, 'Toggle Inlay [H]ints')
          end
        end,
      })

      -- Change diagnostic symbols in the sign column (gutter)
      if vim.g.have_nerd_font then
        vim.diagnostic.config {
          signs = {
            text = {
              [vim.diagnostic.severity.ERROR] = '',
              [vim.diagnostic.severity.WARN] = '',
              [vim.diagnostic.severity.HINT] = '',
              [vim.diagnostic.severity.INFO] = '',
            },
          },
        }
      end

      -- LSP servers and clients are able to communicate to each other what features they support.
      --  By default, Neovim doesn't support everything that is in the LSP specification.
      --  When you add nvim-cmp, luasnip, etc. Neovim now has *more* capabilities.
      --  So, we create new capabilities with nvim cmp, and then broadcast that to the servers.
      -- Broadcast cmp capabilities to all servers globally.
      -- In Neovim 0.11+, vim.lsp.config('*', ...) applies to every server.
      vim.lsp.config('*', {
        capabilities = vim.tbl_deep_extend('force', vim.lsp.protocol.make_client_capabilities(), require('cmp_nvim_lsp').default_capabilities()),
      })

      -- LSP servers to install and configure.
      -- Add any additional override configuration per server.
      -- See `:help lspconfig-all` for a list of all pre-configured LSPs.
      local servers = {
        clangd = {},
        rust_analyzer = {},
        basedpyright = {
          settings = {
            basedpyright = {
              analysis = {
                typeCheckingMode = 'standard',
              },
            },
          },
        },
        ruff = {},
        lua_ls = {
          settings = {
            Lua = {
              completion = { callSnippet = 'Replace' },
              -- diagnostics = { disable = { 'missing-fields' } },
            },
          },
        },
        astro = {
          filetypes = { 'astro' },
        },
        html = {
          filetypes = { 'html', 'templ' },
        },
        tailwindcss = {
          filetypes = {
            'html', 'templ', 'astro', 'css', 'scss',
            'javascript', 'javascriptreact', 'typescript', 'typescriptreact',
          },
        },
        emmet_language_server = {
          filetypes = { 'html', 'templ', 'astro', 'css', 'scss' },
        },
        -- Uncomment the Go servers below once Go is installed on Windows:
        -- gopls = {},
        -- templ = {},
        -- sqls = {},
        -- pyright = {}, -- replaced by basedpyright (no Node.js required)
        -- ts_ls = {},   -- replaced by vtsls (configured in lua/plugins/vtsls.lua)
      }

      -- Apply server-specific settings.
      for server_name, server_config in pairs(servers) do
        if next(server_config) then
          vim.lsp.config(server_name, server_config)
        end
      end

      require('mason').setup()

      local ensure_installed = vim.tbl_keys(servers)
      vim.list_extend(ensure_installed, { 'vtsls', 'stylua', 'prettier' })
      require('mason-tool-installer').setup { ensure_installed = ensure_installed }

      -- mason-lspconfig installs servers; enable each one after installation.
      require('mason-lspconfig').setup {
        handlers = {
          function(server_name)
            vim.lsp.enable(server_name)
          end,
        },
      }

      -- stylua is a formatter managed by conform, not an LSP.
      -- nvim-lspconfig now ships lsp/stylua.lua (using --lsp) and mason-lspconfig
      -- enables it via the handler above. Disable it last so it sticks.
      vim.lsp.enable('stylua', false)

      -- zls is managed by mise alongside zig so minor versions stay in sync.
      -- ZLS 0.17's built-in Build-On-Save has a Windows regression where stale
      -- diagnostics never clear on `:w`, so we disable it here and run `zig build`
      -- asynchronously on BufWritePost below instead.
      local is_win = vim.fn.has('win32') == 1
      vim.lsp.config('zls', {
        settings = {
          zls = {
            enable_build_on_save = not is_win,
            semantic_tokens = 'partial',
          },
        },
      })
      vim.lsp.enable('zls')

      if is_win then
      local zig_diag_ns = vim.api.nvim_create_namespace('zig-build-check')
      local zig_build_jobs = {}

      local function run_zig_build_check(bufnr)
        local root = vim.fs.root(bufnr, 'build.zig')
        if not root or vim.fn.executable('zig') == 0 then
          return
        end
        if zig_build_jobs[root] then
          pcall(function()
            zig_build_jobs[root]:kill(9)
          end)
        end
        local norm_root = vim.fs.normalize(root):lower()
        local job
        job = vim.system({ 'zig', 'build' }, { cwd = root, text = true }, function(res)
          vim.schedule(function()
            if zig_build_jobs[root] ~= job then
              return
            end
            zig_build_jobs[root] = nil

            local diags_by_path = {}
            local output = (res.stderr or '') .. '\n' .. (res.stdout or '')
            for line in output:gmatch('[^\r\n]+') do
              local file, lnum, col, kind, msg = line:match('^([^:%s][^:]*):(%d+):(%d+):%s+(%a+):%s+(.+)$')
              if not file then
                file, lnum, col, kind, msg = line:match('^([A-Za-z]:[^:]+):(%d+):(%d+):%s+(%a+):%s+(.+)$')
              end
              if file and (kind == 'error' or kind == 'warning') then
                local full = file:match('^[A-Za-z]:') and file or vim.fs.joinpath(root, file)
                local key = vim.fs.normalize(full):lower()
                diags_by_path[key] = diags_by_path[key] or {}
                table.insert(diags_by_path[key], {
                  lnum = math.max(tonumber(lnum) - 1, 0),
                  col = math.max(tonumber(col) - 1, 0),
                  severity = kind == 'error' and vim.diagnostic.severity.ERROR or vim.diagnostic.severity.WARN,
                  source = 'zig build',
                  message = msg,
                })
              end
            end

            for _, b in ipairs(vim.api.nvim_list_bufs()) do
              if vim.api.nvim_buf_is_loaded(b) and vim.bo[b].filetype == 'zig' then
                local bpath = vim.fs.normalize(vim.api.nvim_buf_get_name(b)):lower()
                if vim.startswith(bpath, norm_root) then
                  vim.diagnostic.set(zig_diag_ns, b, diags_by_path[bpath] or {})
                end
              end
            end
          end)
        end)
        zig_build_jobs[root] = job
      end

      vim.api.nvim_create_autocmd({ 'BufReadPost', 'BufWritePost' }, {
        group = vim.api.nvim_create_augroup('zig-build-diagnostics', { clear = true }),
        pattern = '*.zig',
        callback = function(args)
          run_zig_build_check(args.buf)
        end,
      })
      end
    end,
  },
}
