return { -- Parser manager for Neovim's built-in treesitter
  'nvim-treesitter/nvim-treesitter',
  branch = 'main',
  build = ':TSUpdate',
  config = function()
    -- On Windows without MSVC (cl.exe), point tree-sitter-cli to MinGW gcc/g++.
    if vim.fn.has 'win32' == 1 and vim.fn.executable 'cl' == 0 and vim.fn.executable 'gcc' == 1 then
      vim.env.CC = vim.env.CC or 'gcc'
      vim.env.CXX = vim.env.CXX or 'g++'
    end

    require('nvim-treesitter').setup()

    local ts = require('nvim-treesitter')
    local ts_config = require('nvim-treesitter.config')

    -- Cache installed and available parsers to avoid filesystem hits on every FileType event
    local installed = {}
    local available = {}
    local function refresh_installed()
      installed = ts_config.get_installed()
    end
    refresh_installed()
    available = ts.get_available()

    -- Replaces auto_install = true: install missing parsers on demand and start highlighting.
    -- Skips filetypes with no parser in nvim-treesitter's registry (e.g. harpoon, oil).
    -- If a parser is mid-install, pcall fails silently and treesitter works on next open.
    vim.api.nvim_create_autocmd('FileType', {
      callback = function(args)
        local lang = vim.treesitter.language.get_lang(vim.bo[args.buf].filetype)
        if not lang then return end
        if not vim.tbl_contains(available, lang) then return end

        if not vim.tbl_contains(installed, lang) then
          ts.install({ lang })
          refresh_installed()
        end

        pcall(vim.treesitter.start, args.buf)
      end,
    })

    -- Pre-install common parsers at startup
    require('nvim-treesitter').install({
      'astro', 'bash', 'c', 'cpp', 'css', 'diff', 'dockerfile',
      'eex', 'elixir', 'git_config', 'gitignore', 'go', 'heex',
      'html', 'javascript', 'json', 'lua', 'luadoc', 'make',
      'markdown', 'markdown_inline', 'python', 'query', 'rust', 'scss',
      'templ', 'tsx', 'typescript', 'vim', 'vimdoc', 'yaml', 'zig',
    })

    -- Upstream astro/injections.scm inherits html_tags, which injects BOTH
    -- `javascript` and `typescript` onto the same `<script>` block, causing
    -- intermittent broken highlights on TS syntax (like `let prices: number[]`).
    -- Replace the astro injections query so `<script>` uses TypeScript only.
    vim.treesitter.query.set('astro', 'injections', [[
      ((comment) @injection.content
        (#set! injection.language "comment"))

      ((style_element
        (start_tag) @_no_type_lang
        (raw_text) @injection.content)
        (#not-lua-match? @_no_type_lang "%slang%s*=")
        (#not-lua-match? @_no_type_lang "%stype%s*=")
        (#set! injection.language "css"))

      ((style_element
        (start_tag
          (attribute
            (attribute_name) @_type
            (quoted_attribute_value
              (attribute_value) @_css)))
        (raw_text) @injection.content)
        (#eq? @_type "type")
        (#eq? @_css "text/css")
        (#set! injection.language "css"))

      (style_element
        (start_tag
          (attribute
            (attribute_name) @_lang_attr
            (quoted_attribute_value
              (attribute_value) @_lang_value)))
        (raw_text) @injection.content
        (#eq? @_lang_attr "lang")
        (#eq? @_lang_value "scss")
        (#set! injection.language "scss"))

      ((attribute
        (attribute_name) @_attr
        (quoted_attribute_value
          (attribute_value) @injection.content))
        (#eq? @_attr "style")
        (#set! injection.language "css"))

      (frontmatter
        (frontmatter_js_block) @injection.content
        (#set! injection.language "typescript"))

      (attribute_interpolation
        (attribute_js_expr) @injection.content
        (#set! injection.language "typescript"))

      (attribute
        (attribute_backtick_string) @injection.content
        (#set! injection.language "typescript"))

      (html_interpolation
        (permissible_text) @injection.content
        (#set! injection.language "typescript"))

      ((script_element
        (start_tag
          (attribute
            (attribute_name) @_attr
            (#eq? @_attr "type")
            (quoted_attribute_value
              (attribute_value) @_type)))
        (raw_text) @injection.content)
        (#any-of? @_type "importmap" "application/ld+json" "application/json")
        (#set! injection.language "json"))

      ((script_element
        (start_tag) @_start_tag
        (raw_text) @injection.content)
        (#not-lua-match? @_start_tag "%stype%s*=%s*[\"']importmap[\"']")
        (#not-lua-match? @_start_tag "%stype%s*=%s*[\"']application/[^\"']*json[\"']")
        (#set! injection.language "typescript"))
    ]])
  end,
}
