
--[[
    LINUSWARE FOV CONTROL PANEL v1.0
    Linux / Sober
    Theme: Black / Purple / Neon Pink

    Uses verified Drawing API and mouse polling.
    No standard Roblox GUI properties required.
]]

local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local RunService = game:GetService("RunService")

local Settings = {
    FOVSize = 150,
    Thickness = 2,
    R = 255,
    G = 50,
    B = 200,
    Enabled = true,
    Visible = true
}

local objects = {}
local connections = {}
local dragging = false
local dragOffset = Vector2.new(0, 0)
local mouseWasDown = false
local alive = true

local panelPosition = Vector2.new(30, 80)
local panelSize = Vector2.new(260, 260)

local function track(object)
    table.insert(objects, object)
    return object
end

local function makeSquare(position, size, color, filled)
    local obj = track(Drawing.new("Square"))
    obj.Position = position
    obj.Size = size
    obj.Color = color
    obj.Filled = filled
    obj.Visible = true
    return obj
end

local function makeText(value, position, size, color)
    local obj = track(Drawing.new("Text"))
    obj.Text = value
    obj.Position = position
    obj.Size = size
    obj.Color = color
    obj.Visible = true
    return obj
end

local purple = Color3.fromRGB(125, 45, 210)
local pink = Color3.fromRGB(255, 45, 190)
local white = Color3.fromRGB(245, 245, 250)
local gray = Color3.fromRGB(150, 145, 165)
local black = Color3.fromRGB(15, 12, 22)

-- FOV circle
local circle = track(Drawing.new("Circle"))
circle.NumSides = 64
circle.Filled = false
circle.Visible = true

-- Panel
local background = makeSquare(
    panelPosition,
    panelSize,
    black,
    true
)

local border = makeSquare(
    panelPosition - Vector2.new(2, 2),
    panelSize + Vector2.new(4, 4),
    purple,
    false
)

local header = makeSquare(
    panelPosition,
    Vector2.new(panelSize.X, 35),
    purple,
    true
)

local title = makeText(
    "LINUSWARE | FOV CONTROL",
    panelPosition + Vector2.new(10, 10),
    16,
    white
)

local status = makeText(
    "FOV: ON",
    panelPosition + Vector2.new(15, 50),
    14,
    pink
)

local sizeLabel = makeText(
    "FOV SIZE: 150",
    panelPosition + Vector2.new(15, 85),
    14,
    white
)

local thicknessLabel = makeText(
    "THICKNESS: 2",
    panelPosition + Vector2.new(15, 125),
    14,
    white
)

local colorLabel = makeText(
    "COLOR: NEON PINK",
    panelPosition + Vector2.new(15, 165),
    14,
    white
)

local toggleButton = makeSquare(
    panelPosition + Vector2.new(15, 200),
    Vector2.new(105, 35),
    purple,
    true
)

local toggleText = makeText(
    "TOGGLE FOV",
    panelPosition + Vector2.new(25, 210),
    14,
    white
)

local sizeMinus = makeSquare(
    panelPosition + Vector2.new(165, 80),
    Vector2.new(25, 25),
    purple,
    true
)

local sizePlus = makeSquare(
    panelPosition + Vector2.new(205, 80),
    Vector2.new(25, 25),
    purple,
    true
)

local minusText = makeText(
    "-",
    panelPosition + Vector2.new(173, 82),
    18,
    white
)

local plusText = makeText(
    "+",
    panelPosition + Vector2.new(213, 82),
    18,
    white
)

local thickMinus = makeSquare(
    panelPosition + Vector2.new(165, 120),
    Vector2.new(25, 25),
    purple,
    true
)

local thickPlus = makeSquare(
    panelPosition + Vector2.new(205, 120),
    Vector2.new(25, 25),
    purple,
    true
)

local thickMinusText = makeText(
    "-",
    panelPosition + Vector2.new(173, 122),
    18,
    white
)

local thickPlusText = makeText(
    "+",
    panelPosition + Vector2.new(213, 122),
    18,
    white
)

local function inside(point, position, size)
    return point.X >= position.X
        and point.X <= position.X + size.X
        and point.Y >= position.Y
        and point.Y <= position.Y + size.Y
end

