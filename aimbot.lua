-- Aimbot Configuration
local Config = {
    Key = Enum.KeyCode.F,       -- Keyboard toggle key (F)
    FOVRadius = 150,            -- Size of the circle in pixels
    LockDistance = 200,         -- Max distance to lock on (studs)
    Smoothness = 0.15,          -- Lower = smoother, Higher = faster (0.1 to 1.0)
    TeamCheck = true,           -- If true, ignores teammates
    DrawFOV = true              -- Draws the circle
}

-- Variables
local Players = game:GetService("Players")
local LocalPlayer = Players.LocalPlayer
local Camera = workspace.CurrentCamera
local UIS = game:GetService("UserInputService")
local RunService = game:GetService("RunService")

local IsEnabled = false
local TargetPart = nil
local ScreenGui = nil
local CircleFrame = nil
local ToggleButton = nil
local StatusLabel = nil

-- Create the FOV Circle UI
local function createFOVCircle()
    local gui = Instance.new("ScreenGui")
    gui.Name = "AimbotGUI"
    gui.ResetOnSpawn = false
    gui.ZIndexBehavior = ZIndexBehavior.Sibling
    
    -- The FOV Circle
    local circle = Instance.new("Frame")
    circle.Name = "FOVCircle"
    circle.Size = UDim2.new(0, Config.FOVRadius * 2, 0, Config.FOVRadius * 2)
    circle.Position = UDim2.new(0.5, -Config.FOVRadius, 0.5, -Config.FOVRadius)
    circle.BackgroundColor3 = Color3.fromRGB(255, 0, 0)
    circle.BackgroundTransparency = 0.8
    circle.BorderSizePixel = 2
    circle.BorderColor3 = Color3.fromRGB(255, 255, 255)
    circle.Parent = gui
    
    -- Crosshair
    local crosshair = Instance.new("Frame")
    crosshair.Name = "Crosshair"
    crosshair.Size = UDim2.new(0, 4, 0, 4)
    crosshair.Position = UDim2.new(0.5, -2, 0.5, -2)
    crosshair.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
    crosshair.BorderSizePixel = 0
    crosshair.Parent = gui
    
    gui.Parent = Players.LocalPlayer.PlayerGui
    return gui, circle
end

-- Create Mobile Toggle Button
local function createToggleButton()
    local btn = Instance.new("TextButton")
    btn.Name = "AimbotToggle"
    btn.Size = UDim2.new(0, 120, 0, 40)
    btn.Position = UDim2.new(0.02, 0, 0.02, 0) -- Top Left
    btn.BackgroundColor3 = Color3.fromRGB(50, 50, 50)
    btn.Text = "AIMBOT: OFF"
    btn.TextColor3 = Color3.fromRGB(255, 255, 255)
    btn.TextSize = 18
    btn.Font = Enum.Font.SourceSansBold
    btn.BorderSizePixel = 2
    btn.BorderColor3 = Color3.fromRGB(255, 255, 255)
    
    -- Dragging functionality
    local dragging = false
    local dragStart = nil
    local startPos = nil
    
    btn.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
            dragging = true
            dragStart = input.Position
            startPos = btn.Position
        end
    end)
    
    btn.InputChanged:Connect(function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseMovement) then
            local delta = input.Position - dragStart
            btn.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
        end
    end)
    
    btn.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
            dragging = false
        end
    end)
    
    -- Click to toggle
    btn.MouseButton1Click:Connect(function()
        toggleAimbot()
    end)
    
    -- Also allow touch click for mobile
    btn.TouchTap:Connect(function()
        toggleAimbot()
    end)
    
    btn.Parent = ScreenGui
    return btn
end

