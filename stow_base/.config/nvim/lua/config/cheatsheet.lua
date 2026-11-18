local M = {}

-- Define GNOME-style keycap highlight groups
local function setup_highlights()
  vim.api.nvim_set_hl(0, "KbdHeader", { fg = "#bb9af7", bold = true })
  vim.api.nvim_set_hl(0, "KbdDesc",   { fg = "#c0caf5" })
  vim.api.nvim_set_hl(0, "KbdKey",    { bg = "#283457", fg = "#7dcfff", bold = true })
  vim.api.nvim_set_hl(0, "KbdMod",    { bg = "#3b4261", fg = "#ff9e64", bold = true })
  vim.api.nvim_set_hl(0, "KbdPlus",   { fg = "#565f89", bold = true })
  vim.api.nvim_set_hl(0, "KbdBorder", { fg = "#7aa2f7" })
end

-- The shortcut list is generated from the live keymaps (every map with a `desc`),
-- so it can't drift from the real bindings. Neovim's own default maps are left
-- out via a snapshot taken in init.lua before the config runs.
local MODES = { "n", "x", "i", "t" }
local MODE_LABEL = { x = "Visual", i = "Insert", t = "Terminal" }
local SKIP_LHS = { ["<C-_>"] = true } -- terminal alias of <C-/>

local defaults -- set of "mode\0lhs\0desc" present before the user config loaded

function M.snapshot_defaults()
  defaults = {}
  for _, mode in ipairs(MODES) do
    for _, km in ipairs(vim.api.nvim_get_keymap(mode)) do
      defaults[mode .. "\0" .. km.lhs .. "\0" .. tostring(km.desc)] = true
    end
  end
end

-- Category rules, first match wins; `lhs` has the leader written as <leader>
local CATEGORIES = {
  { name = "LSP & CODE INTELLIGENCE", match = function(lhs, desc)
      return desc:find("^LSP:") or lhs:find("^<leader>c") or lhs:find("^<leader>[dD]$") or lhs == "<leader>rn"
        or lhs == "<leader>uh" or desc:lower():find("reference")
    end },
  { name = "SPLITS & WINDOWS", match = function(lhs)
      return lhs:find("^<leader>s") or lhs:find("^<C%-[HJKLhjkl]>$")
        or vim.list_contains({ "<C-Up>", "<C-Down>", "<C-Left>", "<C-Right>" }, lhs)
    end },
  { name = "MINIMAP", match = function(_, desc) return desc:find("Minimap") end },
  { name = "FILES & SEARCH", match = function(lhs)
      return lhs:find("^<leader>f") or lhs == "<leader>e" or lhs == "<leader>o" or lhs == "-"
    end },
  { name = "BUFFERS & TABS", match = function(lhs)
      return lhs:find("^<leader>b") or lhs == "[b" or lhs == "]b" or lhs == "<Tab>" or lhs == "<S-Tab>"
    end },
  { name = "GIT", match = function(lhs) return lhs:find("^<leader>g") or lhs == "[h" or lhs == "]h" end },
  { name = "MARKDOWN & MEDIA", match = function(lhs) return lhs:find("^<leader>m") or lhs == "<leader>ov" end },
  { name = "RUN CODE", match = function(lhs) return lhs:find("^<leader>r") end },
  { name = "TERMINAL", match = function(lhs) return lhs:find("^<leader>t") or lhs == "<C-Bslash>" or lhs == "<C-\\>" end },
  { name = "UI, THEME & HELP", match = function(lhs) return lhs:find("^<leader>[uk?hwq]") end },
  { name = "EDITING", match = function() return true end },
}

local SPECIAL = {
  Space = "␣ Space", Tab = "󰌌 Tab", CR = "Enter", Esc = "Esc", BS = "Backspace",
  Up = "↑", Down = "↓", Left = "←", Right = "→", lt = "<", Bslash = "\\", Bar = "|",
}
local MOD = { C = "󰘵 Ctrl", S = "󰘶 Shift", M = "Alt", A = "Alt" }

