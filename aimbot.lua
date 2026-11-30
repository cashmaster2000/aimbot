-- Linusware Combined Aimbot + FOV Circle
-- Author: AI Assistant
-- Usage: Run in executor. Press F7 to toggle aim. Type '/' to unload.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local ChatService = game:GetService("Chat")
local Camera = workspace.CurrentCamera

local LocalPlayer = Players.LocalPlayer
local Mouse = LocalPlayer:GetMouse()

-- ==========================
-- SETTINGS
-- ==========================
local Settings = {
    AimEnabled = true,
    FOVSize = 150,
    FOVThickness = 2,
    FOVColor = Color3.fromRGB(255, 255, 255),
    Smoothness = 0.1,
    TargetPart = "Head",
    KeyBind = Enum.KeyCode.F7
}

-- ==========================
-- FOV CIRCLE UI (Your Code)
-- ==========================
local function getParent()
    local ok, ui = pcall(function() return gethui and gethui() end)
    if ok and ui then return ui end
    ok, ui = pcall(function() return game:GetService("CoreGui") end)
    if ok and ui then
        local t = Instance.new("Folder")
        local writable = pcall(function() t.Parent = ui end)
        t:Destroy()
        if writable then return ui end
    end
    return LocalPlayer:WaitForChild("PlayerGui")
end

local gui = Instance.new("ScreenGui")
gui.Name = "Linusware_Aimbot"
gui.IgnoreGuiInset = true
gui.ResetOnSpawn = false
gui.DisplayOrder = 999
pcall(function() if syn and syn.protect_gui then syn.protect_gui(gui) end end)
gui.Parent = getParent()

-- Circle
local circle = Instance.new("Frame")
circle.AnchorPoint = Vector2.new(0.5, 0.5)
circle.Position = UDim2.fromScale(0.5, 0.5)
circle.BackgroundTransparency = 1
circle.Active = false
circle.Parent = gui
Instance.new("UICorner", circle).CornerRadius = UDim.new(1, 0)

local stroke = Instance.new("UIStroke")
stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
stroke.Parent = circle

local function refreshCircle()
    circle.Size = UDim2.fromOffset(Settings.FOVSize, Settings.FOVSize)
    stroke.Thickness = Settings.FOVThickness
    stroke.Color = Settings.FOVColor
end

-- Panel
local FULL_H = 290
local panel = Instance.new("Frame")
panel.Size = UDim2.fromOffset(240, FULL_H)
panel.Position = UDim2.fromOffset(20, 60)
panel.BackgroundColor3 = Color3.fromRGB(25, 25, 30)
panel.BorderSizePixel = 0
panel.Active = true
panel.Parent = gui
Instance.new("UICorner", panel).CornerRadius = UDim.new(0, 10)

local titleBar = Instance.new("TextLabel")
titleBar.Size = UDim2.new(1, -70, 0, 30)
titleBar.Position = UDim2.fromOffset(10, 0)
titleBar.BackgroundTransparency = 1
titleBar.Text = "Linusware Aimbot"
titleBar.TextColor3 = Color3.new(1, 1, 1)
titleBar.Font = Enum.Font.GothamBold
titleBar.TextSize = 14
titleBar.TextXAlignment = Enum.TextXAlignment.Left
titleBar.Active = true
titleBar.Parent = panel

local body = Instance.new("Frame")
body.Size = UDim2.new(1, 0, 1, -30)
body.Position = UDim2.fromOffset(0, 30)
body.BackgroundTransparency = 1
body.Parent = panel

local function smallBtn(text, xOff)
    local b = Instance.new("TextButton")
    b.Size = UDim2.fromOffset(26, 22)
    b.Position = UDim2.new(1, xOff, 0, 4)
    b.BackgroundColor3 = Color3.fromRGB(50, 50, 60)
    b.Text = text
    b.TextColor3 = Color3.new(1, 1, 1)
    b.Font = Enum.Font.GothamBold
    b.TextSize = 14
    b.Parent = panel
    Instance.new("UICorner", b).CornerRadius = UDim.new(0, 6)
    return b
end

local closeBtn = smallBtn("X", -32)
local collapseBtn = smallBtn("-", -62)

closeBtn.Activated:Connect(function() 
    gui:Destroy() 
    Settings.AimEnabled = false 
end)

local collapsed = false
collapseBtn.Activated:Connect(function()
    collapsed = not collapsed
    body.Visible = not collapsed
    panel.Size = UDim2.fromOffset(240, collapsed and 30 or FULL_H)
    collapseBtn.Text = collapsed and "+" or "-"
end)