local function update()
    local viewport = workspace.CurrentCamera.ViewportSize

    circle.Position = Vector2.new(
        viewport.X / 2,
        viewport.Y / 2
    )

    circle.Radius = Settings.FOVSize
    circle.Thickness = Settings.Thickness
    circle.Color = Color3.fromRGB(
        Settings.R,
        Settings.G,
        Settings.B
    )

    circle.Visible = Settings.Visible

    status.Text = Settings.Visible and "FOV: ON" or "FOV: OFF"
    sizeLabel.Text = "FOV SIZE: " .. Settings.FOVSize
    thicknessLabel.Text = "THICKNESS: " .. Settings.Thickness

    toggleButton.Color = Settings.Visible and purple
        or Color3.fromRGB(70, 40, 70)
end

local function movePanel(delta)
    panelPosition = panelPosition + delta

    background.Position = panelPosition
    border.Position = panelPosition - Vector2.new(2, 2)
    header.Position = panelPosition

    title.Position = panelPosition + Vector2.new(10, 10)
    status.Position = panelPosition + Vector2.new(15, 50)
    sizeLabel.Position = panelPosition + Vector2.new(15, 85)
    thicknessLabel.Position = panelPosition + Vector2.new(15, 125)
    colorLabel.Position = panelPosition + Vector2.new(15, 165)

    toggleButton.Position = panelPosition + Vector2.new(15, 200)
    toggleText.Position = panelPosition + Vector2.new(25, 210)

    sizeMinus.Position = panelPosition + Vector2.new(165, 80)
    sizePlus.Position = panelPosition + Vector2.new(205, 80)
    minusText.Position = panelPosition + Vector2.new(173, 82)
    plusText.Position = panelPosition + Vector2.new(213, 82)

    thickMinus.Position = panelPosition + Vector2.new(165, 120)
    thickPlus.Position = panelPosition + Vector2.new(205, 120)
    thickMinusText.Position = panelPosition + Vector2.new(173, 122)
    thickPlusText.Position = panelPosition + Vector2.new(213, 122)
end

local function destroy()
    if not alive then return end
    alive = false

    for _, connection in ipairs(connections) do
        pcall(function()
            connection:Disconnect()
        end)
    end

    for _, object in ipairs(objects) do
        pcall(function()
            object:Remove()
        end)
    end

    print("LinusWare FOV Control unloaded.")
end

local function click(point)
    if inside(
        point,
        panelPosition + Vector2.new(15, 200),
        Vector2.new(105, 35)
    ) then
        Settings.Visible = not Settings.Visible

    elseif inside(
        point,
        panelPosition + Vector2.new(165, 80),
        Vector2.new(25, 25)
    ) then
        Settings.FOVSize = math.max(20, Settings.FOVSize - 10)

    elseif inside(
        point,
        panelPosition + Vector2.new(205, 80),
        Vector2.new(25, 25)
    ) then
        Settings.FOVSize = math.min(500, Settings.FOVSize + 10)

    elseif inside(
        point,
        panelPosition + Vector2.new(165, 120),
        Vector2.new(25, 25)
    ) then
        Settings.Thickness = math.max(1, Settings.Thickness - 1)

    elseif inside(
        point,
        panelPosition + Vector2.new(205, 120),
        Vector2.new(25, 25)
    ) then
        Settings.Thickness = math.min(10, Settings.Thickness + 1)
    end

    update()
end

connections[#connections + 1] = RunService.RenderStepped:Connect(function()
    if not alive then return end

    local pressed = UIS:IsMouseButtonPressed(
        Enum.UserInputType.MouseButton1
    )

    local mouse = UIS:GetMouseLocation()

    if pressed and not mouseWasDown then
        if inside(
            mouse,
            panelPosition,
            Vector2.new(panelSize.X, 35)
        ) then
            dragging = true
            dragOffset = mouse - panelPosition
        else
            click(mouse)
        end
    end

    if pressed and dragging then
        movePanel(mouse - dragOffset - panelPosition)
    end

    if not pressed then
        dragging = false
    end

    mouseWasDown = pressed
end)

update()

print("LinusWare FOV Control loaded.")
print("Drag the title bar to move the panel.")
print("Use the controls to adjust FOV.")
