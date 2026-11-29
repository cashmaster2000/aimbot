-- Blox Fruits Manual Aimbot Configuration
local Config = {
    Key = Enum.KeyCode.F,       -- Toggle Key (F)
    FOVRadius = 120,            -- Size of the circle (smaller = more precise)
    LockDistance = 200,         -- Max distance to lock (studs)
    Smoothness = 0.2,           -- How fast the camera snaps (0.1 - 1.0)
    TeamCheck = true,           -- If true, ignores teammates
    TargetPart = "Head"         -- "Head" or "Torso" (Head is more accurate for hits)
}

-- Services
local Players = game:GetService("Players")
local LocalPlayer = Players.LocalPlayer
local Camera = workspace.CurrentCamera
local UIS = game:GetService("UserInputService")
local RunService = game:GetService("RunService")

-- State
local IsEnabled = false
local TargetPart = nil

-- Create UI
local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "BloxAimbotUI"
ScreenGui.ResetOnSpawn = false
ScreenGui.ZIndexBehavior = ZIndexBehavior.Sibling

local Circle = Instance.new("Frame")
Circle.Name = "FOVCircle"
Circle.Size = UDim2.new(0, Config.FOVRadius * 2, 0, Config.FOVRadius * 2)
Circle.Position = UDim2.new(0.5, -Config.FOVRadius, 0.5, -Config.FOVRadius)
Circle.BackgroundColor3 = Color3.fromRGB(255, 0, 0)
Circle.BackgroundTransparency = 0.7
Circle.BorderSizePixel = 2
Circle.BorderColor3 = Color3.fromRGB(255, 255, 255)
Circle.Parent = ScreenGui

local Crosshair = Instance.new("Frame")
Crosshair.Name = "Crosshair"
Crosshair.Size = UDim2.new(0, 4, 0, 4)
Crosshair.Position = UDim2.new(0.5, -2, 0.5, -2)
Crosshair.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
Crosshair.BorderSizePixel = 0
Crosshair.Parent = ScreenGui

ScreenGui.Parent = LocalPlayer.PlayerGui

-- Helper: Get Humanoid from Character
local function getHumanoid(char)
    if char and char:FindFirstChildOfClass("Humanoid") then
        return char:FindFirstChildOfClass("Humanoid")
    end
    return nil
end

-- Helper: Check if target is valid
local function isValidTarget(player, targetChar)
    if not player or player == LocalPlayer then return false end
    if not targetChar then return false end
    
    local humanoid = getHumanoid(targetChar)
    if not humanoid or humanoid.Health <= 0 then return false end
    
    -- Team Check
    if Config.TeamCheck then
        local myTeam = LocalPlayer.Team
        local theirTeam = player.Team
        if myTeam and theirTeam and myTeam == theirTeam then
            return false
        end
    end
    
    return true
end

-- Main Loop
RunService.RenderStepped:Connect(function()
    if not IsEnabled then
        Circle.Visible = false
        return
    end
    
    Circle.Visible = true
    
    local bestTarget = nil
    local bestScore = math.huge
    local cameraCFrame = Camera.CFrame
    
    -- Iterate through players
    for _, player in ipairs(Players:GetPlayers()) do
        if player ~= LocalPlayer then
            local char = player.Character
            if char then
                -- Determine which part to lock onto
                local targetPartName = Config.TargetPart
                local targetPart = char:FindFirstChild(targetPartName)
                
                -- Fallback to Head if the specified part isn't found
                if not targetPart then
                    targetPart = char:FindFirstChild("Head")
                end
                
                if not targetPart then continue end
                
                -- Distance Check
                local distance = (cameraCFrame.p - targetPart.Position).Magnitude
                
                if distance <= Config.LockDistance then
                    -- Project to screen
                    local pos, onScreen = Camera:WorldToViewportPoint(targetPart.Position)
                    
                    if onScreen then
                        local center = Vector2new(Camera.ViewportSize.X / 2, Camera.ViewportSize.Y / 2)
                        local distFromCenter = (Vector2new(pos.X, pos.Y) - center).Magnitude
                        
                        if distFromCenter < Config.FOVRadius then
                            -- Prioritize closest to center
                            if distFromCenter < bestScore then
                                bestScore = distFromCenter
                                bestTarget = targetPart
                            end
                        end
                    end
                end
            end
        end
    end
    
    -- Apply Aim
    if bestTarget then
        TargetPart = bestTarget
        
        -- Move Camera to look at the target part
        local targetPos = bestTarget.Position
        local currentLook = Camera.CFrame.LookVector
        local targetLook = (targetPos - Camera.CFrame.Position).Unit
        
        local newLook = currentLook:Lerp(targetLook, Config.Smoothness)
        Camera.CFrame = CFrame.new(Camera.CFrame.Position, Camera.CFrame.Position + newLook)
        
        -- Visual Feedback
        Circle.BackgroundColor3 = Color3.fromRGB(0, 255, 0) -- Green when locked
    else
        TargetPart = nil
        Circle.BackgroundColor3 = Color3.fromRGB(255, 0, 0) -- Red when searching
    end
end)

-- Toggle Key
UIS.InputBegan:Connect(function(input, gameProcessed)
    if input.KeyCode == Config.Key and not gameProcessed then
        IsEnabled = not IsEnabled
        if IsEnabled then
            print("Manual Aimbot ON")
        else
            print("Manual Aimbot OFF")
        end
    end
end)
