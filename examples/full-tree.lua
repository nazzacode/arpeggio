-- a bigger tree, modelled on the author's desktop: Hyprland + DankMaterialShell (dms). Chords shown are that desktop's
-- binds, not yours: change them to match your config or drop them.
--   setup({ tree = os.getenv("HOME") .. "/.config/hypr/arpeggio/examples/full-tree.lua", terminal = "ghostty" })
return function(ctx, h)
  local dsp = hl.dsp
  local term = ctx.terminal or "foot"
  local conf = (os.getenv("XDG_CONFIG_HOME") or (os.getenv("HOME") .. "/.config")) .. "/hypr"
  local dms = function(t, f) return "dms ipc call " .. t .. " " .. (f or "toggle") end
  local app = function(id) return "gtk-launch " .. id end
  local edit = function(p) return (ctx.editor or "code") .. " " .. p end
  local layout = function(l) return function() hl.config({ general = { layout = l } }) end end
  local go = function(d) return dsp.focus({ direction = d }) end
  local move = function(d) return dsp.window.move({ direction = d, group_aware = true }) end

  return {
    { "space", "launcher", dms("spotlight"), chord = "M-d", alias = "run apps" },
    { "Return", "terminal", term, chord = "M-RET", alias = "shell" },
    { ".", "repeat last", h.again },

    { "Tab", "workspace", {
      { "Tab", "last workspace", dsp.focus({ workspace = "previous" }) },
      { "o", "overview", dms("hypr", "toggleOverview"), chord = "M-o" },
      { "r", "rename", dms("workspace-rename", "open"), chord = "M-S-n", alias = "name" },
      { "m", "move to next monitor", dsp.workspace.move({ monitor = "+1" }) },
    } },

    { "c", "capture", {
      { "r", "region", "dms screenshot region", chord = "M-S-s", alias = "screenshot" },
      { "w", "window", "dms screenshot window", chord = "C-Print", alias = "screenshot" },
      { "s", "screen", "dms screenshot full", chord = "S-Print", alias = "screenshot" },
      { "c", "colour picker", dms("color-picker"), alias = "color" },
    } },

    { "d", "display", {
      { "w", "pick wallpaper", "wallpick", chord = "M-w" },
      { "b", "brightness", {
        { "k", "brighter", dms("brightness", "increment 5 ''") },
        { "j", "dimmer", dms("brightness", "decrement 5 ''") },
      }, sticky = true },
      { "t", "dark / light", dms("theme"), chord = "M-S-t", alias = "mode theme" },
      { "n", "night light", dms("night"), alias = "blue light" },
    } },

    { "l", "layout", {
      { "d", "dwindle", layout("dwindle") },
      { "m", "master", layout("master") },
      { "s", "scrolling", layout("scrolling") },
      { "c", "colonnade", layout("lua:colonnade") },
    } },

    { "m", "media", {
      { "space", "play / pause", "playerctl play-pause" },
      { "n", "next", "playerctl next" },
      { "p", "previous", "playerctl previous" },
      { "m", "mute", "wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle" },
      { "M", "mute mic", "wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle", alias = "microphone" },
      { "o", "next output", dms("audio", "cycleoutput"), alias = "speakers headphones" },
      { "v", "volume", {
        { "k", "louder", "wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+" },
        { "j", "quieter", "wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-" },
      }, sticky = true },
    } },

    { "o", "open", h.autokey({ -- list order = priority: most used first, new ones last
      { "calendar", app("org.gnome.Calendar") },
      { "firefox", app("firefox"), alias = "browser web" },
      { "vscode", app("code"), alias = "editor code" },
      { "mail", app("thunderbird"), alias = "email" },
      { "nautilus", "nautilus --new-window", chord = "M-e", alias = "files" },
      { "spotify", app("spotify"), alias = "music" },
      { "maps", app("org.gnome.Maps") },
      { "emacs", app("emacsclient") },
    }, { { "/", "search all apps", dms("spotlight"), chord = "M-d", alias = "find launcher" } }) },

    { "q", "session", {
      { "l", "lock", dms("lock", "lock"), chord = "M-ESC" },
      { "s", "suspend", "systemctl suspend", alias = "sleep" },
      { "m", "power menu", dms("powermenu") },
      { "R", "reboot", "systemctl reboot", alias = "restart" },
      { "P", "power off", "systemctl poweroff", alias = "shutdown" },
      { "E", "log out", dsp.exit(), alias = "exit hyprland" },
    } },

    { "s", "shell", {
      { "n", "notifications", dms("notifications") },
      { "c", "control centre", dms("control-center"), alias = "quick settings" },
      { "d", "dashboard", dms("dash") },
      { "p", "processes", term .. " -e btop", alias = "btop top" },
      { "v", "clipboard", dms("clipboard"), chord = "M-S-v" },
    } },

    { "t", "toggles", {
      { "b", "bluetooth", "bluetoothctl show | grep -q 'Powered: yes' && bluetoothctl power off || bluetoothctl power on" },
      { "w", "wifi", "nmcli radio wifi | grep -q enabled && nmcli radio wifi off || nmcli radio wifi on" },
      { "d", "do not disturb", dms("notifications", "toggleDoNotDisturb"), alias = "dnd" },
      { "i", "idle inhibit", dms("inhibit"), alias = "caffeine keep awake" },
    } },

    { "w", "window", {
      { "h", "focus left", go("left"), chord = "M-h" }, { "j", "focus down", go("down"), chord = "M-j" },
      { "k", "focus up", go("up"), chord = "M-k" }, { "l", "focus right", go("right"), chord = "M-l" },
      { "H", "move left", move("left"), chord = "M-S-h" }, { "J", "move down", move("down"), chord = "M-S-j" },
      { "K", "move up", move("up"), chord = "M-S-k" }, { "L", "move right", move("right"), chord = "M-S-l" },
      { "f", "fullscreen", dsp.window.fullscreen({ mode = "fullscreen", action = "toggle" }), chord = "M-f" },
      { "m", "maximise", dsp.window.fullscreen({ mode = "maximized", action = "toggle" }), chord = "M-m" },
      { "v", "float", dsp.window.float({ action = "toggle" }), chord = "M-v" },
      { "p", "pin", dsp.window.pin() },
      { "c", "centre", dsp.window.center(), chord = "M-c" },
      { "q", "close", dsp.window.close(), chord = "M-q" },
      { "R", "restart app", h.app("restart"), alias = "relaunch" },
      { "Q", "quit app", h.app("quit") },
      { "X", "kill app (force)", h.app("kill"), alias = "frozen" },
      { ">", "send to next monitor", dsp.window.move({ monitor = "+1", follow = false }) },
      { "u", "urgent / last window", dsp.focus({ urgent_or_last = true }), chord = "M-x" },
      { "t", "tabs on / off", dsp.group.toggle(), chord = "M-t", alias = "group" },
      { "]", "next tab", dsp.group.next(), chord = "M-]" },
      { "[", "previous tab", dsp.group.prev(), chord = "M-[" },
      { "o", "pop out of tabs", dsp.window.move({ out_of_group = true }), chord = "M-S-o" },
    } },

    { ",", "config", {
      { "h", "edit hyprland.lua", edit(conf .. "/hyprland.lua") },
      { "k", "edit this menu", edit(conf .. "/arpeggio-tree.lua") },
      { "r", "reload hyprland", "hyprctl reload" },
    } },
  }
end
