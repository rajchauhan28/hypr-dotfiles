return {
  -- Neovim setup for Lua development
  {
    "folke/lazydev.nvim",
    ft = "lua",
    opts = {
      library = {
        { path = "${3rd}/luv/library", words = { "vim%.uv" } },
      },
    },
  },

  -- Mason: Package manager for LSPs, Formatters & Linters
  {
    "williamboman/mason.nvim",
    opts = {
      ui = {
        border = "rounded",
        icons = {
          package_installed = "✓",
          package_pending = "➜",
          package_uninstalled = "✗",
        },
      },
    },
    config = function(_, opts)
      require("mason").setup(opts)

      -- Formatters used by conform.nvim (plugins/editor.lua); LSP servers are
      -- installed by mason-lspconfig below. Installs run in the background.
      local tools = { "prettier", "stylua", "shfmt", "csharpier" }
      local registry = require("mason-registry")
      registry.refresh(function()
        for _, name in ipairs(tools) do
          local ok, pkg = pcall(registry.get_package, name)
          if ok and not pkg:is_installed() and not pkg:is_installing() then
            pkg:install()
          end
        end
      end)
    end,
  },

  -- LSP Configuration (servers, diagnostics, keymaps)
  {
    "neovim/nvim-lspconfig",
    dependencies = {
      "williamboman/mason.nvim",
      "williamboman/mason-lspconfig.nvim",
      "saghen/blink.cmp", -- completion capabilities (blink itself: plugins/completion.lua)
    },
    config = function()
      local mason_lspconfig = require("mason-lspconfig")
      local capabilities = require("blink.cmp").get_lsp_capabilities()

      -- Setup LSP diagnostics visuals
      local signs = { Error = " ", Warn = " ", Hint = "󰠠 ", Info = " " }
      -- Neovim 0.12 ignores sign_define() for diagnostics; icons go in vim.diagnostic.config
      local sign_text = {}
      for type, icon in pairs(signs) do
        sign_text[vim.diagnostic.severity[type:upper()]] = icon
      end

      vim.diagnostic.config({
        virtual_text = {
          prefix = "●",
          spacing = 4,
        },
        float = {
          border = "rounded",
          source = true,
        },
        signs = { text = sign_text },
        underline = true,
        update_in_insert = false,
        severity_sort = true,
      })

      -- Attach keybindings when LSP connects to a buffer
      vim.api.nvim_create_autocmd("LspAttach", {
        group = vim.api.nvim_create_augroup("UserLspConfig", {}),
        callback = function(ev)
          local map = function(mode, lhs, rhs, desc)
            vim.keymap.set(mode, lhs, rhs, { buffer = ev.buf, desc = "LSP: " .. desc })
          end

          map("n", "gd", "<cmd>Telescope lsp_definitions<cr>", "Go to Definition")
          map("n", "gD", vim.lsp.buf.declaration, "Go to Declaration")
          -- grr (not gr): Neovim's own references key; a bare `gr` would wait on grn/gra/gri
          map("n", "grr", "<cmd>Telescope lsp_references<cr>", "Find References")
          map("n", "gi", "<cmd>Telescope lsp_implementations<cr>", "Go to Implementation")
          map("n", "K", vim.lsp.buf.hover, "Hover Documentation")
          map("n", "<leader>fs", "<cmd>Telescope lsp_document_symbols<cr>", "Document Symbols")
          map("n", "<leader>ca", vim.lsp.buf.code_action, "Code Action")
          map("n", "<leader>rn", vim.lsp.buf.rename, "Smart Rename")
          -- vim.diagnostic.goto_prev/next are deprecated (removed in 0.13)
          local function jump(count)
            return function()
              vim.diagnostic.jump({
                count = count,
                on_jump = function(_, bufnr)
                  vim.diagnostic.open_float({ bufnr = bufnr, scope = "cursor", focus = false })
                end,
              })
            end
          end
          map("n", "[d", jump(-1), "Previous Diagnostic")
          map("n", "]d", jump(1), "Next Diagnostic")
          map("n", "gl", vim.diagnostic.open_float, "Line Diagnostics")
          map("n", "<leader>d", vim.diagnostic.open_float, "Line Diagnostics")
          map("n", "<leader>D", "<cmd>Telescope diagnostics bufnr=0<cr>", "Buffer Diagnostics")
        end,
      })

      -- Server settings. mason-lspconfig v2 dropped `handlers`: it calls
      -- vim.lsp.enable() for every installed server, which reads vim.lsp.config.
      vim.lsp.config("*", { capabilities = capabilities })
      vim.lsp.config("clangd", {
        cmd = {
          "clangd",
          "--background-index",
          "--clang-tidy",
          "--header-insertion=iwyu",
          "--completion-style=detailed",
        },
        -- explicit list keeps CUDA in and drops lspconfig's c.doxygen/cpp.doxygen,
        -- which checkhealth flags as unknown filetypes
        filetypes = { "c", "cpp", "objc", "objcpp", "cuda" },
      })
      vim.lsp.config("lua_ls", {
        settings = {
          Lua = {
            diagnostics = {
              globals = { "vim" },
            },
            workspace = {
              checkThirdParty = false,
            },
          },
        },
      })

      -- ts_ls only sends inlay hints when these preferences are on
      local ts_hints = {
        inlayHints = {
          includeInlayParameterNameHints = "all",
          includeInlayFunctionParameterTypeHints = true,
          includeInlayVariableTypeHints = true,
          includeInlayPropertyDeclarationTypeHints = true,
          includeInlayFunctionLikeReturnTypeHints = true,
          includeInlayEnumMemberValueHints = true,
        },
      }
      vim.lsp.config("ts_ls", { settings = { typescript = ts_hints, javascript = ts_hints } })

      -- Inline type / parameter hints, off by default
      vim.keymap.set("n", "<leader>uh", function()
        local on = not vim.lsp.inlay_hint.is_enabled()
        vim.lsp.inlay_hint.enable(on)
        vim.notify("Inlay hints " .. (on and "ON" or "OFF"), vim.log.levels.INFO, { title = "LSP" })
      end, { desc = "Toggle Inlay Hints" })

      -- Mason LSP Setup: enables every Mason-installed server, except stylua,
      -- which also has an LSP mode; formatting runs through conform instead.
      mason_lspconfig.setup({
        automatic_enable = { exclude = { "stylua" } },
        ensure_installed = {
          "pyright",       -- Python typing & definition
          "ruff",          -- Python official fast linter / PEP8
          "rust_analyzer", -- Rust
          "clangd",        -- C / C++
          "csharp_ls",     -- C#
          "asm_lsp",       -- Assembly
          "ts_ls",         -- JS / TS
          "html",          -- HTML
          "cssls",         -- CSS
          "emmet_ls",      -- HTML/CSS rapid expansion
          "lua_ls",        -- Lua
          "bashls",        -- Bash / Shell
          "jsonls",        -- JSON
          "marksman",      -- Markdown
        },
      })
    end,
  },
}
