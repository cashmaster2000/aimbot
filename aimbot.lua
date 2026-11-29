-- VOID Auto-Aim — corrected Roblox Studio NPC training version
-- Install as a LocalScript in StarterPlayer > StarterPlayerScripts.
-- Add NPC Models to Workspace > AimTrainingTargets.
-- RightControl: show/hide panel | GUI button: enable/disable camera tracking.
-- X: hide panel (RightControl reopens it).
-- Player characters are intentionally excluded; this is for your own Studio experience.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")

local CONFIG = {
    ToggleKey = Enum.KeyCode.RightControl,
    FOVRadius = 160,
    MaxTargetDistance = 1500,
    AimPartName = "Head",
    Smoothness = 0.12,
    TargetFolderName = "AimTrainingTargets",
    RequireLineOfSight = true,
    ScanAllWorkspaceNPCs = false,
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

local enabled, panelVisible, destroyed = false, true, false
local currentTarget = nil
local RENDER_BIND_NAME = "VOID_NPCAimCamera"

local function make(className, properties, parent)
    local object = Instance.new(className)
    for key, value in pairs(properties) do object[key] = value end
    object.Parent = parent
    return object
end

local gui = make("ScreenGui", {
    Name = "VOID_AutoAim_Studio",
    ResetOnSpawn = false,
    IgnoreGuiInset = true,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
}, PlayerGui)

local panel = make("Frame", {
    Name = "Panel",
    Size = UDim2.fromOffset(290, 174),
    Position = UDim2.new(0, 12, 0.5, -87),
    BackgroundColor3 = COLORS.Background,
    BorderSizePixel = 0,
}, gui)
make("UICorner", {CornerRadius = UDim.new(0, 12)}, panel)
make("UIStroke", {Color = COLORS.Purple, Thickness = 1.5}, panel)

local header = make("Frame", {
    Name = "Header",
    Size = UDim2.new(1, 0, 0, 38),
    BackgroundColor3 = COLORS.Panel,
    BorderSizePixel = 0,
}, panel)
make("UICorner", {CornerRadius = UDim.new(0, 12)}, header)

make("TextLabel", {
    BackgroundTransparency = 1,
    Position = UDim2.fromOffset(10, 3),
    Size = UDim2.new(1, -52, 1, -6),
    Font = Enum.Font.GothamBold,
    Text = "VOID AUTO-AIM / NPC",
    TextColor3 = COLORS.Text,
    TextSize = 13,
    TextXAlignment = Enum.TextXAlignment.Left,
}, header)

local closeButton = make("TextButton", {
    Name = "HidePanel",
    Position = UDim2.new(1, -34, 0, 3),
    Size = UDim2.fromOffset(29, 29),
    BackgroundColor3 = COLORS.Panel,
    BorderSizePixel = 0,
    Font = Enum.Font.GothamBold,
    Text = "×",
    TextColor3 = COLORS.Red,
    TextSize = 19,
}, header)
make("UICorner", {CornerRadius = UDim.new(0, 7)}, closeButton)

local status = make("TextLabel", {
    BackgroundTransparency = 1,
    Position = UDim2.fromOffset(11, 47),
    Size = UDim2.new(1, -22, 0, 18),
    Font = Enum.Font.GothamSemibold,
    Text = "STATUS: OFF",
    TextColor3 = COLORS.Muted,
    TextSize = 11,
    TextXAlignment = Enum.TextXAlignment.Left,
}, panel)

local targetLabel = make("TextLabel", {
    BackgroundTransparency = 1,
    Position = UDim2.fromOffset(11, 69),
    Size = UDim2.new(1, -22, 0, 18),
    Font = Enum.Font.Gotham,
    Text = "TARGET: none",
    TextColor3 = COLORS.Muted,
    TextSize = 10,
    TextXAlignment = Enum.TextXAlignment.Left,
}, panel)

local toggleButton = make("TextButton", {
    Name = "AimToggle",
    Position = UDim2.fromOffset(11, 98),
    Size = UDim2.new(1, -22, 0, 38),
    BackgroundColor3 = COLORS.Purple,
    BorderSizePixel = 0,
    Font = Enum.Font.GothamBold,
    Text = "ENABLE AIMLOCK",
    TextColor3 = COLORS.Text,
    TextSize = 12,
}, panel)
make("UICorner", {CornerRadius = UDim.new(0, 8)}, toggleButton)

make("TextLabel", {
    BackgroundTransparency = 1,
    Position = UDim2.fromOffset(11, 143),
    Size = UDim2.new(1, -22, 0, 20),
    Font = Enum.Font.Gotham,
    Text = "RightControl: show / hide panel",
    TextColor3 = COLORS.Muted,
    TextSize = 9,
    TextXAlignment = Enum.TextXAlignment.Left,
}, panel)

local fovCircle = make("Frame", {
    Name = "FOVCircle",
    AnchorPoint = Vector2.new(0.5, 0.5),
    Position = UDim2.fromOffset(0, 0),
    Size = UDim2.fromOffset(CONFIG.FOVRadius * 2, CONFIG.FOVRadius * 2),
    BackgroundTransparency = 1,
    Visible = false,
    Active = false,
}, gui)
make("UICorner", {CornerRadius = UDim.new(1, 0)}, fovCircle)
make("UIStroke", {Color = COLORS.Pink, Thickness = 1.5, Transparency = 0.08}, fovCircle)

local crosshair = make("Frame", {
    Name = "Crosshair",
    AnchorPoint = Vector2.new(0.5, 0.5),
    Size = UDim2.fromOffset(8, 8),
    Position = UDim2.fromOffset(0, 0),
    BackgroundColor3 = COLORS.Purple,
    BackgroundTransparency = 0.15,
    BorderSizePixel = 0,
    ZIndex = 5,
}, gui)
make("UICorner", {CornerRadius = UDim.new(1, 0)}, crosshair)
make("UIStroke", {Color = COLORS.Pink, Thickness = 1}, crosshair)

local function getCamera()
    return Workspace.CurrentCamera
end

local function updateOverlayPositions()
    local camera = getCamera()
    if not camera then return end
    local viewport = camera.ViewportSize
    local center = Vector2.new(viewport.X * 0.5, viewport.Y * 0.5)
    fovCircle.Position = UDim2.fromOffset(center.X, center.Y)
    if not currentTarget then
        crosshair.Position = UDim2.fromOffset(center.X, center.Y)
    end
end

local function getCandidates()
    local folder = Workspace:FindFirstChild(CONFIG.TargetFolderName)
    if folder then return folder:GetChildren() end
    if not CONFIG.ScanAllWorkspaceNPCs then return {} end

    local results = {}
    for _, item in ipairs(Workspace:GetDescendants()) do
        if item:IsA("Model") then table.insert(results, item) end
    end
    return results
end

local function getAimPart(model)
    local part = model:FindFirstChild(CONFIG.AimPartName)
    if not (part and part:IsA("BasePart")) then
        part = model:FindFirstChild("HumanoidRootPart")
    end
    return (part and part:IsA("BasePart")) and part or nil
end

local function isValidTarget(model)
    if not model:IsA("Model") then return nil end
    if Players:GetPlayerFromCharacter(model) then return nil end
    local humanoid = model:FindFirstChildOfClass("Humanoid")
    if not humanoid or humanoid.Health <= 0 then return nil end
    return getAimPart(model)
end

local function hasLineOfSight(model, part, camera)
    if not CONFIG.RequireLineOfSight then return true end
    local origin = camera.CFrame.Position
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    local exclusions = {gui}
    if LocalPlayer.Character then table.insert(exclusions, LocalPlayer.Character) end
    params.FilterDescendantsInstances = exclusions
    local result = Workspace:Raycast(origin, part.Position - origin, params)
    return result == nil or result.Instance:IsDescendantOf(model)
end

local function chooseTarget(camera)
    local viewport = camera.ViewportSize
    local center = Vector2.new(viewport.X * 0.5, viewport.Y * 0.5)
    local bestModel, bestPart = nil, nil
    local bestScreenDistance, bestWorldDistance = math.huge, math.huge

    for _, model in ipairs(getCandidates()) do
        local part = isValidTarget(model)
        if part then
            local worldDistance = (part.Position - camera.CFrame.Position).Magnitude
            if worldDistance <= CONFIG.MaxTargetDistance then
                local point, onScreen = camera:WorldToViewportPoint(part.Position)
                if onScreen and point.Z > 0 then
                    local screenDistance = (Vector2.new(point.X, point.Y) - center).Magnitude
                    local better = screenDistance < bestScreenDistance
                        or (math.abs(screenDistance - bestScreenDistance) < 0.001
                            and worldDistance < bestWorldDistance)
                    if screenDistance <= CONFIG.FOVRadius and better
                        and hasLineOfSight(model, part, camera) then
                        bestModel, bestPart = model, part
                        bestScreenDistance, bestWorldDistance = screenDistance, worldDistance
                    end
                end
            end
        end
    end
    return bestModel, bestPart
end

local function setEnabled(value)
    enabled = value
    currentTarget = nil
    fovCircle.Visible = enabled
    toggleButton.Text = enabled and "DISABLE AIMLOCK" or "ENABLE AIMLOCK"
    toggleButton.BackgroundColor3 = enabled and COLORS.Pink or COLORS.Purple
    status.Text = enabled and "STATUS: ENABLED" or "STATUS: OFF"
    status.TextColor3 = enabled and COLORS.Green or COLORS.Muted
    targetLabel.Text = "TARGET: none"
    targetLabel.TextColor3 = COLORS.Muted
    updateOverlayPositions()
end

local function setPanelVisible(value)
    panelVisible = value
    panel.Visible = value
end

toggleButton.Activated:Connect(function()
    setEnabled(not enabled)
end)

closeButton.Activated:Connect(function()
    setPanelVisible(false)
end)

UserInputService.InputBegan:Connect(function(input, processed)
    if not processed and input.KeyCode == CONFIG.ToggleKey then
        setPanelVisible(not panelVisible)
    end
end)

-- Drag panel with mouse or touch.
do
    local dragging, dragStart, startPosition = false, nil, nil
    header.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            dragStart = input.Position
            startPosition = panel.Position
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
    UserInputService.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch then
            dragging = false
        end
    end)
