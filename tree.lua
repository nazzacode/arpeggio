-- the starting menu. Copy it to ~/.config/hypr/arpeggio-tree.lua and edit that one: it is used instead when present.
-- Shown alphabetically; order here is free. Save = live (Hyprland reloads its config by itself).
--
-- { key, desc, kids | action, chord = "M-f", alias = "search words", sticky = true }
--   key     as typed: "w", "W", "/", "Tab", "space", "Return"
--   action  "shell command" (failures show in the popup) · Lua function · hl.dsp.* dispatcher
--   chord   the direct bind for the same action, Emacs notation (M = Super). Shown as a hint; bind it yourself
--   sticky  on a group: stays open after a key, so you can press it again (Esc, Return or any other key leaves)
-- ctx = what you passed to setup() · h = helpers: again (repeat last), autokey (keys by rule), app (quit | restart | kill)
return function(ctx, h)
  local dsp = hl.dsp
  local term = ctx.terminal or "foot"
  local go = function(d) return dsp.focus({ direction = d }) end

  return {
    { "Return", "terminal", term },
    { ".", "repeat last", h.again },

    -- keys picked by rule: first letter, else its capital, else the next letter. Add new ones at the end → nothing moves
    { "o", "open", h.autokey({
      { "browser", "xdg-open https://duckduckgo.com", alias = "web" },
      { "files", "xdg-open ~", alias = "file manager" },
      { "terminal", term, alias = "shell" },
    }) },

    { "w", "window", {
      { "h", "focus left", go("left") }, { "j", "focus down", go("down") },
      { "k", "focus up", go("up") }, { "l", "focus right", go("right") },
      { "f", "fullscreen", dsp.window.fullscreen({ mode = "fullscreen", action = "toggle" }) },
      { "v", "float", dsp.window.float({ action = "toggle" }) },
      { "t", "tabs on / off", dsp.group.toggle(), alias = "group" },
      { "q", "close", dsp.window.close() },
      { "R", "restart app", h.app("restart"), alias = "relaunch" }, -- the whole app, not one window
      { "Q", "quit app", h.app("quit") },
      { "X", "kill app (force)", h.app("kill"), alias = "frozen" },
      { "s", "size", {
        { "h", "narrower", dsp.window.resize({ x = -40, y = 0, relative = true }) },
        { "l", "wider", dsp.window.resize({ x = 40, y = 0, relative = true }) },
        { "k", "shorter", dsp.window.resize({ x = 0, y = -40, relative = true }) },
        { "j", "taller", dsp.window.resize({ x = 0, y = 40, relative = true }) },
      }, sticky = true, alias = "resize" },
    } },

    { "Tab", "workspace", {
      { "Tab", "last workspace", dsp.focus({ workspace = "previous" }) },
      { "n", "next", dsp.focus({ workspace = "r+1" }) },
      { "p", "previous", dsp.focus({ workspace = "r-1" }) },
    } },

    { "m", "media", {
      { "space", "play / pause", "playerctl play-pause" },
      { "n", "next", "playerctl next" },
      { "p", "previous", "playerctl previous" },
      { "m", "mute", "wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle" },
      { "v", "volume", {
        { "k", "louder", "wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+" },
        { "j", "quieter", "wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-" },
      }, sticky = true },
    } },

    { "q", "session", { -- capitals for what you can't undo
      { "l", "lock", "loginctl lock-session" },
      { "s", "suspend", "systemctl suspend", alias = "sleep" },
      { "R", "reboot", "systemctl reboot", alias = "restart" },
      { "P", "power off", "systemctl poweroff", alias = "shutdown" },
      { "E", "log out", dsp.exit(), alias = "exit hyprland" },
    } },
  }
end
