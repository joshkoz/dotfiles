-- Hyprland Lua config
-- https://wiki.hypr.land/Configuring/Start/

local terminal = "ghostty"
local menu = "noctalia msg panel-toggle launcher"
local mainMod = "SUPER"

----------------
-- MONITORS ---
----------------

hl.monitor({ output = "DP-1", mode = "highres", position = "auto-left", scale = 1.67 })
hl.monitor({ output = "DP-2", mode = "highres", position = "auto-right", scale = 1.67 })

-----------------
-- AUTOSTART ---
-----------------

hl.on("hyprland.start", function()
  -- explicit list rather than --all, so nothing else in the login env leaks into D-Bus/systemd-activated services
  hl.exec_cmd(
    "dbus-update-activation-environment --systemd"
      .. " WAYLAND_DISPLAY DISPLAY XDG_CURRENT_DESKTOP XDG_SESSION_TYPE XDG_BACKEND HYPRLAND_INSTANCE_SIGNATURE"
      .. " XCURSOR_SIZE XCURSOR_THEME HYPRCURSOR_SIZE HYPRCURSOR_THEME"
      .. " LIBVA_DRIVER_NAME GBM_BACKEND __GLX_VENDOR_LIBRARY_NAME"
      .. " TERMINAL MOZ_ENABLE_WAYLAND GDK_SCALE ELECTRON_OZONE_PLATFORM_HINT _JAVA_AWT_WM_NONREPARENTING"
      .. " QT_AUTO_SCREEN_SCALE_FACTOR QT_ENABLE_HIGHDPI_SCALING QT_QPA_PLATFORM QT_QPA_PLATFORMTHEME"
  )
  hl.exec_cmd("hyprctl setcursor Adwaita 18")
  hl.exec_cmd('tmux setenv -g HYPRLAND_INSTANCE_SIGNATURE "$HYPRLAND_INSTANCE_SIGNATURE"')
  hl.exec_cmd("gsettings set org.gnome.desktop.interface cursor-theme 'Adwaita'")
  hl.exec_cmd("gsettings set org.gnome.desktop.interface cursor-size 18")
  hl.dispatch(hl.dsp.focus({ monitor = "DP-2" }))
end)

-------------------------------
-- ENVIRONMENT VARIABLES ---
-------------------------------

hl.env("XCURSOR_SIZE", "18")
hl.env("XCURSOR_THEME", "Adwaita")
hl.env("HYPRCURSOR_SIZE", "18")
hl.env("HYPRCURSOR_THEME", "Adwaita")

-- Nvidia specific
hl.env("LIBVA_DRIVER_NAME", "nvidia")
hl.env("XDG_SESSION_TYPE", "wayland")
hl.env("GBM_BACKEND", "nvidia-drm")
hl.env("__GLX_VENDOR_LIBRARY_NAME", "nvidia")

-- Toolkit-specific scale
hl.env("TERMINAL", "ghostty")
hl.env("MOZ_ENABLE_WAYLAND", "1")
hl.env("GDK_SCALE", "1.5")
-- No GTK_THEME here: it would force one theme over Noctalia's GTK template (adw-gtk3 + noctalia.css)

hl.env("ELECTRON_OZONE_PLATFORM_HINT", "auto")

-- Prevent double scaling of Qt apps
hl.env("QT_AUTO_SCREEN_SCALE_FACTOR", "0")
hl.env("QT_ENABLE_HIGHDPI_SCALING", "0")
hl.env("QT_QPA_PLATFORM", "wayland;xcb")
hl.env("QT_QPA_PLATFORMTHEME", "qt6ct")

-------------------
-- PERMISSIONS ---
-------------------
-- https://wiki.hypr.land/configuring/core/advanced-configuration/permissions/
-- Not reloaded on-the-fly: changes here need a Hyprland restart.
-- Anything not listed falls back to the default: screencopy/cursorpos/input-capture/plugin = ask,
-- keyboard = allow.

hl.config({
  ecosystem = {
    enforce_permissions = true,
    no_update_news = true,
    no_donation_nag = true,
  },
})