end

local function renderStep()
    if destroyed then return end
    local camera = getCamera()
    if not camera then return end
    updateOverlayPositions()

    if not enabled then
        currentTarget = nil
        return
    end

    local model, part = chooseTarget(camera)
    currentTarget = model
    if model and part then
        targetLabel.Text = "TARGET: " .. model.Name
        targetLabel.TextColor3 = COLORS.Pink

        local point, onScreen = camera:WorldToViewportPoint(part.Position)
        if onScreen and point.Z > 0 then
            crosshair.Position = UDim2.fromOffset(point.X, point.Y)
            crosshair.BackgroundColor3 = COLORS.Pink
        end

        local desired = CFrame.lookAt(camera.CFrame.Position, part.Position)
        camera.CFrame = camera.CFrame:Lerp(desired, math.clamp(CONFIG.Smoothness, 0.01, 1))
    else
        targetLabel.Text = "TARGET: none in FOV"
        targetLabel.TextColor3 = COLORS.Muted
        crosshair.BackgroundColor3 = COLORS.Purple
    end
end

-- Execute after Roblox's default camera update.
RunService:BindToRenderStep(
    RENDER_BIND_NAME,
    Enum.RenderPriority.Camera.Value + 1,
    renderStep
)

gui.Destroying:Connect(function()
    destroyed = true
    RunService:UnbindFromRenderStep(RENDER_BIND_NAME)
end)

updateOverlayPositions()
setEnabled(false)