-- "<leader>sv" -> "[ ␣ Space ] [ s ] [ v ]", "<C-S-v>" -> "[ Ctrl ] [ Shift ] + [ v ]"
local function render_keys(lhs)
  local parts = {}
  local i = 1
  while i <= #lhs do
    local special = lhs:match("^<[^<>]+>", i)
    if special and special == "<leader>" then
      parts[#parts + 1] = "[ ␣ Space ]"
      i = i + #special
    elseif special then
      local inner = special:sub(2, -2)
      local mods = {}
      while inner:find("^[CSMA]%-.") do
        mods[#mods + 1] = "[ " .. MOD[inner:sub(1, 1)] .. " ]"
        inner = inner:sub(3)
      end
      local key = SPECIAL[inner] or (#mods > 0 and #inner == 1 and inner:lower()) or inner
      local keycap = "[ " .. key .. " ]"
      parts[#parts + 1] = #mods > 0 and (table.concat(mods, " ") .. " + " .. keycap) or keycap
      i = i + #special
    else
      local ch = lhs:match("^[%z\1-\127\194-\244][\128-\191]*", i)
      parts[#parts + 1] = "[ " .. (ch == " " and "␣ Space" or ch) .. " ]"
      i = i + #ch
    end
  end
  return table.concat(parts, " ")
end

local function collect_rows()
  local leader = vim.g.mapleader or "\\"
  local rows, by_desc = {}, {}
  local function add(mode, km)
    local desc = km.desc
    if not desc or desc == "" or km.lhs:find("^<Plug>") or SKIP_LHS[km.lhs] or desc:find("^which%-key") then
      return
    end
    if defaults and defaults[mode .. "\0" .. km.lhs .. "\0" .. desc] then
      return
    end
    local lhs = km.lhs:gsub("^<Space>", " ")
    if leader == " " and lhs:sub(1, 1) == " " then
      lhs = "<leader>" .. lhs:sub(2)
    elseif leader ~= " " and lhs:sub(1, #leader) == leader then
      lhs = "<leader>" .. lhs:sub(#leader + 1)
    end
    local row = by_desc[desc]
    if not row then
      row = { desc = desc:gsub("^LSP: ", ""), raw_desc = desc, lhs = {}, seen = {}, modes = {} }
      by_desc[desc] = row
      rows[#rows + 1] = row
    end
    row.modes[mode] = true
    if not row.seen[lhs] then
      row.seen[lhs] = true
      table.insert(row.lhs, lhs)
    end
  end

  for _, mode in ipairs(MODES) do
    for _, km in ipairs(vim.api.nvim_get_keymap(mode)) do add(mode, km) end
    -- buffer-local maps (LSP, git) from regular file buffers
    for _, buf in ipairs(vim.api.nvim_list_bufs()) do
      if vim.api.nvim_buf_is_loaded(buf) and vim.bo[buf].buftype == "" then
        for _, km in ipairs(vim.api.nvim_buf_get_keymap(buf, mode)) do add(mode, km) end
      end
    end
  end
  return rows
end

function M.build_sections()
  local sections, by_name = {}, {}
  for _, cat in ipairs(CATEGORIES) do
    by_name[cat.name] = { category = cat.name, items = {} }
  end
  for _, row in ipairs(collect_rows()) do
    table.sort(row.lhs, function(a, b) return #a < #b or (#a == #b and a < b) end)
    local cat
    for _, c in ipairs(CATEGORIES) do
      if c.match(row.lhs[1], row.raw_desc) then cat = c break end
    end
    local desc = row.desc
    if not row.modes.n then
      for _, m in ipairs(MODES) do
        if row.modes[m] and MODE_LABEL[m] then desc = desc .. " (" .. MODE_LABEL[m] .. ")" break end
      end
    end
    local keys = vim.tbl_map(render_keys, row.lhs)
    table.insert(by_name[cat.name].items, { desc = desc, keys = table.concat(keys, "  or  ") })
  end
  for _, cat in ipairs(CATEGORIES) do
    local s = by_name[cat.name]
    if #s.items > 0 then
      table.sort(s.items, function(a, b) return a.desc < b.desc end)
      sections[#sections + 1] = s
    end
  end
  for _, s in ipairs(M.static_sections) do sections[#sections + 1] = s end
  return sections
end

-- Not keymaps: controls of the cheatsheet window itself (see attach_draggable)
M.static_sections = {
  { category = "THIS WINDOW (DRAG & RESIZE)", items = {
    { desc = "Mouse: Drag Window Body",           keys = "[ Click & Drag ]" },
    { desc = "Mouse: Drag Bottom/Right Edge",     keys = "[ Drag Border / Corner ]" },
    { desc = "Keyboard: Move Window Position",    keys = "[ Alt ] + [ ↑ / ↓ / ← / → ]" },
    { desc = "Keyboard: Resize Window Size",      keys = "[ + / - ]  or  [ > / < ]" },
    { desc = "Keyboard: Re-center Window",        keys = "[ = ]" },
  }},
}

-- Attaches mouse dragging and keyboard resizing to any floating window
function M.attach_draggable(win, buf)
  local drag_mode = nil
  local last_mouse = nil

  local function on_click()
    local pos = vim.fn.getmousepos()
    last_mouse = { row = pos.screenrow, col = pos.screencol }
    local cfg = vim.api.nvim_win_get_config(win)
    local cur_row = type(cfg.row) == "number" and cfg.row or (type(cfg.row) == "table" and cfg.row[false] or 0)
    local cur_col = type(cfg.col) == "number" and cfg.col or (type(cfg.col) == "table" and cfg.col[false] or 0)
    local cur_w = type(cfg.width) == "number" and cfg.width or 80
    local cur_h = type(cfg.height) == "number" and cfg.height or 25

    -- Screen coordinates of the window's bottom and right edges (border included)
    local right_edge = cur_col + cur_w + 2
    local bottom_edge = cur_row + cur_h + 2

    local dist_to_bottom = math.abs(pos.screenrow - bottom_edge)
    local dist_to_right = math.abs(pos.screencol - right_edge)

    -- If clicked near bottom border or right border, or within 2 cells of inner bottom/right edge
    if dist_to_bottom <= 3 or dist_to_right <= 4 or (pos.winrow > 0 and pos.winrow >= cur_h - 2) or (pos.wincol > 0 and pos.wincol >= cur_w - 3) then
      drag_mode = "resize"
    else
      drag_mode = "move"
    end
  end

  local function on_drag()
    if not drag_mode or not last_mouse then return end
    local pos = vim.fn.getmousepos()
    local dr = pos.screenrow - last_mouse.row
    local dc = pos.screencol - last_mouse.col
    if dr == 0 and dc == 0 then return end
    last_mouse = { row = pos.screenrow, col = pos.screencol }

    local cfg = vim.api.nvim_win_get_config(win)
    local cur_row = type(cfg.row) == "number" and cfg.row or (type(cfg.row) == "table" and cfg.row[false] or 0)
    local cur_col = type(cfg.col) == "number" and cfg.col or (type(cfg.col) == "table" and cfg.col[false] or 0)
    local cur_w = type(cfg.width) == "number" and cfg.width or 80
    local cur_h = type(cfg.height) == "number" and cfg.height or 25

    if drag_mode == "move" then
      local new_row = math.max(0, math.min(vim.o.lines - 5, cur_row + dr))
      local new_col = math.max(0, math.min(vim.o.columns - 10, cur_col + dc))
      vim.api.nvim_win_set_config(win, {
        relative = "editor",
        row = new_row,
        col = new_col,
      })
    elseif drag_mode == "resize" then
      local new_h = math.max(8, math.min(vim.o.lines - 2, cur_h + dr))
      local new_w = math.max(35, math.min(vim.o.columns - 2, cur_w + dc))
      vim.api.nvim_win_set_config(win, {
        relative = "editor",
        row = cur_row,
        col = cur_col,
        width = new_w,
        height = new_h,
      })
    end
  end

  local function on_release()
    drag_mode = nil
    last_mouse = nil
  end

  local bopts = { buffer = buf, silent = true, nowait = true }
  vim.keymap.set({ "n", "v" }, "<LeftMouse>", on_click, bopts)
  vim.keymap.set({ "n", "v" }, "<LeftDrag>", on_drag, bopts)
  vim.keymap.set({ "n", "v" }, "<LeftRelease>", on_release, bopts)

  -- Keyboard repositioning (Alt + Arrows or Alt + h/j/k/l)
  local function move_win(dr, dc)
    local cfg = vim.api.nvim_win_get_config(win)
    local cur_row = type(cfg.row) == "number" and cfg.row or (type(cfg.row) == "table" and cfg.row[false] or 0)
    local cur_col = type(cfg.col) == "number" and cfg.col or (type(cfg.col) == "table" and cfg.col[false] or 0)
    local new_row = math.max(0, math.min(vim.o.lines - 5, cur_row + dr))
    local new_col = math.max(0, math.min(vim.o.columns - 10, cur_col + dc))
    vim.api.nvim_win_set_config(win, {
      relative = "editor",
      row = new_row,
      col = new_col,
    })
  end

  -- Keyboard resizing (+ / - / > / < or Ctrl + Arrows)
  local function resize_win(dh, dw)
    local cfg = vim.api.nvim_win_get_config(win)
    local cur_row = type(cfg.row) == "number" and cfg.row or (type(cfg.row) == "table" and cfg.row[false] or 0)
    local cur_col = type(cfg.col) == "number" and cfg.col or (type(cfg.col) == "table" and cfg.col[false] or 0)
    local cur_w = type(cfg.width) == "number" and cfg.width or 80
    local cur_h = type(cfg.height) == "number" and cfg.height or 25
    local new_h = math.max(8, math.min(vim.o.lines - 2, cur_h + dh))
    local new_w = math.max(35, math.min(vim.o.columns - 2, cur_w + dw))
    vim.api.nvim_win_set_config(win, {
      relative = "editor",
      row = cur_row,
      col = cur_col,
      width = new_w,
      height = new_h,
    })
  end

  -- Center window
  local function center_win()
    local cfg = vim.api.nvim_win_get_config(win)
    local cur_w = type(cfg.width) == "number" and cfg.width or 80
    local cur_h = type(cfg.height) == "number" and cfg.height or 25
    local r = math.floor((vim.o.lines - cur_h) / 2)
    local c = math.floor((vim.o.columns - cur_w) / 2)
    vim.api.nvim_win_set_config(win, {
      relative = "editor",
      row = r,
      col = c,
    })
  end

  vim.keymap.set("n", "<M-Up>",    function() move_win(-2, 0) end, bopts)
  vim.keymap.set("n", "<M-Down>",  function() move_win(2, 0) end, bopts)
  vim.keymap.set("n", "<M-Left>",  function() move_win(0, -3) end, bopts)
  vim.keymap.set("n", "<M-Right>", function() move_win(0, 3) end, bopts)
  vim.keymap.set("n", "<M-k>",     function() move_win(-2, 0) end, bopts)
  vim.keymap.set("n", "<M-j>",     function() move_win(2, 0) end, bopts)
  vim.keymap.set("n", "<M-h>",     function() move_win(0, -3) end, bopts)
  vim.keymap.set("n", "<M-l>",     function() move_win(0, 3) end, bopts)

  vim.keymap.set("n", "<C-Up>",    function() resize_win(2, 0) end, bopts)
  vim.keymap.set("n", "<C-Down>",  function() resize_win(-2, 0) end, bopts)
  vim.keymap.set("n", "<C-Right>", function() resize_win(0, 3) end, bopts)
  vim.keymap.set("n", "<C-Left>",  function() resize_win(0, -3) end, bopts)
  vim.keymap.set("n", "+",         function() resize_win(2, 0) end, bopts)
  vim.keymap.set("n", "-",         function() resize_win(-2, 0) end, bopts)
  vim.keymap.set("n", ">",         function() resize_win(0, 3) end, bopts)
  vim.keymap.set("n", "<",         function() resize_win(0, -3) end, bopts)
  vim.keymap.set("n", "=",         center_win, bopts)
end



function M.open()
  setup_highlights()

  local lines = {}
  local highlights = {}

  local sections = M.build_sections()
  local col_desc_width = 30
  for _, cat in ipairs(sections) do
    for _, item in ipairs(cat.items) do
      col_desc_width = math.max(col_desc_width, #item.desc + 2)
    end
  end

  table.insert(lines, "")

  for _, cat in ipairs(sections) do
    table.insert(lines, "  " .. cat.category)
    local cat_line_idx = #lines - 1
    table.insert(highlights, { line = cat_line_idx, start_col = 2, end_col = #lines[#lines], hl = "KbdHeader" })

    for _, item in ipairs(cat.items) do
      local pad = string.rep(" ", math.max(2, col_desc_width - #item.desc))
      local row_str = "    " .. item.desc .. pad .. item.keys
      table.insert(lines, row_str)
      local row_line_idx = #lines - 1

      -- Highlight description
      table.insert(highlights, {
        line = row_line_idx,
        start_col = 4,
        end_col = 4 + #item.desc,
        hl = "KbdDesc",
      })

      -- Highlight keycaps [ ... ]
      local keys_start_col = 4 + #item.desc + #pad
      for b_start, b_content, b_end in item.keys:gmatch("()(%b[])()") do
        local abs_start = keys_start_col + b_start - 1
        local abs_end = keys_start_col + b_end - 1
        local is_modifier = b_content:find("Ctrl") or b_content:find("Shift") or b_content:find("Space") or b_content:find("Alt") or b_content:find("Tab") or b_content:find("Drag") or b_content:find("Click")
        local hl_grp = is_modifier and "KbdMod" or "KbdKey"
        table.insert(highlights, {
          line = row_line_idx,
          start_col = abs_start,
          end_col = abs_end,
          hl = hl_grp,
        })
      end

      -- Highlight plus separators
      for p_start in item.keys:gmatch("()%+") do
        local abs_col = keys_start_col + p_start - 1
        table.insert(highlights, {
          line = row_line_idx,
          start_col = abs_col,
          end_col = abs_col + 1,
          hl = "KbdPlus",
        })
      end
    end
    table.insert(lines, "")
  end

  local buf = vim.api.nvim_create_buf(false, true)
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
  vim.bo[buf].modifiable = false
  vim.bo[buf].buftype = "nofile"
  vim.bo[buf].filetype = "gnome_shortcuts"

  -- Apply syntax highlights
  local ns = vim.api.nvim_create_namespace("gnome_cheatsheet")
  for _, h in ipairs(highlights) do
    vim.api.nvim_buf_set_extmark(buf, ns, h.line, h.start_col, { end_col = h.end_col, hl_group = h.hl })
  end

  -- Calculate geometry
  local win_width = 0
  for _, l in ipairs(lines) do
    win_width = math.max(win_width, vim.fn.strdisplaywidth(l) + 2)
  end
  win_width = math.min(win_width, vim.o.columns - 4)
  local win_height = math.min(#lines + 2, math.floor(vim.o.lines * 0.85))
  local row = math.floor((vim.o.lines - win_height) / 2)
  local col = math.floor((vim.o.columns - win_width) / 2)

  local win = vim.api.nvim_open_win(buf, true, {
    relative = "editor",
    width = win_width,
    height = win_height,
    row = row,
    col = col,
    style = "minimal",
    border = "rounded",
    title = "    Keyboard Shortcuts ",
    title_pos = "center",
    footer = " 󰍽 Drag to Move • Drag Edge/+ - to Resize • [=] Center • [q/Esc] Close ",
    footer_pos = "center",
  })

  -- Window settings
  vim.wo[win].cursorline = true
  vim.wo[win].number = false
  vim.wo[win].relativenumber = false
  vim.wo[win].signcolumn = "no"

  -- Attach dragging and resizing engine (Mouse + Keyboard)
  M.attach_draggable(win, buf)

  -- Close bindings
  local close_cmd = "<cmd>close<cr>"
  vim.keymap.set("n", "q", close_cmd, { buffer = buf, silent = true, nowait = true })
  vim.keymap.set("n", "<Esc>", close_cmd, { buffer = buf, silent = true, nowait = true })
end

return M
