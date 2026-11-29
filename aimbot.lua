-- VOID Auto-Aim - DELTA / MOBILE OPTIMIZED
-- Paste into Delta Executor -> Execute

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")
local Camera = Workspace.CurrentCamera

-- CONFIGURATION
local CONFIG = {
    FOVRadius = 160, -- Pixel radius around center to lock
    MaxTargetDistance = 1500, -- Max studs away
    AimPartName = "Head", -- Priority body part
    Smoothness = 0.12, -- Lower = smoother/slower, Higher = snappier
    TargetFolderName = "AimTrainingTargets", -- Optional folder name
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

-- STATE
local enabled = false
local panelVisible = true
local currentTarget = nil

-- HELPER: Create Instance
local function make(className, properties, parent)
    local object = Instance.new(className)
    for key, value in pairs(properties) do
        object[key] = value
    end
    object.Parent = parent
    return object
end

-- GUI SETUP
local gui = make("ScreenGui", {
    Name = "VOID_AutoAim_Delta",
    ResetOnSpawn = false,
    IgnoreGuiInset = true,
}, PlayerGui)

-- PANEL
local panel = make("Frame", {
    Name = "Panel",
    Size = UDim2.fromOffset(280, 160),
    Position = UDim2.new(0, 10, 0.5, -80),
    BackgroundColor3 = COLORS.Background,
    BorderSizePixel = 0,
    AnchorPoint = Vector2.new(0, 0.5),
}, gui)
make("UICorner", { CornerRadius = UDim.new(0, 12) }, panel)
make("UIStroke", { Color = COLORS.Purple, Thickness = 1.5 }, panel)

-- HEADER
local header = make("Frame", {
    Size = UDim2.new(1, 0, 0, 36),
    BackgroundColor3 = COLORS.Panel,
    BorderSizePixel = 0,
}, panel)
make("UICorner", { CornerRadius = UDim.new(0, 12) }, header)

make("TextLabel", {
    BackgroundTransparency = 1,
    Position = UDim2.fromOffset(10, 4),
    Size = UDim2.new(1, -20, 1, -8),
    Font = Enum.Font.GothamBold,
    Text = "AUTO AIM [DELTA]",
    TextColor3 = COLORS.Text,
    TextSize = 14,
    TextXAlignment = Enum.TextXAlignment.Left,
}, header)

-- STATUS TEXT
local status = make("TextLabel", {
    BackgroundTransparency = 1,
    Position = UDim2.fromOffset(10, 45),
    Size = UDim2.new(1, -20, 0, 18),
    Font = Enum.Font.GothamSemibold,
    Text = "STATUS: OFFLINE",
    TextColor3 = COLORS.Muted,
    TextSize = 11,
    TextXAlignment = Enum.TextXAlignment.Left,
}, panel)

-- TARGET INFO
local targetLabel = make("TextLabel", {
    BackgroundTransparency = 1,
    Position = UDim2.fromOffset(10, 68),
    Size = UDim2.new(1, -20, 0, 18),
    Font = Enum.Font.Gotham,
    Text = "TARGET: SCANNING...",
    TextColor3 = COLORS.Muted,
    TextSize = 11,
    TextXAlignment = Enum.TextXAlignment.Left,
}, panel)

-- CROSSHAIR
local crosshair = make("Frame", {
    AnchorPoint = Vector2.new(0.5, 0.5),
    Size = UDim2.fromOffset(20, 20),
    Position = UDim2.fromScale(0.5, 0.5),
    BackgroundColor3 = COLORS.Purple,
    BackgroundTransparency = 0.5,
    BorderSizePixel = 0,
    ZIndex = 10,
}, gui)
make("UICorner", { CornerRadius = UDim.new(0, 10) }, crosshair)
make("Frame", {
    AnchorPoint = Vector2.new(0.5, 0.5),
    Size = UDim2.fromOffset(4, 4),
    Position = UDim2.fromScale(0.5, 0.5),
    BackgroundColor3 = COLORS.Pink,
    BorderSizePixel = 0,
    ZIndex = 11,
}, crosshair)

-- TOGGLE BUTTON (The Main Button)
local btnToggle = make("TextButton", {
    Position = UDim2.fromOffset(10, 95),
    Size = UDim2.fromOffset(260, 40),
    BackgroundColor3 = COLORS.Panel,
    BorderSizePixel = 0,
    AutoButtonColor = false,
    Text = "",
}, panel)
make("UICorner", { CornerRadius = UDim.new(0, 8) }, btnToggle)
make("UIStroke", { Color = COLORS.Purple, Thickness = 1 }, btnToggle)

make("TextLabel", {
    BackgroundTransparency = 1,
    Size = UDim2.fromScale(1, 1),
    Font = Enum.Font.GothamBold,
    Text = "ENABLE AUTO AIM",
    TextColor3 = COLORS.Text,
    TextSize = 14,
    TextXAlignment = Enum.TextXAlignment.Center,
    TextYAlignment = Enum.TextYAlignment.Center,
}, btnToggle)

-- CLOSE BUTTON
local btnClose = make("TextButton", {
    Position = UDim2.fromScale(1, 0),
    AnchorPoint = Vector2.new(1, 0),
    Size = UDim2.fromOffset(36, 36),
    BackgroundColor3 = COLORS.Panel,
    BorderSizePixel = 0,
    Text = "",
}, panel)
make("UICorner", { CornerRadius = UDim.new(0, 8) }, btnClose)
make("TextLabel", {
    BackgroundTransparency = 1,
    Size = UDim2.fromScale(1, 1),
    Font = Enum.Font.GothamBold,
    Text = "✕",
    TextColor3 = COLORS.Red,
    TextSize = 18,
    TextXAlignment = Enum.TextXAlignment.Center,
    TextYAlignment = Enum.TextYAlignment.Center,
}, btnClose)

-- --- LOGIC ---

local function getTarget()
    local bestPart = nil
    local bestDist = math.huge
    
    local folder = Workspace:FindFirstChild(CONFIG.TargetFolderName)
    local candidates = {}
    
    if folder then
        for _, child in ipairs(folder:GetChildren()) do
            if child:IsA("Model") then table.insert(candidates, child) end
        end
    else
        -- Fallback: Scan all NPCs
        for _, child in ipairs(Workspace:GetChildren()) do
            if child:IsA("Model") and child:FindFirstChild("Humanoid") and child ~= LocalPlayer.Character then
                table.insert(candidates, child)
            end
        end
    end

    for _, model in ipairs(candidates) do
        local root = model:FindFirstChild(CONFIG.AimPartName) or model:FindFirstChild("HumanoidRootPart")
        if root then
            local screenPos, onScreen = Camera:WorldToViewportPoint(root.Position)
            if onScreen then
                local center = Vector2.new(Camera.ViewportSize.X / 2, Camera.ViewportSize.Y / 2)
                local dist = (center - Vector2.new(screenPos.X, screenPos.Y)).Magnitude
                
                if dist < CONFIG.FOVRadius then
                    local depth = (Camera.CFrame.Position - root.Position).Magnitude
                    if depth < CONFIG.MaxTargetDistance and depth < bestDist then
                        bestDist = depth
                        bestPart = root
                    end
                end
            end
        end
    end
    return bestPart
end

local function updateUI()
    if enabled then
        status.Text = "STATUS: ONLINE"
        status.TextColor3 = COLORS.Green
        btnToggle.Text = "DISABLE AUTO AIM"
        btnToggle.BackgroundColor3 = Color3.fromRGB(40, 25, 60) -- Slight highlight
    else
        status.Text = "STATUS: OFFLINE"
        status.TextColor3 = COLORS.Muted
        btnToggle.Text = "ENABLE AUTO AIM"
        btnToggle.BackgroundColor3 = COLORS.Panel
    end
end

btnToggle.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
        enabled = not enabled
        updateUI()
    end
end)