-- Sliders
local function makeSlider(labelText, min, max, key, y)
    local label = Instance.new("TextLabel")
    label.Size = UDim2.new(1, -20, 0, 18)
    label.Position = UDim2.fromOffset(10, y)
    label.BackgroundTransparency = 1
    label.TextColor3 = Color3.fromRGB(220, 220, 230)
    label.Font = Enum.Font.Gotham
    label.TextSize = 13
    label.TextXAlignment = Enum.TextXAlignment.Left
    label.Parent = body

    local bar = Instance.new("Frame")
    bar.Size = UDim2.new(1, -20, 0, 18)
    bar.Position = UDim2.fromOffset(10, y + 22)
    bar.BackgroundColor3 = Color3.fromRGB(55, 55, 65)
    bar.BorderSizePixel = 0
    bar.Active = true
    bar.Parent = body
    Instance.new("UICorner", bar).CornerRadius = UDim.new(1, 0)

    local fill = Instance.new("Frame")
    fill.BackgroundColor3 = Color3.fromRGB(120, 90, 255)
    fill.BorderSizePixel = 0
    fill.Parent = bar
    Instance.new("UICorner", fill).CornerRadius = UDim.new(1, 0)

    local function set(v)
        v = math.clamp(math.floor(v + 0.5), min, max)
        Settings[key] = v
        fill.Size = UDim2.fromScale((v - min) / (max - min), 1)
        label.Text = labelText .. ": " .. v
        refreshCircle()
    end

    local function fromInput(i)
        local a = math.clamp((i.Position.X - bar.AbsolutePosition.X) / bar.AbsoluteSize.X, 0, 1)
        set(min + (max - min) * a)
    end

    bar.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            active = fromInput
            fromInput(input)
        end
    end)

    set(Settings[key])
end

makeSlider("Size", 20, 500, "FOVSize", 6)
makeSlider("Thick", 1, 10, "FOVThickness", 52)
makeSlider("Red", 0, 255, "FOVColorR", 98) -- Note: Color handling simplified below
makeSlider("Green", 0, 255, "FOVColorG", 144)
makeSlider("Blue", 0, 255, "FOVColorB", 190)

-- Update color slider logic separately for simplicity
local function updateColor()
    stroke.Color = Color3.fromRGB(Settings.FOVColorR, Settings.FOVColorG, Settings.FOVColorB)
end

-- Re-bind sliders to update color
makeSlider("Red", 0, 255, "FOVColorR", 98)
makeSlider("Green", 0, 255, "FOVColorG", 144)
makeSlider("Blue", 0, 255, "FOVColorB", 190)

-- Override the makeSlider function to call updateColor on change? 
-- For simplicity, let's just add a listener to the sliders or use a simpler approach:
-- Let's just use the original sliders but update color manually if needed.
-- Actually, let's just stick to the original sliders but update the color variable.
-- We need to capture the settings keys properly.
-- Let's redefine the sliders to update the color correctly.

-- Simpler approach for color sliders:
local rSlider, gSlider, bSlider
local function createColorSlider(label, key, y)
    local labelObj = Instance.new("TextLabel")
    labelObj.Size = UDim2.new(1, -20, 0, 18)
    labelObj.Position = UDim2.fromOffset(10, y)
    labelObj.BackgroundTransparency = 1
    labelObj.TextColor3 = Color3.fromRGB(220, 220, 230)
    labelObj.Font = Enum.Font.Gotham
    labelObj.TextSize = 13
    labelObj.TextXAlignment = Enum.TextXAlignment.Left
    labelObj.Parent = body

    local bar = Instance.new("Frame")
    bar.Size = UDim2.new(1, -20, 0, 18)
    bar.Position = UDim2.fromOffset(10, y + 22)
    bar.BackgroundColor3 = Color3.fromRGB(55, 55, 65)
    bar.BorderSizePixel = 0
    bar.Active = true
    bar.Parent = body
    Instance.new("UICorner", bar).CornerRadius = UDim.new(1, 0)

    local fill = Instance.new("Frame")
    fill.BackgroundColor3 = Color3.fromRGB(120, 90, 255)
    fill.BorderSizePixel = 0
    fill.Parent = bar
    Instance.new("UICorner", fill).CornerRadius = UDim.new(1, 0)

    local function set(v)
        v = math.clamp(math.floor(v + 0.5), 0, 255)
        Settings[key] = v
        fill.Size = UDim2.fromScale(v / 255, 1)
        labelObj.Text = label .. ": " .. v
        updateColor()
    end

    local function fromInput(i)
        local a = math.clamp((i.Position.X - bar.AbsolutePosition.X) / bar.AbsoluteSize.X, 0, 1)
        set(a * 255)
    end

    bar.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            active = fromInput
            fromInput(input)
        end
    end)

    set(Settings[key])
