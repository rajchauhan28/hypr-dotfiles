return {
  -- Autocomplete (blink.cmp v1, Rust fuzzy matcher) - zero full-line AI ghost text
  -- Toggle the automatic popup with <leader>ua / :ToggleAutoSuggest (config/options.lua);
  -- <C-Space> always opens it manually.
  {
    "saghen/blink.cmp",
    version = "1.*", -- release tags ship the prebuilt Rust fuzzy-matcher binary
    dependencies = { "rafamadriz/friendly-snippets" },
    opts = {
      -- Same habits as the old nvim-cmp setup: nothing is preselected, so <CR> only
      -- accepts an item you picked (otherwise it is a plain newline), and <Tab>/<S-Tab>
      -- cycle the menu, falling back to snippet jumps, then to a normal <Tab>.
      keymap = {
        preset = "none",
        ["<C-Space>"] = { "show", "show_documentation", "hide_documentation" },
        ["<C-e>"] = { "cancel", "fallback" },
        ["<CR>"] = { "accept", "fallback" },
        ["<C-y>"] = { "select_and_accept", "fallback" },
        ["<Tab>"] = { "select_next", "snippet_forward", "fallback" },
        ["<S-Tab>"] = { "select_prev", "snippet_backward", "fallback" },
        ["<C-j>"] = { "select_next", "fallback" },
        ["<C-k>"] = { "select_prev", "fallback" },
        ["<C-n>"] = { "select_next", "fallback" },
        ["<C-p>"] = { "select_prev", "fallback" },
        ["<Down>"] = { "select_next", "fallback" },
        ["<Up>"] = { "select_prev", "fallback" },
        ["<C-b>"] = { "scroll_documentation_up", "fallback" },
        ["<C-f>"] = { "scroll_documentation_down", "fallback" },
      },
      appearance = { nerd_font_variant = "mono" },
      completion = {
        list = { selection = { preselect = false, auto_insert = false } },
        menu = {
          border = "rounded",
          auto_show = function()
            return vim.g.cmp_enabled ~= false
          end,
          -- icon + label + kind text (what lspkind's "symbol_text" mode showed)
          draw = { columns = { { "kind_icon" }, { "label", "label_description", gap = 1 }, { "kind" } } },
        },
        documentation = { auto_show = true, auto_show_delay_ms = 200, window = { border = "rounded" } },
      },
      -- Signature help pops up automatically; noice's own copy is off (plugins/ui.lua)
      signature = { enabled = true, window = { border = "rounded" } },
      sources = {
        default = { "lazydev", "lsp", "path", "snippets", "buffer" },
        providers = {
          -- lazydev only answers in buffers it is attached to (Lua config files)
          lazydev = { name = "LazyDev", module = "lazydev.integrations.blink", score_offset = 100 },
          buffer = { min_keyword_length = 3 },
        },
      },
      -- ':' and '/' completion, popping up as you type like cmp-cmdline did.
      -- Enter is not mapped here, so it always runs exactly what you typed.
      -- <Left>/<Right> stay cursor movement (the preset would steal them while the menu is open).
      cmdline = {
        keymap = { preset = "cmdline", ["<Left>"] = false, ["<Right>"] = false },
        completion = { menu = { auto_show = true } },
      },
    },
  },
}
