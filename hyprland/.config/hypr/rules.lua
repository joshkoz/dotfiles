-- --- Communication (WS 1) ---
hl.window_rule({
  name = "Slack",
  match = { class = "^(Slack|slack|com\\.slack\\.Slack)$" }, -- native | Flatpak
  workspace = "1",
  tag = "+comm",
})

hl.window_rule({
  name = "Discord",
  match = { class = "^(discord|com\\.discordapp\\.Discord)$" }, -- native | Flatpak
  workspace = "1",
  tag = "+comm",
})

-- --- Development & Tools (WS 3, 5, 8, 9) ---
hl.window_rule({
  name = "Obsidian",
  match = { class = "^(obsidian|md\\.obsidian\\.Obsidian)$" }, -- native | Flatpak
  workspace = "3",
  tag = "+dev",
})

hl.window_rule({
  name = "JetBrains Rider",
  match = { class = "^(jetbrains-rider)$" },
  workspace = "8",
  tag = "+dev",
})

hl.window_rule({
  name = "JetBrains DataGrip",
  match = { class = "^(jetbrains-datagrip)$" },
  workspace = "9",
  tag = "+dev",
})

hl.window_rule({
  name = "JetBrains Focus Behavior",
  match = { class = "^(jetbrains-.*)$" },
  focus_on_activate = false,
})

-- --- Terminal & Browsers (WS 6, 7) ---
hl.window_rule({
  name = "Ghostty Terminal",
  match = { class = "^(.*ghostty)$" },
  workspace = "6",
  tag = "+terminal",
})

hl.window_rule({
  name = "Web Browsers",
  match = { class = "^(firefox|google-chrome)$" },
  workspace = "7",
  tag = "+browser",
})

-- --- Media (WS 10) ---
hl.window_rule({
  name = "Spotify",
  match = { class = "^(Spotify|spotify|com\\.spotify\\.Client)$" }, -- native | Flatpak
  workspace = "10",
  tag = "+media",
})

hl.window_rule({
  name = "RuneLite",
  match = { class = "net-runelite-client-RuneLite" },
  min_size = { 1, 1 },
})

-- --- Floating & Prompts ---
hl.window_rule({
  name = "Gcr Prompter",
  match = { class = "^(Gcr-prompter)$" },
  float = true,
})

-- OpenSnitch (opensnitch-ui.service): connection prompts must float centred on the current
-- workspace so they're seen. No workspace rule, so they open wherever you are.
hl.window_rule({
  name = "OpenSnitch",
  match = { class = "^(opensnitch_ui)$" },
  float = true,
  center = true,
})

hl.window_rule({
  name = "OpenSnitch stats window",
  match = { class = "^(opensnitch_ui)$", title = "^(OpenSnitch Network Statistics.*)$" },
  size = "monitor_w*0.6 monitor_h*0.75",
})

-----------------------
-- SPECIAL FIXES ---
-----------------------

-- --- XWayland Video Bridge (Screensharing fix) ---
hl.window_rule({
  name = "XWayland Video Bridge Fix",
  match = { class = "^(xwaylandvideobridge)$" },
  opacity = "0.0 override",
  no_anim = true,
  no_initial_focus = true,
  max_size = { 1, 1 },
  no_blur = true,
})

-------------------
-- LAYER RULES ---
-------------------


hl.layer_rule({
  name = "wlogout_blur",
  match = { namespace = "^(logout_dialog)$" },
  blur = true,
})

-- Noctalia animates its own surfaces; Hyprland's layer animations on top cause glitches
-- https://docs.noctalia.dev/noctalia/compositor-settings/hyprland/
hl.layer_rule({
  name = "noctalia-no-anim",
  match = { namespace = "^noctalia-(bar-.+|notification|dock|panel|attached-panel|osd|window-switcher)$" },
  no_anim = true,
})

hl.layer_rule({
  name = "noctalia-blur",
  match = { namespace = "^noctalia-(bar-.+|notification|dock|panel|attached-panel|osd|window-switcher)$" },
  ignore_alpha = 0.5,
  blur = true,
  blur_popups = true,
})

hl.window_rule({
  name = "Noctalia settings",
  match = { class = "dev.noctalia.Noctalia" },
  float = true,
  size = "monitor_w*0.5625 monitor_h*0.85",
})

-- --- Smart Gaps (No gaps when only one window is open) ---
hl.workspace_rule({ workspace = "w[tv1]", gaps_out = 0, gaps_in = 0 })
hl.workspace_rule({ workspace = "f[1]", gaps_out = 0, gaps_in = 0 })

hl.window_rule({
  name = "Single Window Borders (Tiled)",
  match = {
    workspace = "w[tv1]",
    float = false,
  },
  border_size = 1,
  rounding = 0,
})

hl.window_rule({
  name = "Single Window Borders (Fullscreen)",
  match = {
    workspace = "f[1]",
    float = false,
  },
  border_size = 0,
  rounding = 0,
})
-- --- End Smart Gaps (No gaps when only one window is open) ---
