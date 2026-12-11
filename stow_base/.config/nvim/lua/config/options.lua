vim.g.mapleader = " "
vim.g.maplocalleader = "\\"

-- Line Numbers
vim.opt.number = true
vim.opt.relativenumber = true

-- Mouse & Clipboard
vim.opt.mouse = "a"
vim.opt.clipboard = "unnamedplus"

-- Indentation defaults (dynamically refined per-project by guess-indent.nvim)
vim.opt.tabstop = 4
vim.opt.shiftwidth = 4
vim.opt.expandtab = true
vim.opt.smartindent = true
vim.opt.autoindent = true

-- Search settings
vim.opt.ignorecase = true
vim.opt.smartcase = true
vim.opt.hlsearch = true
vim.opt.incsearch = true

-- Appearance & UI
vim.opt.termguicolors = true
vim.opt.signcolumn = "yes"
vim.opt.cursorline = true
vim.opt.wrap = false
vim.opt.scrolloff = 8
vim.opt.sidescrolloff = 8
vim.opt.smoothscroll = true
vim.opt.pumheight = 10

-- Split behavior (intuitive splits)
vim.opt.splitright = true
vim.opt.splitbelow = true

-- Performance & Undo
vim.opt.updatetime = 250
vim.opt.timeoutlen = 300
vim.opt.undofile = true
vim.opt.swapfile = false

-- Remote-plugin providers: no installed plugin uses them (no rplugin/ dirs),
-- so skip loading them (faster startup, no checkhealth warnings)
vim.g.loaded_python3_provider = 0
vim.g.loaded_node_provider = 0
vim.g.loaded_perl_provider = 0
vim.g.loaded_ruby_provider = 0

-- Native EditorConfig integration
vim.g.editorconfig = true

-- Clean end-of-buffer indicator
vim.opt.fillchars = { eob = " ", fold = " " }

-- Folding by syntax tree (functions, classes, blocks, markdown sections).
-- Buffers without a treesitter parser simply get no folds. All open on start.
vim.opt.foldmethod = "expr"
vim.opt.foldexpr = "v:lua.vim.treesitter.foldexpr()"
vim.opt.foldtext = "" -- show the folded line with its normal highlighting
vim.opt.foldlevel = 99
vim.opt.foldlevelstart = 99

-- Prose buffers: soft-wrap at word boundaries, spell check, move by screen line
vim.api.nvim_create_autocmd("FileType", {
  group = vim.api.nvim_create_augroup("UserProse", { clear = true }),
  pattern = { "markdown", "text", "gitcommit" },
  callback = function(ev)
    vim.opt_local.wrap = true
    vim.opt_local.linebreak = true
    vim.opt_local.breakindent = true
    vim.opt_local.spell = true
    vim.opt_local.spelllang = "en"
    -- j/k follow wrapped lines unless a count is given (5j still jumps 5 real lines)
    for _, key in ipairs({ "j", "k" }) do
      vim.keymap.set({ "n", "x" }, key, "v:count == 0 ? 'g" .. key .. "' : '" .. key .. "'", { buffer = ev.buf, expr = true })
    end
  end,
})
-- Toggle Auto Suggestions (blink.cmp reads vim.g.cmp_enabled in completion.menu.auto_show)
vim.api.nvim_create_user_command("ToggleAutoSuggest", function()
  if vim.g.cmp_enabled == false then
    vim.g.cmp_enabled = true
    vim.notify("Auto-suggestions ENABLED", vim.log.levels.INFO, { title = "Completion" })
  else
    vim.g.cmp_enabled = false
    vim.notify("Auto-suggestions DISABLED (Press <C-Space> to manually trigger)", vim.log.levels.WARN, { title = "Completion" })
  end
end, { desc = "Toggle automatic popup for autocomplete" })
