-- Snapshot Neovim's built-in keymaps first, so the cheatsheet can leave them out
require("config.cheatsheet").snapshot_defaults()
require("config.options")
require("config.lazy")
require("config.pywal").setup()
require("config.keymaps")
require("config.env_detect").setup()
