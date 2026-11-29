-- VOID Aimlock (Roblox Studio LocalScript)
-- For use only in a Roblox experience you own/control.
-- Place in StarterPlayer > StarterPlayerScripts.
--
-- Controls:
--   RightControl: show/hide the panel
--   GUI "AIMLOCK" button: enable/disable camera tracking
--   Right mouse button: optional hold-to-aim (enabled in settings below)
--
-- This is a camera-tracking example for NPC training targets in your own place.
-- It does not move the OS mouse, inject into Roblox, or target other players.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")
local Camera = Workspace.CurrentCamera

local CONFIG = {
    ToggleKey = Enum.KeyCode.RightControl,
    HoldToAim = false, -- set true to require holding right mouse button
    FOVRadius = 140, -- pixels
    MaxTargetDistance = 1200, -- studs
    AimPartName = "Head", -- falls back to HumanoidRootPart
    Smoothness = 0.18, -- 0.01 = slow, 1 = instant
    TeamCheck = false, -- NPC-only example; player targets are excluded regardless
    TargetFolderName = "AimTrainingTargets", -- create this Folder in Workspace
}

local COLORS = {
    Background = Color3.fromRGB(13, 10, 19),
    Panel = Color3.fromRGB(25, 17, 37),
    Purple = Color3.fromRGB(145, 75, 255),
    Pink = Color3.fromRGB(255, 75, 190),
    Text = Color3.fromRGB(245, 239, 255),
    Muted = Color3.fromRGB(169, 151, 190),
    Green = Color3.fromRGB(100, 230, 160),
    Red = Color3.fromRGB(255, 100, 120),
}

local enabled = false
local panelVisible = true
local holdDown = false
local currentTarget = nil
local connections = {}

local function make(className, properties, parent)
    local object = Instance.new(className)
    for key, value in pairs(properties) do
        object[key] = value
    end
    object.Parent = parent
    return object
end

local gui = make("ScreenGui", {
    Name = "VOIDAimlock",
    ResetOnSpawn = false,
    IgnoreGuiInset = true,
}, PlayerGui)

local panel = make("Frame", {
    Name = "Panel",
    Size = UDim2.fromOffset(300, 190),
    Position = UDim2.new(0, 24, 0.5, -95),
    BackgroundColor3 = COLORS.Background,
    BorderSizePixel = 0,
}, gui)
make("UICorner", { CornerRadius = UDim.new(0, 12) }, panel)
make("UIStroke", { Color = COLORS.Purple, Thickness = 1.5 }, panel)

local header = make("Frame", {
    Size = UDim2.new(1, 0, 0, 48),
    BackgroundColor3 = COLORS.Panel,
    BorderSizePixel = 0,
}, panel)
make("UICorner", { CornerRadius = UDim.new(0, 12) }, header)

make("TextLabel", {
    BackgroundTransparency = 1,
    Position = UDim2.fromOffset(13, 4),
    Size = UDim2.new(1, -26, 0, 22),
    Font = Enum.Font.GothamBold,
    Text = "VOID  /  AIMLOCK",
    TextColor3 = COLORS.Text,
    TextSize = 16,
    TextXAlignment = Enum.TextXAlignment.Left,
}, header)

make("TextLabel", {
    BackgroundTransparency = 1,
    Position = UDim2.fromOffset(14, 26),
    Size = UDim2.new(1, -28, 0, 15),
    Font = Enum.Font.Gotham,
    Text = "NPC TRAINING CAMERA TRACKER",
    TextColor3 = COLORS.Pink,
    TextSize = 9,
    TextXAlignment = Enum.TextXAlignment.Left,
}, header)

local status = make("TextLabel", {
    BackgroundTransparency = 1,
    Position = UDim2.fromOffset(14, 58),
    Size = UDim2.new(1, -28, 0, 20),
    Font = Enum.Font.GothamSemibold,
    Text = "STATUS: DISABLED",
    TextColor3 = COLORS.Muted,
    TextSize = 11,
    TextXAlignment = Enum.TextXAlignment.Left,
}, panel)

local targetLabel = make("TextLabel", {
    BackgroundTransparency = 1,
    Position = UDim2.fromOffset(14, 80),
    Size = UDim2.new(1, -28, 0, 18),
    Font = Enum.Font.Gotham,
    Text = "TARGET: none",
    TextColor3 = COLORS.Muted,
    TextSize = 10,
    TextXAlignment = Enum.TextXAlignment.Left,
}, panel)

local toggleButton = make("TextButton", {
    Name = "AimToggle",
    Position = UDim2.fromOffset(14, 108),
    Size = UDim2.new(1, -28, 0, 38),
    BackgroundColor3 = COLORS.Purple,
    BorderSizePixel = 0,
    AutoButtonColor = true,
    Font = Enum.Font.GothamBold,
    Text = "ENABLE AIMLOCK",
    TextColor3 = COLORS.Text,
    TextSize = 12,
}, panel)
make("UICorner", { CornerRadius = UDim.new(0, 7) }, toggleButton)

make("TextLabel", {
    BackgroundTransparency = 1,
    Position = UDim2.fromOffset(14, 153),
    Size = UDim2.new(1, -28, 0, 25),
    Font = Enum.Font.Gotham,
    Text = "RightControl: hide/show GUI",
    TextColor3 = COLORS.Muted,
    TextSize = 9,
    TextXAlignment = Enum.TextXAlignment.Left,
}, panel)

