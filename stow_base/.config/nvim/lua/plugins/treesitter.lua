return {
  -- Treesitter: Highlighting, Indentation, Folding & Syntax Awareness
  -- `main` branch: the `master` branch is frozen and breaks on Neovim 0.12
  -- (directive handlers get node lists -> "attempt to call method 'range'").
  -- Needs the `tree-sitter` CLI (pacman: tree-sitter-cli) to build parsers.
  -- Folding is set globally in config/options.lua (vim.treesitter.foldexpr).
  {
    "nvim-treesitter/nvim-treesitter",
    branch = "main",
    lazy = false, -- main branch does not support lazy-loading
    build = ":TSUpdate",
    dependencies = {
      "nvim-treesitter/nvim-treesitter-context",
    },
    config = function()
      local ts = require("nvim-treesitter")

      ts.install({
        -- User Core Requirements
        "python",
        "rust",
        "c",
        "cpp",
        "c_sharp",
        "asm",
        "javascript",
        "typescript",
        "tsx",
        "html",
        "css",
        -- Prominent & Utilities
        "lua",
        "vim",
        "vimdoc",
        "bash",
        "json",
        "yaml",
        "markdown",
        "markdown_inline",
        "query",
        "regex",
      })

      -- Highlighting + indentation for every filetype that has a parser
      local function attach(buf, lang)
        if not vim.api.nvim_buf_is_valid(buf) or not pcall(vim.treesitter.start, buf, lang) then
          return
        end
        if vim.treesitter.query.get(lang, "indents") then
          vim.bo[buf].indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
        end
      end

      local available -- lazily cached list of installable parsers
      vim.api.nvim_create_autocmd("FileType", {
        group = vim.api.nvim_create_augroup("UserTreesitter", { clear = true }),
        callback = function(ev)
          local lang = vim.treesitter.language.get_lang(ev.match)
          if not lang then
            return
          end
          if vim.treesitter.language.add(lang) then
            return attach(ev.buf, lang)
          end
          -- auto_install: build a missing parser, then attach
          available = available or ts.get_available()
          if vim.list_contains(available, lang) then
            ts.install({ lang }):await(function(err)
              if not err then
                vim.schedule(function() attach(ev.buf, lang) end)
              end
            end)
          end
        end,
      })

      -- Sticky function & class headers while scrolling
      require("treesitter-context").setup({
        max_lines = 3,
        multiline_threshold = 1,
      })
    end,
  },
}
