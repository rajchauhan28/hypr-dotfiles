local M = {}

-- Remembered answers per folder + env: { ["/path/to/project::.venv"] = "yes" | "no" }
local store_path = vim.fn.stdpath("state") .. "/env_choices.json"

local function load_choices()
  local f = io.open(store_path, "r")
  if not f then return {} end
  local ok, data = pcall(vim.json.decode, f:read("*a"))
  f:close()
  return (ok and type(data) == "table") and data or {}
end

local function save_choice(key, choice)
  local data = load_choices()
  data[key] = choice
  local f = io.open(store_path, "w")
  if f then
    f:write(vim.json.encode(data))
    f:close()
  end
end

local function detect(cwd)
  -- 1. Python Standard / UV / Poetry Venvs
  for _, v in ipairs({ ".venv", "venv", "env", ".env" }) do
    local path = cwd .. "/" .. v
    if vim.fn.isdirectory(path) == 1 then
      return { name = v, path = path, type = "python" }
    end
  end
  -- 2. Pixi
  if vim.fn.filereadable(cwd .. "/pixi.toml") == 1 and vim.fn.isdirectory(cwd .. "/.pixi/envs/default") == 1 then
    return { name = "pixi", path = cwd .. "/.pixi/envs/default", type = "pixi" }
  end
  -- 3. Cargo (Rust)
  if vim.fn.filereadable(cwd .. "/Cargo.toml") == 1 then
    return { name = "cargo", path = cwd, type = "cargo" }
  end
  -- 4. Node (npm / pnpm / yarn)
  if vim.fn.filereadable(cwd .. "/package.json") == 1 and vim.fn.isdirectory(cwd .. "/node_modules") == 1 then
    return { name = "node", path = cwd .. "/node_modules", type = "node" }
  end
end

local function activate(env, remembered)
  local suffix = remembered and " (remembered, :EnvForget to change)" or ""
  if env.type == "python" or env.type == "pixi" then
    vim.env.VIRTUAL_ENV = env.path
    vim.env.PATH = env.path .. "/bin:" .. vim.env.PATH
    vim.notify("Activated " .. env.name .. " environment" .. suffix, vim.log.levels.INFO, { title = "Environment" })
    -- Restart LSP so pyright picks up the new Python paths
    vim.cmd("silent! LspRestart")
  elseif env.type == "node" then
    vim.env.PATH = env.path .. "/.bin:" .. vim.env.PATH
    vim.notify("Activated node_modules/.bin" .. suffix, vim.log.levels.INFO, { title = "Environment" })
    vim.cmd("silent! LspRestart")
  elseif env.type == "cargo" and not remembered then
    vim.notify("Cargo project recognized. Rust Analyzer will use this root.", vim.log.levels.INFO, { title = "Environment" })
  end
end

function M.detect_and_ask()
  local cwd = vim.fn.getcwd()

  -- Prevent asking multiple times for the same directory in one session
  if vim.g.env_asked_for == cwd then return end
  vim.g.env_asked_for = cwd

  local env = detect(cwd)
  if not env then return end

  local key = cwd .. "::" .. env.name
  local saved = load_choices()[key]

  -- Delay slightly so Noice/UI has fully loaded during VimEnter
  vim.defer_fn(function()
    if saved == "yes" then
      return activate(env, true)
    elseif saved == "no" then
      return
    end
    vim.ui.select({ "Yes", "No" }, {
      prompt = string.format("Folder has a '%s' env. Activate it? (answer is remembered)", env.name),
    }, function(choice)
      if not choice then return end -- dismissed: ask again next time
      save_choice(key, choice == "Yes" and "yes" or "no")
      if choice == "Yes" then
        activate(env, false)
      end
    end)
  end, 200)
end

function M.setup()
  vim.api.nvim_create_autocmd({ "VimEnter", "DirChanged" }, {
    group = vim.api.nvim_create_augroup("EnvDetector", { clear = true }),
    callback = M.detect_and_ask,
  })

  vim.api.nvim_create_user_command("EnvForget", function()
    local cwd = vim.fn.getcwd()
    local data = load_choices()
    for key in pairs(data) do
      if vim.startswith(key, cwd .. "::") then
        data[key] = nil
      end
    end
    local f = io.open(store_path, "w")
    if f then
      f:write(vim.json.encode(data))
      f:close()
    end
    vim.g.env_asked_for = nil
    M.detect_and_ask()
  end, { desc = "Forget the remembered env choice for this folder and ask again" })
end

return M