-- Screen capture: portal (screen sharing, still prompts per-share), Noctalia (screenshot-region), colour picker.
-- On NixOS the binaries live under /nix/store/<hash>-…, so the system config generates exact-path rules in
-- /etc/hypr/permissions.lua; elsewhere use the /usr paths.
if not pcall(dofile, "/etc/hypr/permissions.lua") then
  hl.permission({ binary = "/usr/(lib|libexec|lib64)/xdg-desktop-portal-hyprland", type = "screencopy", mode = "allow" })
  hl.permission({ binary = "/usr/bin/noctalia", type = "screencopy", mode = "allow" })
  hl.permission({ binary = "/usr/bin/hyprpicker", type = "screencopy", mode = "allow" })
end

-- No plugins in use: block `hyprctl plugin load /tmp/evil.so` outright
hl.permission({ binary = ".*", type = "plugin", mode = "deny" })

-- Keyboards: "binary" is a regex on the device name (`hyprctl devices`). Known devices are allowed;
-- anything else (rubber ducky, rogue virtual keyboard e.g. wtype) can't type until approved via popup.
-- Catch-all is "ask" not "deny" so a renamed device (e.g. after a firmware update) can't lock you out.
-- YubiKey is in U2F+CCID mode (no OTP), so it never registers as a keyboard.
hl.permission({ binary = "^dpb-ferris-sweep.*$", type = "keyboard", mode = "allow" })
hl.permission({ binary = "^logitech-mx-vertical$", type = "keyboard", mode = "allow" })
hl.permission({ binary = "^cooler-master-technology-inc\\.-mh752.*$", type = "keyboard", mode = "allow" }) -- headset media keys
hl.permission({ binary = "^(video-bus|power-button(-1)?)$", type = "keyboard", mode = "allow" })
hl.permission({ binary = "^hl-virtual-keyboard-\\.?noctalia(-wrapped)?$", type = "keyboard", mode = "allow" })
hl.permission({ binary = ".*", type = "keyboard", mode = "ask" }) -- must stay last

-----------------------
-- LOOK AND FEEL ---
-----------------------

hl.config({
  general = {
    gaps_in = 5,
    gaps_out = 10,
    border_size = 2,
    -- neutral fallback; Noctalia's hyprland template (noctalia.apply_theme below) sets the real colours
    col = {
      active_border = "rgb(d4d4d4)",
      inactive_border = "rgb(121212)",
    },
    resize_on_border = true,
    allow_tearing = false,
    layout = "dwindle",
  },

  decoration = {
    -- follows Noctalia's Corner roundness slider (noctalia_rounding.lua is generated by
    -- noctalia/hooks/hypr-rounding.sh); 12 matches Noctalia's default if it's missing
    rounding = (function()
      local ok, radius = pcall(dofile, os.getenv("HOME") .. "/.config/hypr/noctalia_rounding.lua")
      return (ok and type(radius) == "number") and radius or 12
    end)(),
    active_opacity = 1.0,
    inactive_opacity = 1.0,

    shadow = {
      color = "rgba(1a1a1aee)",
      range = 4,
      enabled = true,
      render_power = 3,
    },

    blur = {
      enabled = true,
      size = 3,
      passes = 1,
      popups = true,
      vibrancy = 0.1696,
    },
  },

  animations = {
    enabled = true,
  },

  dwindle = {
    preserve_split = true,
  },

  master = {
    new_status = "master",
  },

  input = {
    kb_layout = "us",
    kb_variant = "",
    kb_model = "",
    kb_options = "",
    kb_rules = "",

    follow_mouse = 1,
    float_switch_override_focus = 0,
    mouse_refocus = false,
    sensitivity = -0.5,

    touchpad = {
      natural_scroll = false,
    },
  },

  misc = {
    force_default_wallpaper = 0,
    disable_hyprland_logo = true,
    disable_splash_rendering = true, -- no random quote on the bare background while Noctalia's wallpaper loads
    on_focus_under_fullscreen = 2,
    focus_on_activate = true,
    mouse_move_enables_dpms = true,
    key_press_enables_dpms = true,
  },

  xwayland = {
    force_zero_scaling = true,
  },

  -- send logs to the journal so they survive a crash/reboot (default is a tmpfs file in /run/user)
  debug = {
    enable_stdout_logs = true,
  },

  cursor = {
    default_monitor = "DP-2",
    no_warps = false,
    sync_gsettings_theme = false,
  },
})

