-- ~/.config/hypr/hyprland.lua
-- Dell 16 Plus 2-in-1 (Lunar Lake). Gentoo musl, OpenRC, seatd (no logind).
-- Catppuccin Mocha. Hyprland 0.55+ Lua config.
--
-- Verify on first run:
--   hyprctl monitors      -> output name (assumed eDP-1)
--   hyprctl devices       -> device names for hl.device blocks
--   hyprctl clients       -> class strings for window rules

------------------
---- PROGRAMS ----
------------------

local mod     = "SUPER"
local term    = "footclient"
local menu    = "fuzzel"
local browser = "flatpak run io.github.ungoogled_software.ungoogled_chromium"
local lock    = "swaylock -f -c 1e1e2e"
local panel   = "eDP-1"

------------------
---- MONITORS ----
------------------

hl.monitor({
    output   = panel,
    mode     = "preferred",
    position = "0x0",
    scale    = 1,              -- try 1.5 if the panel is too small
})

-- any external display
hl.monitor({
    output   = "",
    mode     = "preferred",
    position = "auto",
    scale    = "auto",
})

-------------------------------
---- ENVIRONMENT VARIABLES ----
-------------------------------
hl.env("QTWEBENGINE_CHROMIUM_FLAGS", "--no-sandbox")
hl.env("XCURSOR_THEME", "Adwaita")
hl.env("XCURSOR_SIZE", "24")
hl.env("HYPRCURSOR_SIZE", "24")
hl.env("GTK_THEME", "Arc-Dark")
hl.env("MOZ_ENABLE_WAYLAND", "1")
hl.env("QT_QPA_PLATFORM", "wayland")
hl.env("_JAVA_AWT_WM_NONREPARENTING", "1")
hl.env("LC_TIME", "C")
hl.exec_cmd("dbus-update-activation-environment WAYLAND_DISPLAY XDG_CURRENT_DESKTOP")
-- Intel Arc 140V
hl.env("LIBVA_DRIVER_NAME", "iHD")
hl.env("MESA_SHADER_CACHE_MAX_SIZE", "12G")

-------------------
---- AUTOSTART ----
-------------------

hl.on("hyprland.start", function()
    hl.exec_cmd("foot --server")
    hl.exec_cmd("mako")
    hl.exec_cmd("gentoo-pipewire-launcher restart")
    hl.exec_cmd("syncthing serve --no-browser")
    hl.exec_cmd("hypridle")
    hl.exec_cmd("wl-paste -t text --watch clipman store")
    -- no logind: make sure the portal and dbus see the session
    hl.exec_cmd("dbus-update-activation-environment WAYLAND_DISPLAY XDG_CURRENT_DESKTOP")
    hl.exec_cmd("waybar")
    hl.exec_cmd("swaybg -i /home/wyatt/Pictures/background.png -m fill")
    hl.exec_cmd("wvkbd-mobintl --hidden -L 400 -H 500")
    hl.exec_cmd("start-lisgd")
end)

-----------------------
---- LOOK AND FEEL ----
-----------------------

hl.config({
    general = {
        gaps_in = 3,
        gaps_out = 6,
        border_size = 2,
        col = {
            active_border   = "rgba(89b4faff)",
            inactive_border = "rgba(313244ff)",
        },
        resize_on_border = true,
        allow_tearing = true,      -- needed for `immediate` in games
        layout = "dwindle",
    },

    decoration = {
        rounding = 8,
        rounding_power = 2,
        active_opacity = 1.0,
        inactive_opacity = 0.94,
        -- NOTE: blur is the single most expensive thing on a 17W iGPU at
        -- 2560x1600. If the desktop or games feel sluggish, or battery life
        -- drops, turn blur off first.
        blur = {
            enabled = false,
            size = 4,
            passes = 2,
            new_optimizations = true,
            ignore_opacity = true,
            xray = true,          -- don't blur behind opaque windows: cheaper
        },
        shadow = {
            enabled = true,
            range = 12,
            render_power = 3,
            color = "rgba(1a1a1aee)",
        },
    },

    animations = { enabled = true },

    dwindle = {
        preserve_split = true,
    },

    misc = {
        disable_hyprland_logo = true,
        disable_splash_rendering = true,
        force_default_wallpaper = 0,
        focus_on_activate = true,
        mouse_move_enables_dpms = true,
        key_press_enables_dpms = true,
    },
})

-- Subtle: eased motion, no overshoot or bounce. Fast enough to feel
-- instant, slow enough to read as motion rather than a jump cut.
hl.curve("easeOut",     { type = "bezier", points = { {0.16, 1}, {0.3, 1} } })
hl.curve("easeInOut",   { type = "bezier", points = { {0.45, 0}, {0.55, 1} } })
hl.curve("soft",        { type = "spring", mass = 1, stiffness = 250, dampening = 26 })

