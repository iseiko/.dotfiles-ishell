
-----------------
---- IMPORTS ----
-----------------


require("./modules/*")


-------------------
---- AUTOSTART ----
-------------------


-- Which shell to run. Set useNextShell to false to go back to the previous one.
-- QS_CONFIG_PATH makes every `qs` and `qs ipc call ...` in the binds reach the chosen shell.
local useNextShell = true
local nextShell = os.getenv("HOME") .. "/.config/quickshell-next"
local probe = io.open(nextShell .. "/shell.qml", "r")
if probe then probe:close() else useNextShell = false end
if useNextShell then hl.env("QS_CONFIG_PATH", nextShell) end

hl.on("hyprland.start", function () 
   hl.exec_cmd("awww-daemon")
   hl.exec_cmd("sh -c 'sleep 1; awww img '$(cat ~/.cache/current_wall)''")
   hl.exec_cmd((useNextShell and ("qs -n -p '" .. nextShell .. "'") or "qs")
      .. [[ --log-rules "qt.qpa.wayland.textinput.warning=false"]])
   hl.exec_cmd(" hyprctl setcursor Bibata-Modern-Ice 24")
   hl.exec_cmd("wl-paste --type text --watch cliphist store")
   hl.exec_cmd("wl-paste --type image --watch cliphist store")
end)


-------------------------------
---- ENVIRONMENT VARIABLES ----
-------------------------------


hl.env("XCURSOR_SIZE", "24")
hl.env("HYPRCURSOR_SIZE", "24")
hl.env("HYPRCURSOR_THEME", "Bibata-Modern-Ice")

hl.env("QT_LOGGING_RULES", "qt.qpa.wayland.textinput.warning=false")


-----------------------
----- PERMISSIONS -----
-----------------------


-- See https://wiki.hypr.land/Configuring/Advanced-and-Cool/Permissions/
-- Please note permission changes here require a Hyprland restart and are not applied on-the-fly
-- for security reasons

-- hl.config({
--   ecosystem = {
--     enforce_permissions = true,
--   },
-- })

-- hl.permission("/usr/(bin|local/bin)/grim", "screencopy", "allow")
-- hl.permission("/usr/(lib|libexec|lib64)/xdg-desktop-portal-hyprland", "screencopy", "allow")
-- hl.permission("/usr/(bin|local/bin)/hyprpm", "plugin", "allow")


----------------
----  MISC  ----
----------------


hl.config({
    misc = {
        force_default_wallpaper = 1,    -- Set to 0 or 1 to disable the anime mascot wallpapers
        disable_hyprland_logo   = true, -- If true disables the random hyprland logo / anime girl background. :(
    },
})

dofile(os.getenv("HOME") .. "/.config/hypr/theme.lua")
