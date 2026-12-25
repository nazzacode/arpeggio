-- lua tests/engine_test.lua <repo dir> · the engine against a mock hl: no compositor needed
local dir = arg[1] or "."
local tmp = os.tmpname(); os.remove(tmp)
local n = 0
local eq = function(a, b, msg) n = n + 1; assert(a == b, ("%s: %s ~= %s"):format(msg, tostring(a), tostring(b))) end

local subs, cur, ran, submap, binds, hooks, notes = {}, nil, {}, nil, {}, {}, {}
local dsp = setmetatable({}, { __index = function(t, k) -- hl.dsp.a.b(...) → callable description
  local mk; mk = function(name)
    return setmetatable({}, { __index = function(_, k2) return mk(name .. "." .. k2) end, __call = function(_, x) return function() ran[#ran + 1] = name; if name == "submap" then submap = x end end end })
  end
  return mk(k)
end })
hl = {
  dsp = dsp,
  dispatch = function(f) f() end,
  exec_cmd = function(c) ran[#ran + 1] = c end,
  define_submap = function(name, f) subs[name] = {}; cur = subs[name]; f(); cur = nil end,
  bind = function(k, f, o) local t = cur or binds; assert(not t[k], "bound twice: " .. k); t[k] = { f = f, o = o or {} } end,
  on = function(e, f) hooks[e] = hooks[e] or {}; table.insert(hooks[e], f) end,
  layer_rule = function() end, config = function() end,
  notification = { create = function(x) notes[#notes + 1] = x.text end },
}
local M = dofile(dir .. "/init.lua")
local press = function(sub, key) ran = {}; subs[sub][key].f() end

-- keys
eq(M.hkey("W"), "SHIFT + w", "capital"); eq(M.hkey("/"), "slash", "slash"); eq(M.hkey(">"), "SHIFT + period", "shifted")
local ak = M.autokey({ { "zen", 1 }, { "zotero", 2 }, { "zed", 3 }, { "Maps 2", 4 } }, { { "e", "fixed", 0 } })
eq(ak[2][1] .. ak[3][1] .. ak[4][1] .. ak[5][1], "zZdm", "autokey: first letter → capital → next free")
local more = M.autokey({ { "zen", 1 }, { "zotero", 2 }, { "zed", 3 }, { "Maps 2", 4 }, { "zoom", 5 } }, { { "e", "fixed", 0 } })
for i = 1, 5 do eq(more[i][1], ak[i][1], "appending never moves a key") end

-- a small tree
local tree = {
  { "x", "shell", "echo 'hi'", chord = "M-S-x" }, { ".", "again", nil },
  { "g", "group", { { "f", "fun", function() ran[#ran + 1] = "fun" end }, { "e", "error", function() error("boom") end },
    { "v", "vol", { { "k", "up", "vol up", chord = "M-=" } }, sticky = true } } },
}
local A = M.setup({ tree = function(_, h) tree[2][3] = h.again; return tree end, state_dir = tmp, leader = { "SUPER + space", "XF86Tools" }, delay = 200 })
eq(arpeggio, A, "global"); eq(apgo, A, "short global")
assert(binds["SUPER + space"] and binds["XF86Tools"], "leader binds"); n = n + 1
binds["SUPER + space"].f(); eq(submap, "arp", "leader opens the root")
press("arp", "g"); eq(submap, "arp/g", "group key enters its submap")
press("arp/g", "f"); eq(ran[1] == "submap" and submap, "reset", "leaf closes first"); eq(ran[2], "fun", "then runs")
eq(A.last, "g/f", "last")
press("arp", "period"); eq(ran[3], "fun", ". repeats the last"); eq(A.last, "g/f", ". is not remembered")
press("arp/g", "e"); assert(ran[#ran]:find("call arpeggio fail 'error'", 1, true), "a Lua error reaches the popup"); n = n + 1
submap = nil; press("arp/g/v", "k"); eq(submap, nil, "sticky stays open"); eq(subs["arp/g/v"]["k"].o.repeating, true, "sticky repeats while held")
press("arp/g/v", "BackSpace"); eq(submap, "arp/g", "backspace goes up")
-- shortcuts printed in the menu work while any menu is open
eq(M.chordkey("M-d") .. "|" .. M.chordkey("M-S-RET") .. "|" .. M.chordkey("M-A--") .. "|" .. M.chordkey("C-Print") .. "|" .. M.chordkey("M-/"),
  "SUPER + d|SUPER + SHIFT + Return|SUPER + ALT + minus|CTRL + Print|SUPER + slash", "chord → bind")
eq(M.chordkey("M-C-, / ."), nil, "two keys in one chord are not one bind"); eq(M.chordkey("x"), nil, "a bare letter is a menu key"); eq(M.chordkey(nil), nil, "no chord")
for _, s in ipairs({ "arp", "arp/g", "arp/g/v" }) do
  submap = nil; press(s, "SUPER + SHIFT + x"); eq(submap, "reset", s .. ": printed chord closes the menu")
  assert(ran[2]:find("shell", 1, true) and ran[2]:find("echo", 1, true), s .. ": and runs its entry"); n = n + 1
end
submap = nil; press("arp/g/v", "SUPER + equal"); eq(submap, nil, "a sticky menu stays open for its own chord")
press("arp", "SUPER + equal"); eq(submap, "reset", "elsewhere it closes")
press("arp/g", "q"); eq(submap, "reset", "unknown key closes")
press("arp", "slash"); assert(ran[2]:find("call arpeggio search", 1, true), "/ searches"); n = n + 1

local read = function(f) local h = assert(io.open(tmp .. "/" .. f)); local s = h:read("a"); h:close(); return s end
assert(read("tree.json"):find('"delay":200', 1, true) and read("tree.json"):find('"p":"g/v/k"', 1, true), "popup data"); n = n + 1
assert(not read("tree.json"):find("glass", 1, true), "glass: unset stays out"); n = n + 1
M.new({ tree = {}, state_dir = tmp .. "/g", glass = 1 }).apply(); assert(read("g/tree.json"):find('"glass":1', 1, true), "glass reaches the popup"); n = n + 1
arpeggio.glass(0.25); assert(read("g/tree.json"):find('"glass":0.25', 1, true), "and can change live"); n = n + 1
arpeggio, apgo = A, A
assert(read("keys.json"):find('"key":"x","label":"shell","mods":"M-S"', 1, true), "sheet rows from chords"); n = n + 1
eq(select(2, read("usage.log"):gsub("\n", "")), 10, "usage log: one line per run")
eq(M.chords({ { "a", "b", "c", chord = "M-A--" } })[1].binds[1].key, "minus", "chord ending in -")
local hjkl = M.chords({ { "w", "window", { { "h", "focus left", "x", chord = "M-h" }, { "j", "focus down", "x", chord = "M-j" },
  { "k", "focus up", "x", chord = "M-k" }, { "l", "focus right", "x", chord = "M-l" }, { "f", "fullscreen", "x", chord = "M-f" } } } })
eq(#hjkl, 2, "hjkl folds into one row")
eq(hjkl[1].keys .. " " .. hjkl[1].label .. " " .. #hjkl[1].binds, "M-hjkl focus 4", "folded row")
eq(#M.chords({ { "w", "window", { { "h", "focus left", "x", chord = "M-h" }, { "j", "focus down", "x", chord = "M-j" } } } }), 2, "half a family stays apart")
local _, clash = M.index({ { "a", "one", "x" }, { "a", "two", "y" } }); eq(clash[1], "a", "clash found")

-- shipped trees: load, no clashes, every submap opens; the old calling form still works
local count = function(t) local c = 0; for _, x in pairs(M.index(t)) do if not M.isgroup(x) then c = c + 1 end end; return c end
for _, f in ipairs({ "tree.lua", "examples/full-tree.lua" }) do
  local T = dofile(dir .. "/apgo.lua")({ tree = dir .. "/" .. f, state_dir = tmp }).apply({ delay = 250 })
  eq(#T.clashes, 0, f .. " clash " .. table.concat(T.clashes, " "))
  print(("%-24s %d entries"):format(f, count(T.tree)))
end
os.execute("rm -rf '" .. tmp .. "'")
print(n .. " checks ok")