hl.animation({ leaf = "windows",          enabled = true, speed = 7, spring = "soft" })
hl.animation({ leaf = "windowsIn",        enabled = true, speed = 7, bezier = "easeOut", style = "popin 95%" })
hl.animation({ leaf = "windowsOut",       enabled = true, speed = 7, bezier = "easeOut", style = "popin 95%" })
hl.animation({ leaf = "windowsMove",      enabled = true, speed = 7, spring = "soft" })
hl.animation({ leaf = "border",           enabled = true, speed = 9, bezier = "easeOut" })
hl.animation({ leaf = "fade",             enabled = true, speed = 8, bezier = "easeOut" })
hl.animation({ leaf = "fadeIn",           enabled = true, speed = 8, bezier = "easeOut" })
hl.animation({ leaf = "fadeOut",          enabled = true, speed = 8, bezier = "easeOut" })
hl.animation({ leaf = "layers",           enabled = true, speed = 8, bezier = "easeOut", style = "fade" })
hl.animation({ leaf = "layersIn",         enabled = true, speed = 8, bezier = "easeOut", style = "fade" })
hl.animation({ leaf = "layersOut",        enabled = true, speed = 8, bezier = "easeOut", style = "fade" })

---------------
---- INPUT ----
---------------

hl.config({
    input = {
        kb_layout = "us",
        repeat_rate = 40,
        repeat_delay = 300,

        follow_mouse = 2,      -- focus on click, not hover (sway: focus_follows_mouse no)
        mouse_refocus = false,

        -- THE REASON FOR THE MIGRATION: raw pointer input, no accel curve.
        accel_profile = "flat",
        sensitivity = 0,
        force_no_accel = true,

        touchpad = {
            natural_scroll = true,
            tap_to_click = true,
            disable_while_typing = true,
            middle_button_emulation = true,
            clickfinger_behavior = true,
        },
    },

    cursor = {
        hide_on_key_press = true,
    },
})

-- Pen + touchscreen locked to the laptop panel.
-- Names come from `hyprctl devices` — fix these if they don't match.
hl.device({ name = "elan3233:00-04f3:4394-stylus", output = panel })
hl.device({ name = "elan3233:00-04f3:4394",        output = panel })

-- 3-finger horizontal swipe = change workspace (new gesture system)
hl.gesture({ fingers = 3, direction = "horizontal", action = "workspace" })
hl.bind(mod .. " + SHIFT + K", hl.dsp.exec_cmd("kb-toggle"))
---------------------
---- KEYBINDINGS ----
---------------------

hl.bind(mod .. " + Return", hl.dsp.exec_cmd(term))
hl.bind(mod .. " + D",      hl.dsp.exec_cmd(menu))
hl.bind(mod .. " + B",      hl.dsp.exec_cmd(browser))
hl.bind(mod .. " + Y",      hl.dsp.exec_cmd("foot yazi"))
hl.bind(mod .. " + Q",      hl.dsp.window.close())
hl.bind(mod .. " + Escape", hl.dsp.exec_cmd(lock))
hl.bind(mod .. " + SHIFT + E", hl.dsp.exit())
hl.bind(mod .. " + N",         hl.dsp.exec_cmd("makoctl dismiss"))
hl.bind(mod .. " + SHIFT + N", hl.dsp.exec_cmd("makoctl dismiss --all"))
hl.bind(mod .. " + SHIFT + V", hl.dsp.exec_cmd('clipman pick --tool=CUSTOM --tool-args="fuzzel --dmenu"'))
hl.bind(mod .. " + SHIFT + Delete", hl.dsp.exec_cmd("powermenu"))
hl.bind(mod .. " + SHIFT + R", hl.dsp.exec_cmd("rec-toggle"))

-- focus: vim keys + arrows
hl.bind(mod .. " + H",     hl.dsp.focus({ direction = "left"  }))
hl.bind(mod .. " + J",     hl.dsp.focus({ direction = "down"  }))
hl.bind(mod .. " + K",     hl.dsp.focus({ direction = "up"    }))
hl.bind(mod .. " + L",     hl.dsp.focus({ direction = "right" }))
hl.bind(mod .. " + left",  hl.dsp.focus({ direction = "left"  }))
hl.bind(mod .. " + down",  hl.dsp.focus({ direction = "down"  }))
hl.bind(mod .. " + up",    hl.dsp.focus({ direction = "up"    }))
hl.bind(mod .. " + right", hl.dsp.focus({ direction = "right" }))

-- move window
hl.bind(mod .. " + SHIFT + H",     hl.dsp.window.move({ direction = "left"  }))
hl.bind(mod .. " + SHIFT + J",     hl.dsp.window.move({ direction = "down"  }))
hl.bind(mod .. " + SHIFT + K",     hl.dsp.window.move({ direction = "up"    }))
hl.bind(mod .. " + SHIFT + L",     hl.dsp.window.move({ direction = "right" }))
hl.bind(mod .. " + SHIFT + left",  hl.dsp.window.move({ direction = "left"  }))
hl.bind(mod .. " + SHIFT + down",  hl.dsp.window.move({ direction = "down"  }))
hl.bind(mod .. " + SHIFT + up",    hl.dsp.window.move({ direction = "up"    }))
hl.bind(mod .. " + SHIFT + right", hl.dsp.window.move({ direction = "right" }))