-- Create Status Indicator
local function createStatusLabel()
    local label = Instance.new("TextLabel")
    label.Name = "StatusIndicator"
    label.Size = UDim2.new(0, 150, 0, 30)
    label.Position = UDim2.new(0.95, -160, 0.02, 0) -- Top Right
    label.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
    label.Text = "AIMBOT: OFF"
    label.TextColor3 = Color3.fromRGB(200, 200, 200)
    label.TextSize = 16
    label.Font = Enum.Font.SourceSansBold
    label.BorderSizePixel = 1
    label.BorderColor3 = Color3.fromRGB(100, 100, 100)
    label.TextStrokeTransparency = 0.5
    
    label.Parent = ScreenGui
    return label
end

local function toggleAimbot()
    IsEnabled = not IsEnabled
    
    -- Update Button Text
    if ToggleButton then
        ToggleButton.Text = "AIMBOT: " .. (IsEnabled and "ON" or "OFF")
        ToggleButton.BackgroundColor3 = IsEnabled and Color3.fromRGB(0, 200, 0) or Color3.fromRGB(50, 50, 50)
    end
    
    -- Update Status Label
    if StatusLabel then
        StatusLabel.Text = "AIMBOT: " .. (IsEnabled and "ON" or "OFF")
        StatusLabel.TextColor3 = IsEnabled and Color3.fromRGB(0, 255, 0) or Color3.fromRGB(200, 200, 200)
    end
    
    print("Aimbot " .. (IsEnabled and "ON" or "OFF"))
end

ScreenGui, CircleFrame = createFOVCircle()
ToggleButton = createToggleButton()
StatusLabel = createStatusLabel()

-- Get Humanoid from Character
local function getHumanoid(char)
    if char and char:FindFirstChildOfClass("Humanoid") then
        return char:FindFirstChildOfClass("Humanoid")
    end
    return nil
end

-- Main Loop
RunService.RenderStepped:Connect(function()
    if not IsEnabled then
        CircleFrame.Visible = false
        return
    end
    
    CircleFrame.Visible = Config.DrawFOV
    
    local bestTarget = nil
    local bestScore = math.huge
    local cameraCFrame = Camera.CFrame
    
    -- Iterate through all players
    for _, player in ipairs(Players:GetPlayers()) do
        if player ~= LocalPlayer then
            local char = player.Character
            if char and char:FindFirstChild("Head") then
                local head = char.Head
                
                -- Calculate distance
                local distance = (cameraCFrame.p - head.Position).Magnitude
                
                if distance <= Config.LockDistance then
                    -- Project head position to screen space
                    local pos, onScreen = Camera:WorldToViewportPoint(head.Position)
                    
                    if onScreen then
                        -- Calculate distance from center of screen
                        local center = Vector2new(Camera.ViewportSize.X / 2, Camera.ViewportSize.Y / 2)
                        local distFromCenter = (Vector2new(pos.X, pos.Y) - center).Magnitude
                        
                        if distFromCenter < Config.FOVRadius then
                            -- Prioritize closer targets or those more centered
                            if distFromCenter < bestScore then
                                bestScore = distFromCenter
                                bestTarget = head
                            end
                        end
                    end
                end
            end
        end
    end
    
    -- Lock onto target
    if bestTarget then
        TargetPart = bestTarget
        -- Move camera to look at target
        local targetPos = bestTarget.Position
        local currentLook = Camera.CFrame.LookVector
        local targetLook = (targetPos - Camera.CFrame.Position).Unit
        
        -- Simple lerp for rotation
        local newLook = currentLook:Lerp(targetLook, Config.Smoothness)
        Camera.CFrame = CFrame.new(Camera.CFrame.Position, Camera.CFrame.Position + newLook)
        
        -- Visual feedback: Change circle color when locked
        CircleFrame.BackgroundColor3 = Color3.fromRGB(0, 255, 0) -- Green
    else
        TargetPart = nil
        CircleFrame.BackgroundColor3 = Color3.fromRGB(255, 0, 0) -- Red
    end
end)

-- Keyboard Toggle (for PC users who might use this script too)
UIS.InputBegan:Connect(function(input, gameProcessed)
    if input.KeyCode == Config.Key and not gameProcessed then
        toggleAimbot()
    end
end)