-- FOV ring is drawn in screen pixels and follows the current viewport center.
local fov = make("Frame", {
    Name = "FOVCircle",
    AnchorPoint = Vector2.new(0.5, 0.5),
    Position = UDim2.fromScale(0.5, 0.5),
    Size = UDim2.fromOffset(CONFIG.FOVRadius * 2, CONFIG.FOVRadius * 2),
    BackgroundTransparency = 1,
    Visible = false,
}, gui)
make("UICorner", { CornerRadius = UDim.new(1, 0) }, fov)
make("UIStroke", { Color = COLORS.Pink, Thickness = 1.5, Transparency = 0.1 }, fov)

local function getTargetFolder()
    return Workspace:FindFirstChild(CONFIG.TargetFolderName)
end

local function isValidNpc(model)
    if not model:IsA("Model") then return false end
    if Players:GetPlayerFromCharacter(model) then return false end

    local humanoid = model:FindFirstChildOfClass("Humanoid")
    if not humanoid or humanoid.Health <= 0 then return false end

    local part = model:FindFirstChild(CONFIG.AimPartName)
    if not (part and part:IsA("BasePart")) then
        part = model:FindFirstChild("HumanoidRootPart")
    end
    if not (part and part:IsA("BasePart")) then return false end

    return humanoid, part
end

local function hasLineOfSight(targetModel, targetPart)
    local character = LocalPlayer.Character
    local origin = Camera.CFrame.Position
    local direction = targetPart.Position - origin

    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    params.FilterDescendantsInstances = { character, gui }

    local result = Workspace:Raycast(origin, direction, params)
    return result == nil or result.Instance:IsDescendantOf(targetModel)
end

local function chooseTarget()
    local folder = getTargetFolder()
    if not folder then return nil end

    local viewport = Camera.ViewportSize
    local center = Vector2.new(viewport.X / 2, viewport.Y / 2)
    local bestModel = nil
    local bestPart = nil
    local bestScore = math.huge

    for _, model in ipairs(folder:GetChildren()) do
        local humanoid, part = isValidNpc(model)
        if humanoid and part then
            local worldDistance = (part.Position - Camera.CFrame.Position).Magnitude
            if worldDistance <= CONFIG.MaxTargetDistance then
                local screenPoint, onScreen = Camera:WorldToViewportPoint(part.Position)
                if onScreen and screenPoint.Z > 0 then
                    local screenDistance = (Vector2.new(screenPoint.X, screenPoint.Y) - center).Magnitude
                    if screenDistance <= CONFIG.FOVRadius and screenDistance < bestScore
                        and hasLineOfSight(model, part) then
                        bestScore = screenDistance
                        bestModel = model
                        bestPart = part
                    end
                end
            end
        end
    end

    if bestModel then
        return bestModel, bestPart
    end
    return nil
end

local function setEnabled(value)
    enabled = value
    currentTarget = nil
    fov.Visible = enabled
    toggleButton.Text = enabled and "DISABLE AIMLOCK" or "ENABLE AIMLOCK"
    toggleButton.BackgroundColor3 = enabled and COLORS.Pink or COLORS.Purple
    status.Text = enabled and "STATUS: ENABLED" or "STATUS: DISABLED"
    status.TextColor3 = enabled and COLORS.Green or COLORS.Muted
    if not enabled then
        targetLabel.Text = "TARGET: none"
    end
end

toggleButton.Activated:Connect(function()
    setEnabled(not enabled)
end)

UserInputService.InputBegan:Connect(function(input, gameProcessed)
    if input.KeyCode == CONFIG.ToggleKey and not gameProcessed then
        panelVisible = not panelVisible
        panel.Visible = panelVisible
    elseif input.UserInputType == Enum.UserInputType.MouseButton2 then
        holdDown = true
    end
end)

UserInputService.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton2 then
        holdDown = false
    end
end)

-- Drag panel by header.
do
    local dragging = false
    local dragStart
    local startPosition
    header.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            dragStart = input.Position
            startPosition = panel.Position
            input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then
                    dragging = false
                end
            end)
        end
    end)

    UserInputService.InputChanged:Connect(function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement
            or input.UserInputType == Enum.UserInputType.Touch) then
            local delta = input.Position - dragStart
            panel.Position = UDim2.new(
                startPosition.X.Scale, startPosition.X.Offset + delta.X,
                startPosition.Y.Scale, startPosition.Y.Offset + delta.Y
            )
        end
    end)
end

local renderConnection = RunService.RenderStepped:Connect(function()
    if not enabled then return end
    if CONFIG.HoldToAim and not holdDown then
        currentTarget = nil
        targetLabel.Text = "TARGET: hold right mouse"
        return
    end

    local model, part = chooseTarget()
    currentTarget = model

    if model and part then
        targetLabel.Text = "TARGET: " .. model.Name
        -- Smoothly rotate the camera toward the selected NPC part.
        local cameraPosition = Camera.CFrame.Position
        local desired = CFrame.lookAt(cameraPosition, part.Position)
        local alpha = math.clamp(CONFIG.Smoothness, 0.01, 1)
        Camera.CFrame = Camera.CFrame:Lerp(desired, alpha)
    else
        targetLabel.Text = "TARGET: none in FOV"
    end
end)

gui.Destroying:Connect(function()
    renderConnection:Disconnect()
end)