-- workspaces 1-10
for i = 1, 10 do
    local key = i % 10        -- 10 maps to key 0
    hl.bind(mod .. " + " .. key,           hl.dsp.focus({ workspace = i }))
    hl.bind(mod .. " + SHIFT + " .. key,   hl.dsp.window.move({ workspace = i }))
end

-- layout
hl.bind(mod .. " + F",           hl.dsp.window.fullscreen())
hl.bind(mod .. " + V",           hl.dsp.layout("togglesplit"))
hl.bind(mod .. " + SHIFT + space", hl.dsp.window.float({ action = "toggle" }))
hl.bind(mod .. " + P",           hl.dsp.window.pseudo())

-- scratchpad (special workspace)
hl.bind(mod .. " + minus",           hl.dsp.workspace.toggle_special("scratch"))
hl.bind(mod .. " + SHIFT + minus",   hl.dsp.window.move({ workspace = "special:scratch" }))

-- mouse drag / resize
hl.bind(mod .. " + mouse:272", hl.dsp.window.drag(),   { mouse = true })
hl.bind(mod .. " + mouse:273", hl.dsp.window.resize(), { mouse = true })

-- screenshots
hl.bind("Print",         hl.dsp.exec_cmd('grim -g "$(slurp)" - | wl-copy'))
hl.bind("SHIFT + Print", hl.dsp.exec_cmd("grim ~/Pictures/$(date +%F_%H%M%S).png"))

--------------------------
---- HARDWARE KEYS -------
--------------------------

hl.bind("XF86AudioRaiseVolume", hl.dsp.exec_cmd("wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+"), { locked = true, repeating = true })
hl.bind("XF86AudioLowerVolume", hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"),      { locked = true, repeating = true })
hl.bind("XF86AudioMute",        hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"),     { locked = true })
hl.bind("XF86AudioMicMute",     hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"),   { locked = true })
hl.bind("XF86MonBrightnessUp",   hl.dsp.exec_cmd("brightnessctl -e4 -n2 set 5%+"), { locked = true, repeating = true })
hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd("brightnessctl -e4 -n2 set 5%-"), { locked = true, repeating = true })

hl.bind("XF86AudioNext",  hl.dsp.exec_cmd("playerctl next"),       { locked = true })
hl.bind("XF86AudioPlay",  hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioPause", hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioPrev",  hl.dsp.exec_cmd("playerctl previous"),   { locked = true })

-- Lid close -> lock, then suspend via the root-owned helper.
-- doas rule: permit nopass :wheel cmd /usr/local/sbin/suspend
-- There is NO switch event in the Lua event list, so this uses a bind.
-- Confirm the switch name with:  hyprctl devices | grep -i -A2 switch
-- If hl.bind rejects the "switch:" prefix, comment this out and handle the
-- lid with an external tool instead (e.g. elogind-free acpid or a swayidle run).
hl.bind("switch:on:Lid Switch",
        hl.dsp.exec_cmd(lock .. " ; doas /usr/local/sbin/suspend"),
        { locked = true })

--------------------------------
---- WINDOWS AND WORKSPACES ----
--------------------------------

-- Ignore maximize requests from all apps
hl.window_rule({
    name = "suppress-maximize",
    match = { class = ".*" },
    suppress_event = "maximize",
})

-- Fix XWayland drag issues (from the upstream example)
hl.window_rule({
    name = "fix-xwayland-drags",
    match = {
        class = "^$",
        title = "^$",
        xwayland = true,
        float = true,
        fullscreen = false,
        pin = false,
    },
    no_focus = true,
})

-- Games: allow tearing, go fullscreen. The latency-critical bit.
hl.window_rule({
    name = "games-immediate",
    match = { class = "^steam_app_.*$" },
    immediate = true,
})

hl.window_rule({
    name = "games-fullscreen",
    match = { class = "^steam_app_.*$" },
    fullscreen = true,
})

-- Games: strip decoration so blur/rounding never costs frames
hl.window_rule({
    name = "games-no-decoration",
    match = { class = "^steam_app_.*$" },
    no_blur = true,
    rounding = 0,
})

hl.window_rule({
    name = "gamescope-immediate",
    match = { class = "^gamescope$" },
    immediate = true,
})

-- Steam helper windows float
hl.window_rule({
    name = "steam-friends-float",
    match = { class = "^steam$", title = "^Friends List$" },
    float = true,
})

hl.window_rule({
    name = "steam-settings-float",
    match = { class = "^steam$", title = "^Steam Settings$" },
    float = true,
})

-- Fixed workspaces
hl.window_rule({
    name = "floorp-ws2",
    match = { class = "^one\\.ablaze\\.floorp$" },
    workspace = "2",
})

hl.window_rule({
    name = "zathura-ws3",
    match = { class = "^org\\.pwmt\\.zathura$" },
    workspace = "3",
})

hl.window_rule({
    name = "xournalpp-ws3",
    match = { class = "^com\\.github\\.xournalpp\\.xournalpp$" },
    workspace = "3",
})

-- Picture-in-picture floats and pins
hl.window_rule({
    name = "pip-float",
    match = { title = "^Picture-in-Picture$" },
    float = true,
    pin = true,
})
