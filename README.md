# Arpeggio

A leader key for Hyprland: tap Super, type a letter or two, and run anything on the desktop. If you forget the letters, wait and the menu shows them.

![Tapping Super opens a menu; o, p opens a painting; w, f maximises it, and the popup teaches Super+F; a sheet lists every key](docs/demo.webp)

## Install

You need Hyprland 0.56 or newer with a Lua config, and [Quickshell](https://quickshell.org) (the `qs` command).

```sh
git clone https://github.com/nazzacode/arpeggio ~/.config/hypr/arpeggio
echo 'require("arpeggio").setup({ terminal = "foot" })' >> ~/.config/hypr/hyprland.lua
```

Hyprland reloads by itself. Press `Super+Space`, then `w`, and wait a moment.

<details><summary>Nix</summary>

```nix
# flake inputs
arpeggio.url = "github:nazzacode/arpeggio";

# Home Manager
imports = [ inputs.arpeggio.homeModules.default ];
programs.arpeggio.enable = true;   # links ~/.config/hypr/arpeggio and installs Quickshell
```

The `require` line still goes in your `hyprland.lua`.
</details>

### Tap Super alone

`Super+Space` works out of the box. To use a lone tap of Super instead, [keyd](https://github.com/rvaiya/keyd) can turn that tap into a spare key. Holding Super stays normal.

1. Copy `extras/keyd.conf` to `/etc/keyd/default.conf` and start keyd. On NixOS, import `arpeggio.nixosModules.tap-super`.
2. Add the spare key as a second leader:

```lua
require("arpeggio").setup({ terminal = "foot", leader = { "SUPER + space", "XF86Tools" } })
```

## Use

- The pill at the bottom shows where you are. The full menu opens after a short wait.
- `Backspace` goes up a level. `Escape`, or any key the menu does not use, closes it.
- `/` searches every entry by name, alias and menu.
- `.` repeats the last action.
- A menu marked `↻` is sticky: it stays open so you can press `k k k` for volume.
- If an entry also has a direct shortcut, the menu shows it, and running the entry reminds you of it. The shortcut works while a menu is open too.
- `arpeggio.sheet()` opens a cheat sheet. Type to filter it. With only a few direct shortcuts it lists the menus; as you add shortcuts it shows those, and `Tab` draws them on a keyboard. Bind it: `hl.bind("SUPER + slash", function() arpeggio.sheet() end)`.
- If a command fails, the pill turns red and shows the first line of the error.

## Your menu

Copy the starting menu and edit the copy. It is used instead of the bundled one, and updates never touch it.

```sh
cp ~/.config/hypr/arpeggio/tree.lua ~/.config/hypr/arpeggio-tree.lua
```

```lua
{ "w", "window", {
  { "f", "fullscreen", hl.dsp.window.fullscreen({ action = "toggle" }), chord = "M-f" },
  { "R", "restart app", h.app("restart"), alias = "relaunch" },
} },
{ "m", "music", { { "k", "louder", "wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%+" } }, sticky = true },
```

An entry is `{ key, name, action }`; a menu has a list where the action would be.

| Field | Meaning |
|---|---|
| key | as typed: `"w"`, `"W"`, `"/"`, `"Tab"`, `"space"`, `"Return"` |
| action | a shell command, a Lua function, or a Hyprland dispatcher (`hl.dsp.*`) |
| `chord` | the direct shortcut for the same thing, shown as a hint. `M` Super, `S` Shift, `C` Ctrl, `A` Alt. While a menu is open it runs the entry; for the rest of the time you still bind it yourself |
| `alias` | extra words for search |
| `sticky` | on a menu: stay open after each key |

The tree is a function of `(ctx, h)`. `ctx` is whatever you passed to `setup`. `h` has three helpers:

- `h.autokey({ { "firefox", "firefox" }, { "files", "nautilus" } })` picks the keys by rule: the first letter, then its capital, then the next letter. Earlier entries win, so adding to the end never moves a key you have learnt.
- `h.app("quit" | "restart" | "kill")` acts on the whole focused app, not one window.
- `h.again` repeats the last action.

`examples/full-tree.lua` is a bigger menu for a desktop running DankMaterialShell.

## Options

All optional, passed to `setup`.

| Option | Default | |
|---|---|---|
| `leader` | `{ "SUPER + space" }` | keys that open the menu |
| `delay` | `500` | ms before the full menu appears; `0` for at once |
| `tree` | see above | path, table or function |
| `theme` | DankMaterialShell colours if present, else dark | `{ accent, base, fg, fg2, dim, bad, mono, ui, size }` |
| `glass` | `0.5` | how solid the menu is: `0` clearest, `1` solid. Text colours adjust so they stay readable |
| `keys` | the tree's chords | rows for the key sheet; `false` to write your own `keys.json` |
| `state_dir` | `~/.local/state/arpeggio` | usage log and the data the popup reads |
| `popup`, `rules` | `true` | `false` to start the popup, or set its blur rule, yourself |

From Lua: `arpeggio.open()`, `arpeggio.open("w")`, `arpeggio.run("w/f")`, `arpeggio.search()`, `arpeggio.sheet()`, `arpeggio.glass(0.8)` (until the next reload). `apgo` is a short name for the same table.

`bin/arpeggio-stats 30` lists what you used most in the last 30 days, which tells you what deserves a direct shortcut.

## Why

Shortcuts are fast but have to be memorised. Menus are easy to find but slow. Emacs' which-key showed that one thing can be both: type the letters if you know them, hesitate if you don't, and the menu slowly makes itself unnecessary.

The name: `Super+Shift+S` is a chord. `Super`, `c`, `r` is the same thing with the notes played one after another, an arpeggio.

## How it works

Every menu is a Hyprland submap, so Hyprland handles the keys and nothing can lag or miss a letter. The popup only listens to Hyprland's submap events and draws. If it is not running, the keys still work.

| Path | |
|---|---|
| `init.lua` | tree → submaps, runs entries, writes the popup's data |
| `tree.lua` | the starting menu |
| `shell/` | the popup and key sheet (Quickshell) |
| `bin/` | `arpeggio-run` (reports failed commands), `arpeggio-app`, `arpeggio-stats` |
| `tests/` | `lua tests/engine_test.lua .`, or `nix flake check` for all of them |

If something is wrong: `journalctl -t arpeggio` has failed commands, and `qs log -p ~/.config/hypr/arpeggio/shell` has the popup's log.

## Credits

[which-key](https://github.com/justbur/emacs-which-key) and Spacemacs' `SPC` leader, [wlr-which-key](https://github.com/MaxVerevkin/wlr-which-key). Part of Yotland, a keyboard-driven desktop.

MIT.
