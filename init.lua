-- arpeggio · leader-key menus for Hyprland (Lua config). https://github.com/nazzacode/arpeggio
-- Hyprland submaps own the keys; the Quickshell popup (shell/) only draws, following `submap>>arp/…` events.
--
--   require("arpeggio").setup({ leader = { "SUPER + space" }, terminal = "foot", delay = 250 })
--
-- Submaps: "arp" = root, "arp/w" = window, "arp/w/x" … Leaves run through A.run(path), so keys, clicks and
-- search share one path: reset submap → action → tell the popup (teach the chord) · failures → popup + notification.
-- opts are passed to your tree as ctx. Ours: leader, delay, tree, keys, theme, glass, state_dir, dir, popup, rules (README).
local HOME = os.getenv("HOME")
local xdg = function(var, default)
  local x = os.getenv(var)
  return (x and x ~= "") and x or (HOME .. default)
end
local q = function(s) return "'" .. tostring(s):gsub("'", "'\\''") .. "'" end
local exists = function(p) local f = io.open(p, "r"); if f then f:close() end; return f ~= nil end
local HERE = (debug.getinfo(1, "S").source or ""):match("^@(.*)/[^/]*$") or "."

---------------- pure helpers (tests/engine_test.lua) ----------------
local M = {}

-- typed char → Hyprland key string ("W" → "SHIFT + w", "/" → "slash", ">" → "SHIFT + period")
local NAME = {
  ["/"] = "slash", [","] = "comma", ["."] = "period", ["["] = "bracketleft", ["]"] = "bracketright",
  ["\\"] = "backslash", ["="] = "equal", ["-"] = "minus", ["`"] = "grave", [";"] = "semicolon", ["'"] = "apostrophe",
}
local SHIFTED = { [">"] = "period", ["<"] = "comma", ["?"] = "slash", ["+"] = "equal", ["_"] = "minus", ["~"] = "grave", [":"] = "semicolon" }
M.hkey = function(k)
  if SHIFTED[k] then return "SHIFT + " .. SHIFTED[k] end
  if NAME[k] then return NAME[k] end
  if #k == 1 and k:match("%u") then return "SHIFT + " .. k:lower() end
  return k -- a, 1, Tab, space, Return, BackSpace …
end