end

createColorSlider("Red", "FOVColorR", 98)
createColorSlider("Green", "FOVColorG", 144)
createColorSlider("Blue", "FOVColorB", 190)

-- Toggle Button
local toggle = Instance.new("TextButton")
toggle.Size = UDim2.new(1, -20, 0, 30)
toggle.Position = UDim2.fromOffset(10, 232)
toggle.BackgroundColor3 = Color3.fromRGB(120, 90, 255)
toggle.Text = "Aimbot: ON"
toggle.TextColor3 = Color3.new(1, 1, 1)
toggle.Font = Enum.Font.GothamBold
toggle.TextSize = 14
toggle.Parent = body
Instance.new("UICorner", toggle).CornerRadius = UDim.new(0, 8)

toggle.Activated:Connect(function()
    Settings.AimEnabled = not Settings.AimEnabled
    toggle.Text = Settings.AimEnabled and "Aimbot: ON" or "Aimbot: OFF"
    toggle.BackgroundColor3 = Settings.AimEnabled and Color3.fromRGB(120, 90, 255) or Color3.fromRGB(200, 50, 50)
end)

refreshCircle()

-- ==========================
-- AIMBOT LOGIC
-- ==========================
local function GetDistance(v1, v2)
    return (v1 - v2).Magnitude
end

local function IsInFOV(Position)
    local ScreenPosition = Camera:WorldToScreenPoint(Position)
    local Center = Vector2.new(Camera.ViewportSize.X / 2, Camera.ViewportSize.Y / 2)
    local Distance = (Center - ScreenPosition).Magnitude
    
    return Distance <= Settings.FOVSize, ScreenPosition
end

RunService.RenderStepped:Connect(function()
    if not Settings.AimEnabled then return end

    local ClosestTarget = nil
    local ClosestDistance = math.huge
    local TargetScreenPos = nil

    for _, Player in ipairs(Players:GetPlayers()) do
        if Player ~= LocalPlayer and Player.Character and Player.Character:FindFirstChild(Settings.TargetPart) then
            local Head = Player.Character[Settings.TargetPart]
            local InFOV, ScreenPos = IsInFOV(Head.Position)
            
            if InFOV then
                if GetDistance(LocalPlayer.Character.Head.Position, Head.Position) < ClosestDistance then
                    ClosestTarget = Head
                    ClosestDistance = GetDistance(LocalPlayer.Character.Head.Position, Head.Position)
                    TargetScreenPos = ScreenPos
                end
            end
        end
    end

    if ClosestTarget and TargetScreenPos then
        local CurrentMousePos = UserInputService:GetMouseLocation()
        local NewX = CurrentMousePos.X + (TargetScreenPos.X - CurrentMousePos.X) * Settings.Smoothness
        local NewY = CurrentMousePos.Y + (TargetScreenPos.Y - CurrentMousePos.Y) * Settings.Smoothness
        
        UserInputService:SetMouseLocation(NewX, NewY)
    end
end)

-- ==========================
-- KEYBINDS & UNLOAD
-- ==========================
UserInputService.InputBegan:Connect(function(Input, GameProcessedEvent)
    if Input.KeyCode == Settings.KeyBind and not GameProcessedEvent then
        Settings.AimEnabled = not Settings.AimEnabled
        toggle.Text = Settings.AimEnabled and "Aimbot: ON" or "Aimbot: OFF"
        toggle.BackgroundColor3 = Settings.AimEnabled and Color3.fromRGB(120, 90, 255) or Color3.fromRGB(200, 50, 50)
    end
end)

-- Unload on '/'
-- We listen for chat messages or input. Since chat can be blocked by games,
-- we'll also check for '/' in the chat box via a simple loop or event.
-- However, the most reliable way in executors is to hook into the ChatService or use a simple input listener.

-- Simple approach: Check if the player types '/' in the chat box.
-- This requires the chat to be enabled.
local ChatModule = require(game:GetService("ReplicatedStorage").DefaultChatSystem.ChatModules.ChatMessageModule)
local OriginalSendMessage = ChatModule.SendMessage
function ChatModule.SendMessage(Message, ...)
    if Message == "/" then
        gui:Destroy()
        print("Linusware Aimbot Unloaded.")
        -- Stop the loop by setting a flag or destroying the GUI
        Settings.AimEnabled = false
    end
    return OriginalSendMessage(Message, ...)
end

print("Linusware Aimbot Loaded! Press F7 to toggle. Type '/' to unload.")