-- Window border colours follow Noctalia's theme. noctalia.lua is generated by Noctalia's
-- "hyprland" template (and gitignored); pcall keeps Hyprland starting if it doesn't exist yet.
-- Noctalia's template only adds its own include if it can't find require("noctalia") in this file.
local has_noctalia, noctalia = pcall(require, "noctalia")
if has_noctalia then
  noctalia.apply_theme()
end

hl.curve("myBezier", { type = "bezier", points = { { 0.05, 0.9 }, { 0.1, 1.05 } } })

hl.animation({ leaf = "windows", enabled = true, speed = 2, bezier = "myBezier" })
hl.animation({ leaf = "windowsOut", enabled = true, speed = 2, bezier = "default", style = "popin 80%" })
hl.animation({ leaf = "border", enabled = true, speed = 10, bezier = "default" })
hl.animation({ leaf = "borderangle", enabled = true, speed = 8, bezier = "default" })
hl.animation({ leaf = "fade", enabled = false, speed = 7, bezier = "default" })
hl.animation({ leaf = "workspaces", enabled = false, speed = 1, bezier = "default", style = "fade" })

---------------------
-- KEYBINDINGS ---
---------------------

hl.bind(mainMod .. " + RETURN", hl.dsp.exec_cmd(terminal))
hl.bind(mainMod .. " + SHIFT + Q", hl.dsp.window.close())
hl.bind(mainMod .. " + SHIFT + SPACE", hl.dsp.window.float({ action = "toggle" }))
hl.bind(mainMod .. " + SPACE", hl.dsp.exec_cmd(menu))
hl.bind(mainMod .. " + F", hl.dsp.window.fullscreen({ mode = "fullscreen" }))
hl.bind(mainMod .. " + SHIFT + F", hl.dsp.window.fullscreen({ mode = "maximized" }))

-- Move focus with mainMod + h/j/k/l
hl.bind(mainMod .. " + H", hl.dsp.focus({ direction = "left" }))
hl.bind(mainMod .. " + J", hl.dsp.focus({ direction = "down" }))
hl.bind(mainMod .. " + K", hl.dsp.focus({ direction = "up" }))
hl.bind(mainMod .. " + L", hl.dsp.focus({ direction = "right" }))

-- Switch workspaces with mainMod + QWERTYUIOP
hl.bind(mainMod .. " + Q", hl.dsp.focus({ workspace = 1 }))
hl.bind(mainMod .. " + W", hl.dsp.focus({ workspace = 2 }))
hl.bind(mainMod .. " + E", function()
  hl.dispatch(hl.dsp.focus({ workspace = 3 }))
  hl.dispatch(hl.dsp.focus({ monitor = "DP-1" }))
end)
hl.bind(mainMod .. " + R", hl.dsp.focus({ workspace = 4 }))
hl.bind(mainMod .. " + T", hl.dsp.focus({ workspace = 5 }))
hl.bind(mainMod .. " + Y", hl.dsp.focus({ workspace = 6 }))
hl.bind(mainMod .. " + U", hl.dsp.focus({ workspace = 7 }))
hl.bind(mainMod .. " + I", hl.dsp.focus({ workspace = 8 }))
hl.bind(mainMod .. " + O", hl.dsp.focus({ workspace = 9 }))
hl.bind(mainMod .. " + P", hl.dsp.focus({ workspace = 10 }))

-- Move active window to a workspace with mainMod + [0-9]
hl.bind(mainMod .. " + 1", hl.dsp.window.move({ workspace = 1, follow = false }))
hl.bind(mainMod .. " + 2", hl.dsp.window.move({ workspace = 2, follow = false }))
hl.bind(mainMod .. " + 3", hl.dsp.window.move({ workspace = 3, follow = false }))
hl.bind(mainMod .. " + 4", hl.dsp.window.move({ workspace = 4, follow = false }))
hl.bind(mainMod .. " + 5", hl.dsp.window.move({ workspace = 5, follow = false }))
hl.bind(mainMod .. " + 6", hl.dsp.window.move({ workspace = 6, follow = false }))
hl.bind(mainMod .. " + 7", hl.dsp.window.move({ workspace = 7, follow = false }))
hl.bind(mainMod .. " + 8", hl.dsp.window.move({ workspace = 8, follow = false }))
hl.bind(mainMod .. " + 9", hl.dsp.window.move({ workspace = 9, follow = false }))
hl.bind(mainMod .. " + 0", hl.dsp.window.move({ workspace = 10, follow = false }))

