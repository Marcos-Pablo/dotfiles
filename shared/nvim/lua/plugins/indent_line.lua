return {
  { -- Add indentation guides even on blank lines
    'lukas-reineke/indent-blankline.nvim',
    -- Enable `lukas-reineke/indent-blankline.nvim`
    -- See `:help ibl`
    main = 'ibl',
    config = function(_, opts)
      -- No hardcoded color: tokyonight defines IblIndent per style (and ibl
      -- supplies a sane fallback otherwise), so the guides follow light/dark
      -- automatically across the <leader>ut toggle.
      require('ibl').setup(opts)
    end,
    opts = {
      scope = { enabled = false },
      indent = {
        char = '▎',
        tab_char = '▎',
        highlight = { 'IblIndent' },
      },
    },
  },
}