btnClose.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
        panelVisible = not panelVisible
        panel.Visible = panelVisible
    end
end)

-- RENDER LOOP
RunService.RenderStepped:Connect(function()
    if not enabled or not panelVisible then 
        crosshair.BackgroundColor3 = COLORS.Purple
        crosshair.BackgroundTransparency = 0.5
        return 
    end

    local part = getTarget()
    
    if part then
        currentTarget = part
        targetLabel.Text = "TARGET: LOCKED"
        targetLabel.TextColor3 = COLORS.Pink
        
        local screenPos, onScreen = Camera:WorldToViewportPoint(part.Position)
        if onScreen then
            crosshair.Position = UDim2.fromOffset(screenPos.X, screenPos.Y)
            crosshair.BackgroundColor3 = COLORS.Pink
            
            -- Smooth Camera Look
            local targetCFrame = CFrame.new(Camera.CFrame.Position, part.Position)
            Camera.CFrame = Camera.CFrame:Lerp(targetCFrame, CONFIG.Smoothness)
        end
    else
        currentTarget = nil
        targetLabel.Text = "TARGET: SCANNING..."
        targetLabel.TextColor3 = COLORS.Muted
        
        -- Return crosshair to center
        local cx, cy = crosshair.Position.X.Offset, crosshair.Position.Y.Offset
        local centerX, centerY = Camera.ViewportSize.X/2, Camera.ViewportSize.Y/2
        
        -- Simple lerp back to center
        crosshair.Position = UDim2.fromOffset(
            cx + (centerX - cx) * 0.2,
            cy + (centerY - cy) * 0.2
        )
        crosshair.BackgroundColor3 = COLORS.Purple
    end
end)

-- Initial Update
updateUI()