hl.bind(mainMod .. " + SHIFT + H", hl.dsp.window.move({ direction = "left" }))
hl.bind(mainMod .. " + SHIFT + L", hl.dsp.window.move({ direction = "right" }))
hl.bind(mainMod .. " + SHIFT + K", hl.dsp.window.move({ direction = "up" }))
hl.bind(mainMod .. " + SHIFT + J", hl.dsp.window.move({ direction = "down" }))

-- Scroll through existing workspaces with mainMod + scroll
hl.bind(mainMod .. " + mouse_down", hl.dsp.focus({ workspace = "e+1" }))
hl.bind(mainMod .. " + mouse_up", hl.dsp.focus({ workspace = "e-1" }))

-- Move/resize windows with mainMod + LMB/RMB and dragging
hl.bind(mainMod .. " + mouse:272", hl.dsp.window.drag(), { mouse = true })
hl.bind(mainMod .. " + mouse:273", hl.dsp.window.resize(), { mouse = true })

hl.bind(mainMod .. " + CTRL + L", hl.dsp.workspace.move({ monitor = "+1" }))
hl.bind(mainMod .. " + CTRL + H", hl.dsp.workspace.move({ monitor = "-1" }))
hl.bind("CTRL + SHIFT + S", hl.dsp.exec_cmd("noctalia msg screenshot-region"))
hl.bind("CTRL + SHIFT + A", hl.dsp.exec_cmd("/home/joshua/.bin/pick-output-audio.sh"))
hl.bind("CTRL + SHIFT + M", hl.dsp.exec_cmd("/home/joshua/.bin/pick-input-audio.sh"))
hl.bind("CTRL + SHIFT + D", hl.dsp.exec_cmd("hyprpicker --autocopy"))
hl.bind(mainMod .. " + V", hl.dsp.exec_cmd("noctalia msg panel-toggle clipboard"))

hl.bind(mainMod .. " + SHIFT + W", hl.dsp.exec_cmd("noctalia msg panel-toggle wallpaper"))
hl.bind(mainMod .. " + SHIFT + T", hl.dsp.exec_cmd("noctalia msg settings-toggle theme"))
hl.bind(mainMod .. " + SHIFT + X", hl.dsp.exec_cmd("noctalia msg session lock"))

-- Multimedia controls
-- Noctalia steps 5%, caps at 100% and shows its OSD (volume-change.sh is kept but unused)
hl.bind("XF86AudioRaiseVolume", hl.dsp.exec_cmd("noctalia msg volume-up"))
hl.bind("XF86AudioLowerVolume", hl.dsp.exec_cmd("noctalia msg volume-down"))
hl.bind("XF86AudioMute", hl.dsp.exec_cmd("noctalia msg volume-mute"))
hl.bind("XF86AudioMicMute", hl.dsp.exec_cmd("noctalia msg mic-mute"))

-- Media player controls
hl.bind("XF86AudioPlay", hl.dsp.exec_cmd("playerctl play-pause"))
hl.bind("XF86AudioPause", hl.dsp.exec_cmd("playerctl pause"))
hl.bind("XF86AudioNext", hl.dsp.exec_cmd("playerctl next"))
hl.bind("XF86AudioPrev", hl.dsp.exec_cmd("playerctl previous"))

-------------------
-- WORKSPACES ---
-------------------

-- Monitor DP-1 (Secondary/Side)
hl.workspace_rule({ workspace = "3", monitor = "DP-1" })
hl.workspace_rule({ workspace = "10", monitor = "DP-1" })

-- Monitor DP-2 (Primary)
hl.workspace_rule({ workspace = "1", monitor = "DP-2" })
hl.workspace_rule({ workspace = "2", monitor = "DP-2" })
hl.workspace_rule({ workspace = "4", monitor = "DP-2" })
hl.workspace_rule({ workspace = "5", monitor = "DP-2" })
hl.workspace_rule({ workspace = "6", monitor = "DP-2", default = true })
hl.workspace_rule({ workspace = "7", monitor = "DP-2" })
hl.workspace_rule({ workspace = "8", monitor = "DP-2" })
hl.workspace_rule({ workspace = "9", monitor = "DP-2" })

---------------------
-- WINDOW RULES ---
---------------------

require("rules")

--------------
-- DEVICES ---
--------------

hl.device({
  name = "wacom-one-by-wacom-s-pen",
  output = "DP-2",
})
