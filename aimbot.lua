
--[[
    VOID HUB - LINUSWARE GUI
    Native LinusWare UI
    Theme: Black / Purple / Neon Pink

    Save as: scripts/VoidHub.luau
]]

local accent = Color3.fromRGB(190, 70, 255)

-- Main window
local Window = lw.ui.window("VOID HUB", {
    size = Vector2.new(700, 480),
    accent = accent
})

--==================================================
-- COMBAT TAB
--==================================================

local Combat = Window:tab("Combat")

local CombatMain = Combat:section("Combat Settings", "left")

local combatEnabled = CombatMain:toggle(
    "Enable combat module",
    false,
    function(value)
        print("Combat module:", value)
    end
)

local showCombatInfo = CombatMain:toggle(
    "Show combat information",
    true
)

CombatMain:separator()

CombatMain:slider(
    "Display FOV",
    10,
    300,
    100,
    { suffix = " px" }
)

CombatMain:label("VOID HUB | Combat")

--==================================================
-- FARMING TAB
--==================================================

local Farming = Window:tab("Farming")

local FarmMain = Farming:section("Farm Settings", "left")

local farmingEnabled = FarmMain:toggle(
    "Enable farming module",
    false,
    function(value)
        print("Farming module:", value)
    end
)

FarmMain:slider(
    "Farm range",
    10,
    500,
    100,
    { suffix = " studs" }
)

FarmMain:dropdown(
    "Farm mode",
    { "Manual", "Nearby NPCs", "Display only" },
    "Manual",
    function(value)
        print("Farm mode:", value)
    end
)

--==================================================
-- VISUALS TAB
--==================================================

local Visuals = Window:tab("Visuals")

local VisualMain = Visuals:section("Visual Settings", "left")

VisualMain:toggle("Show player information", true)
VisualMain:toggle("Show NPC information", false)
VisualMain:toggle("Show distance labels", true)

VisualMain:color(
    "ESP color",
    accent,
    function(color)
        print("ESP color changed")
    end
)

VisualMain:separator()

VisualMain:toggle("Show FOV circle", false)

--==================================================
-- SETTINGS TAB
--==================================================

local Settings = Window:tab("Settings")

local SettingsMain = Settings:section("Interface", "left")

SettingsMain:button("Print GUI status", function()
    print("VOID HUB is running")
    print("LinusWare API:", lw.version)
end)

SettingsMain:button("Show notification", function()
    lw.log("VOID HUB is active", {
        kind = "success",
        title = "VOID HUB"
    })
end)

SettingsMain:keybind(
    "Toggle window visibility",
    Enum.KeyCode.RightShift,
    function()
        Window:toggle()
    end
)

SettingsMain:separator()

SettingsMain:button("Close window", function()
    Window:destroy()
end)

--==================================================
-- CONSOLE TAB
--==================================================

local Console = Window:tab("Console")

local ConsoleMain = Console:section("Information", "left")

local statusLabel = ConsoleMain:label("Status: Running")

ConsoleMain:button("Refresh status", function()
    statusLabel.Value = "Status: Running | API " .. lw.version
end)

ConsoleMain:button("Print test message", function()
    print("[VOID HUB] GUI test successful")
end)

--==================================================
-- START
--==================================================

Window:show()

lw.log("VOID HUB interface loaded", {
    kind = "success",
    title = "VOID HUB"
})

print("[VOID HUB] Loaded successfully")