-- every key a menu may use; unused ones close the menu
local PRINTABLE = { "space", "Return", "Tab" }
for c in ("abcdefghijklmnopqrstuvwxyz"):gmatch(".") do PRINTABLE[#PRINTABLE + 1] = c; PRINTABLE[#PRINTABLE + 1] = c:upper() end
for c in ("0123456789/,.[]\\=-`;'><?"):gmatch(".") do PRINTABLE[#PRINTABLE + 1] = c end

-- node = { key, desc, kids | action, chord?, alias?, sticky? } · action: string = shell · function · dispatcher (userdata)
M.isgroup = function(n) return type(n[3]) == "table" and type(n[3][1]) == "table" end
local join = function(prefix, k) return prefix == "" and k or (prefix .. "/" .. k) end

-- Fixed keys by rule, so a menu can grow without moving anything: first free of name[1], NAME[1], name[2], name[3] …
-- Earlier in the list wins. Append new entries at the end. entries = { { "zen", action, alias? }, … } · fixed = ready nodes
M.autokey = function(entries, fixed)
  local used, out = {}, {}
  for _, n in ipairs(fixed or {}) do used[n[1]] = true; out[#out + 1] = n end
  for _, e in ipairs(entries) do
    local ls = (e[1]:lower():gsub("%A", ""))
    local cands = { ls:sub(1, 1), ls:sub(1, 1):upper() }
    for i = 2, #ls do cands[#cands + 1] = ls:sub(i, i) end
    for _, c in ipairs(cands) do
      if c ~= "" and not used[c] then
        used[c] = true
        out[#out + 1] = { c, e[1], e[2], chord = e.chord, alias = e.alias }
        break
      end
    end
  end
  return out
end

-- "w/f" → node, plus the keys used twice in one menu (the second would never run)
M.index = function(tree)
  local index, clashes = {}, {}
  local function walk(nodes, prefix)
    for _, n in ipairs(nodes) do
      local p = join(prefix, n[1])
      if index[p] then clashes[#clashes + 1] = p end
      index[p] = n
      if M.isgroup(n) then walk(n[3], p) end
    end
  end
  walk(tree, "")
  return index, clashes
end

local str = function(s) return '"' .. tostring(s):gsub('[%c"\\]', function(c) return ("\\u%04x"):format(c:byte()) end) .. '"' end
local function enc(v) -- plain data → JSON; {} = []
  if type(v) == "table" then
    local out = {}
    if #v > 0 or next(v) == nil then
      for _, x in ipairs(v) do out[#out + 1] = enc(x) end
      return "[" .. table.concat(out, ",") .. "]"
    end
    for k in pairs(v) do out[#out + 1] = k end
    table.sort(out)
    for i, k in ipairs(out) do out[i] = str(k) .. ":" .. enc(v[k]) end
    return "{" .. table.concat(out, ",") .. "}"
  end
  return type(v) == "string" and str(v) or tostring(v)
end
M.json = enc

-- tree → popup data [{ k, d, p, chord?, alias?, sticky?, kids? }]
M.view = function(nodes, prefix)
  local out = {}
  for i, n in ipairs(nodes) do
    local p = join(prefix or "", n[1])
    out[i] = { k = n[1], d = n[2], p = p, chord = n.chord, alias = n.alias, sticky = n.sticky, kids = M.isgroup(n) and M.view(n[3], p) or nil }
  end
  return out
end

-- chord names → Hyprland key names, which the sheet's keyboard view uses
local XKB = { ["["] = "bracketleft", ["]"] = "bracketright", [","] = "comma", ["."] = "period", ["-"] = "minus", ["="] = "equal", ["/"] = "slash",
  [";"] = "semicolon", ["'"] = "apostrophe", ["\\"] = "backslash", ["`"] = "grave", RET = "Return", ESC = "Escape", TAB = "Tab", SPC = "space", BS = "BackSpace" }

-- M-h "focus left", M-j "focus down" … in one menu → one row "focus" on hjkl: the sheet shows one habit, not four facts
local function fold(rows)
  local at, gone, out = {}, {}, {}
  local id = function(r, k) return r.group .. "|" .. r.binds[1].mods .. "|" .. k end
  for _, r in ipairs(rows) do at[id(r, r.binds[1].key)] = r end
  for _, r in ipairs(rows) do
    local word = r.binds[1].key == "h" and r.label:match("^%S+")
    local fam = { r, at[id(r, "j")], at[id(r, "k")], at[id(r, "l")] }
    for i = 1, 4 do word = word and fam[i] and fam[i].label:match("^%S+") == word and word end
    if word then
      local binds = {}
      for i, m in ipairs(fam) do binds[i] = { mods = m.binds[1].mods, key = m.binds[1].key, label = word }; gone[m] = i > 1 end
      out[#out + 1] = { group = r.group, keys = binds[1].mods .. "-hjkl", label = word, desc = word, tier = 1, cat = "", submap = "", binds = binds }
    elseif not gone[r] then out[#out + 1] = r end
  end
  return out
end

-- "M-S-x" → the key string Hyprland binds, "SUPER + SHIFT + x"; nil if it is not one key ("M-, / ." is two)
local MOD = { M = "SUPER", S = "SHIFT", C = "CTRL", A = "ALT" }
M.chordkey = function(chord)
  local mods, rest = {}, tostring(chord or "")
  while rest:match("^[MSCA]%-.") do mods[#mods + 1] = MOD[rest:sub(1, 1)]; rest = rest:sub(3) end
  local key = XKB[rest] or (#rest == 1 and rest:lower()) or (rest:match("^%u[%w_]+$") and rest)
  if not key or (#mods == 0 and #rest == 1) then return nil end
  mods[#mods + 1] = key
  return table.concat(mods, " + ")
end

-- key sheet rows from the tree's chords: one group per menu. "M-S-f" → { mods = "M-S", key = "f" }
M.chords = function(tree)
  local rows = {}
  local function walk(nodes, group)
    for _, n in ipairs(nodes) do
      if M.isgroup(n) then walk(n[3], n[2])
      elseif n.chord then
        local mods, key = n.chord:match("^(.*)%-(.[^-]*)$") -- "M-A--" → M-A, -
        rows[#rows + 1] = { group = group, keys = n.chord, label = n[2], desc = n[2], tier = 1, cat = "", submap = "",
          binds = { { mods = mods or "", key = XKB[key] or key or n.chord, label = n[2] } } }
      end
    end
  end
  walk(tree, "general")
  return fold(rows)
end

-- write only on change (runs on every reload; the popup watches these files)
local write = function(dir, name, body)
  local path = dir .. "/" .. name
  local f = io.open(path, "r")
  if f then
    local old = f:read("*a"); f:close()
    if old == body then return end
  else
    os.execute("mkdir -p " .. q(dir))
  end
  f = io.open(path .. ".tmp", "w")
  if f then f:write(body); f:close(); os.rename(path .. ".tmp", path) end
end

---------------- engine ----------------
M.new = function(ctx)
  ctx = ctx or {}
  local A = { dir = ctx.dir or HERE, last = nil }
  local SHELL, RUN = A.dir .. "/shell", A.dir .. "/bin/arpeggio-run"
  local STATE = ctx.state_dir or (xdg("XDG_STATE_HOME", "/.local/state") .. "/arpeggio")
  local LOG = STATE .. "/usage.log"
  local ipc = function(fn, ...)
    local args = {}
    for i, a in ipairs({ ... }) do args[i] = q(a) end
    return "qs ipc -p " .. q(SHELL) .. " call arpeggio " .. fn .. " " .. table.concat(args, " ")
  end
  -- [q]: else pgrep matches the sh -c running this very line and the popup never starts
  -- config.reloaded also fires before the display is up: a popup started then dies, and its corpse passes for a running one
  A.ensure = "test -S \"$XDG_RUNTIME_DIR/$WAYLAND_DISPLAY\" || exit 0; pgrep -f " .. q("[q](uickshell|s) -p " .. SHELL) .. " >/dev/null || ARPEGGIO_STATE=" .. q(STATE) .. " qs -p " .. q(SHELL) .. " -n -d"

  -- tree: opts.tree (path, table or function) → ~/.config/hypr/arpeggio-tree.lua → the bundled one
  local helpers = {
    ipc = ipc,
    again = function() if A.last then A.run(A.last) end end,
    autokey = M.autokey,
    app = function(mode) return q(A.dir .. "/bin/arpeggio-app") .. " " .. mode end, -- quit | kill | restart the focused app
  }
  local mine = xdg("XDG_CONFIG_HOME", "/.config") .. "/hypr/arpeggio-tree.lua"
  local src = ctx.tree or (exists(mine) and mine) or (A.dir .. "/tree.lua")
  if type(src) == "string" then src = dofile(src) end
  A.tree = type(src) == "function" and src(ctx, helpers) or src
  local index
  index, A.clashes = M.index(A.tree)

  local act = function(n)
    local a = n[3]
    if type(a) == "string" then hl.exec_cmd(q(RUN) .. " " .. q(n[2]) .. " " .. q(a))
    elseif type(a) == "function" then a()
    else hl.dispatch(a) end
  end

  A.run = function(path, keep)
    local n = index[path]
    if not n or M.isgroup(n) then return end
    if not keep then hl.dispatch(hl.dsp.submap("reset")) end
    local ok, err = pcall(act, n)
    if n[3] ~= helpers.again then A.last = path end
    local log = io.open(LOG, "a") -- what earns a chord, what never gets used: bin/arpeggio-stats
    if log then log:write(os.date("%Y-%m-%dT%H:%M:%S"), "\t", path, "\t", n[2], "\n"); log:close() end
    if ok then hl.exec_cmd(ipc("ran", path))
    else hl.exec_cmd(ipc("fail", n[2], tostring(err))) end
  end

  A.open = function(path)
    hl.exec_cmd(A.ensure)
    hl.dispatch(hl.dsp.submap(path and path ~= "" and ("arp/" .. path) or "arp"))
  end
  A.search = function() hl.exec_cmd(A.ensure); hl.exec_cmd(ipc("search")) end
  A.sheet = function() hl.exec_cmd(A.ensure); hl.exec_cmd(ipc("sheet")) end

  -- a submap hides your normal binds, so the shortcuts the menu prints are bound in every menu: { { key, path }, … }
  local chords = {}
  local function collect(nodes, prefix)
    for _, n in ipairs(nodes) do
      local p = join(prefix, n[1])
      local key = M.chordkey(n.chord)
      if M.isgroup(n) then collect(n[3], p)
      elseif key and index[p] == n then chords[#chords + 1] = { key, p } end
    end
  end
  collect(A.tree, "")

  local function define(prefix, parent, nodes, sticky)
    hl.define_submap(prefix == "" and "arp" or ("arp/" .. prefix), function()
      local used = {}
      for _, n in ipairs(nodes) do
        local p = join(prefix, n[1])
        if used[n[1]] then -- clash: the first one keeps the key
        elseif M.isgroup(n) then hl.bind(M.hkey(n[1]), hl.dsp.submap("arp/" .. p), { description = "+" .. n[2] })
        else hl.bind(M.hkey(n[1]), function() A.run(p, sticky) end, { description = n[2], repeating = sticky or nil }) end
        used[n[1]] = true
      end
      hl.bind("Escape", hl.dsp.submap("reset"))
      hl.bind("BackSpace", hl.dsp.submap(parent or "reset"))
      if not used["/"] then
        used["/"] = true
        hl.bind("slash", function() hl.dispatch(hl.dsp.submap("reset")); hl.exec_cmd(ipc("search")) end)
      end
      -- unknown key closes, so you're never trapped. Not `catchall`: in Hyprland it fires alongside
      -- the specific bind, so every key would also close the menu.
      local bound = { Escape = true, BackSpace = true }
      for k in pairs(used) do bound[M.hkey(k)] = true end
      for _, c in ipairs(chords) do
        local key, p = c[1], c[2]
        if not bound[key] then
          bound[key] = true
          hl.bind(key, function() A.run(p, sticky and p:match("^(.*)/") == prefix) end, { description = index[p][2] })
        end
      end
      for _, k in ipairs(PRINTABLE) do
        if not bound[M.hkey(k)] then hl.bind(M.hkey(k), hl.dsp.submap("reset")) end
      end
    end)
    for _, n in ipairs(nodes) do
      if M.isgroup(n) then define(join(prefix, n[1]), prefix == "" and "arp" or ("arp/" .. prefix), n[3], n.sticky) end
    end
  end

  A.apply = function(opts)
    opts = opts or {}
    define("", nil, A.tree)
    A.glass = function(level) -- also live: the popup watches the file
      write(STATE, "tree.json", enc({ delay = opts.delay or ctx.delay or 500, tree = M.view(A.tree), theme = ctx.theme, glass = level,
        leader = type(ctx.leader) == "table" and ctx.leader[1] or ctx.leader }) .. "\n")
    end
    A.glass(ctx.glass)
    if ctx.keys ~= false then write(STATE, "keys.json", enc({ kb = ctx.kb or "us", rows = ctx.keys or M.chords(A.tree) }) .. "\n") end
    if not exists(LOG) then os.rename(STATE .. "/apgo-usage.log", LOG) end -- history from before the rename
    arpeggio = A -- global: popup clicks and search call arpeggio.run("w/f") through hyprctl dispatch
    apgo = A -- short name
    return A
  end
  return A
end

-- one call: menus, leader binds, popup at login and after a reload, blur behind it
M.setup = function(opts)
  opts = opts or {}
  local A = M.new(opts).apply()
  local leader = opts.leader or { "SUPER + space" }
  for _, k in ipairs(type(leader) == "table" and leader or { leader }) do
    hl.bind(k, function() A.open() end, { description = "leader" })
  end
  if opts.popup ~= false then
    local start = function() hl.exec_cmd(A.ensure) end
    hl.on("hyprland.start", start)
    hl.on("config.reloaded", start)
  end
  if opts.rules ~= false then
    hl.layer_rule({ name = "arpeggio-blur", match = { namespace = "^arpeggio:.*$" }, blur = true, ignore_alpha = 0.05 })
  end
  if #A.clashes > 0 then
    hl.on("config.reloaded", function()
      hl.notification.create({ text = "arpeggio: key used twice: " .. table.concat(A.clashes, ", "), timeout = 6000 })
    end)
  end
  return A
end

-- older form: dofile("apgo.lua")(ctx).apply({ delay = 250 })
return setmetatable(M, { __call = function(_, ctx) return M.new(ctx) end })
