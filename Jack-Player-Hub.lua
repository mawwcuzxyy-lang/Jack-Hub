
--!strict
-- JACK PLAYER HUB v3.1
-- Dark Compact Edition
-- Player Search / Outfit Inspector
-- Training Aim: NPC dummies only

local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local RunService = game:GetService("RunService")

local LocalPlayer = Players.LocalPlayer

-- CONFIGURATION
local CONFIG = {
    Accent = Color3.fromRGB(190, 35, 55),
    Background = Color3.fromRGB(17, 17, 23),
    Panel = Color3.fromRGB(27, 27, 36),
    Text = Color3.fromRGB(240, 240, 245),
    Muted = Color3.fromRGB(145, 145, 160),
}

local selectedPlayer: Player? = nil
local aimEnabled = false
local aimPart = "Head"
local aimConnection: RBXScriptConnection? = nil

-- GUI ROOT / DUPLICATE PROTECTION
local playerGui = LocalPlayer:WaitForChild("PlayerGui")

local previousGui = playerGui:FindFirstChild("JackPlayerHub")
if previousGui then
    previousGui:Destroy()
end

local inputChangedConnection: RBXScriptConnection? = nil
local inputEndedConnection: RBXScriptConnection? = nil

local gui = Instance.new("ScreenGui")
gui.Name = "JackPlayerHub"
gui.ResetOnSpawn = false
gui.DisplayOrder = 999
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

local root = Instance.new("Frame")
root.Name = "Main"
root.Size = UDim2.fromOffset(310, 390)
root.Position = UDim2.new(0.5, -155, 0.5, -195)
root.BackgroundColor3 = CONFIG.Background
root.BorderSizePixel = 0
root.Visible = false
root.Parent = gui

local function corner(object: Instance, radius: number)
    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, radius)
    c.Parent = object
end

corner(root, 12)

local function makeLabel(parent, text, size, pos)
    local label = Instance.new("TextLabel")
    label.Size = size
    label.Position = pos
    label.BackgroundTransparency = 1
    label.Text = text
    label.TextColor3 = CONFIG.Text
    label.Font = Enum.Font.Gotham
    label.TextSize = 12
    label.TextWrapped = true
    label.Parent = parent
    return label
end

local function makeButton(parent, text, size, pos)
    local button = Instance.new("TextButton")
    button.Size = size
    button.Position = pos
    button.BackgroundColor3 = CONFIG.Panel
    button.TextColor3 = CONFIG.Text
    button.Text = text
    button.Font = Enum.Font.GothamBold
    button.TextSize = 11
    button.AutoButtonColor = true
    button.Parent = parent
    corner(button, 7)
    return button
end

-- HEADER
local header = Instance.new("Frame")
header.Size = UDim2.new(1, 0, 0, 43)
header.BackgroundColor3 = Color3.fromRGB(31, 20, 27)
header.BorderSizePixel = 0
header.Parent = root
corner(header, 12)

makeLabel(
    header,
    "JACK PLAYER HUB  /  v3.1",
    UDim2.new(1, -55, 1, 0),
    UDim2.fromOffset(12, 0)
).Font = Enum.Font.GothamBold

local close = makeButton(
    header,
    "X",
    UDim2.fromOffset(30, 27),
    UDim2.new(1, -37, 0, 8)
)

-- TABS
local tabs = Instance.new("Frame")
tabs.Size = UDim2.new(1, -20, 0, 34)
tabs.Position = UDim2.fromOffset(10, 52)
tabs.BackgroundTransparency = 1
tabs.Parent = root

local searchTab = makeButton(
    tabs,
    "PLAYERS",
    UDim2.new(0.32, -3, 1, 0),
    UDim2.fromScale(0, 0)
)

local outfitTab = makeButton(
    tabs,
    "OUTFIT",
    UDim2.new(0.32, -3, 1, 0),
    UDim2.new(0.34, 0, 0, 0)
)

local aimTab = makeButton(
    tabs,
    "TRAINING",
    UDim2.new(0.32, -3, 1, 0),
    UDim2.new(0.68, 0, 0, 0)
)

-- CONTENT
local content = Instance.new("Frame")
content.Size = UDim2.new(1, -20, 1, -105)
content.Position = UDim2.fromOffset(10, 95)
content.BackgroundTransparency = 1
content.Parent = root

local function clearContent()
    for _, child in ipairs(content:GetChildren()) do
        child:Destroy()
    end
end

local function makeInput(parent, placeholder, y)
    local input = Instance.new("TextBox")
    input.Size = UDim2.new(1, 0, 0, 34)
    input.Position = UDim2.fromOffset(0, y)
    input.BackgroundColor3 = CONFIG.Panel
    input.TextColor3 = CONFIG.Text
    input.PlaceholderColor3 = CONFIG.Muted
    input.PlaceholderText = placeholder
    input.Text = ""
    input.ClearTextOnFocus = false
    input.Font = Enum.Font.Gotham
    input.TextSize = 12
    input.Parent = parent
    corner(input, 7)
    return input
end

-- PLAYER SEARCH
local function showSearch()
    clearContent()

    makeLabel(
        content,
        "SEARCH PLAYERS IN CURRENT SERVER",
        UDim2.new(1, 0, 0, 22),
        UDim2.fromOffset(0, 0)
    )

    local input = makeInput(content, "Username / DisplayName", 28)

    local result = Instance.new("ScrollingFrame")
    result.Size = UDim2.new(1, 0, 1, -75)
    result.Position = UDim2.fromOffset(0, 70)
    result.BackgroundColor3 = CONFIG.Panel
    result.BorderSizePixel = 0
    result.ScrollBarThickness = 3
    result.CanvasSize = UDim2.new()
    result.Parent = content
    corner(result, 7)

    local layout = Instance.new("UIListLayout")
    layout.Padding = UDim.new(0, 4)
    layout.Parent = result

    local function refresh()
        for _, child in ipairs(result:GetChildren()) do
            if child:IsA("TextButton") then
                child:Destroy()
            end
        end

        local query = string.lower(input.Text)

        for _, player in ipairs(Players:GetPlayers()) do
            if player == LocalPlayer then
                continue
            end

            local name = string.lower(player.Name)
            local display = string.lower(player.DisplayName)

            if query == ""
                or name:find(query, 1, true)
                or display:find(query, 1, true) then

                local button = makeButton(
                    result,
                    player.DisplayName .. "  @" .. player.Name,
                    UDim2.new(1, -8, 0, 34),
                    UDim2.new()
                )

                button.Activated:Connect(function()
                    selectedPlayer = player
                    showSearch()
                end)
            end
        end

        task.defer(function()
            if result.Parent then
                result.CanvasSize = UDim2.fromOffset(
                    0,
                    layout.AbsoluteContentSize.Y + 5
                )
            end
        end)
    end

    input:GetPropertyChangedSignal("Text"):Connect(refresh)
    refresh()

    if selectedPlayer and selectedPlayer.Parent == Players then
        makeLabel(
            content,
            "Selected: " .. selectedPlayer.Name,
            UDim2.new(1, 0, 0, 20),
            UDim2.fromOffset(0, content.AbsoluteSize.Y - 22)
        )
    end
end

-- OUTFIT INSPECTOR
local function showOutfit()
    clearContent()

    makeLabel(
        content,
        "OUTFIT INSPECTOR",
        UDim2.new(1, 0, 0, 22),
        UDim2.fromOffset(0, 0)
    )

    local input = makeInput(content, "Enter username", 28)

    local inspect = makeButton(
        content,
        "INSPECT SELECTED PLAYER",
        UDim2.new(1, 0, 0, 34),
        UDim2.fromOffset(0, 70)
    )

    local output = Instance.new("ScrollingFrame")
    output.Size = UDim2.new(1, 0, 1, -115)
    output.Position = UDim2.fromOffset(0, 112)
    output.BackgroundColor3 = CONFIG.Panel
    output.BorderSizePixel = 0
    output.ScrollBarThickness = 3
    output.CanvasSize = UDim2.new()
    output.Parent = content
    corner(output, 7)

    local layout = Instance.new("UIListLayout")
    layout.Padding = UDim.new(0, 5)
    layout.Parent = output

    inspect.Activated:Connect(function()
        for _, child in ipairs(output:GetChildren()) do
            if child:IsA("TextLabel") then
                child:Destroy()
            end
        end

        local query = string.lower(input.Text)
        local target: Player? = nil

        for _, player in ipairs(Players:GetPlayers()) do
            if string.lower(player.Name) == query
                or string.lower(player.DisplayName) == query then
                target = player
                break
            end
        end

        if not target then
            local label = makeLabel(
                output,
                "Player not found in this server.",
                UDim2.new(1, -10, 0, 30),
                UDim2.fromOffset(5, 0)
            )
            label.TextColor3 = CONFIG.Muted
            return
        end

        local character = target.Character
        local humanoid = character
            and character:FindFirstChildOfClass("Humanoid")

        if not humanoid then
            makeLabel(
                output,
                "Character unavailable.",
                UDim2.new(1, -10, 0, 30),
                UDim2.fromOffset(5, 0)
            )
            return
        end

        local success, description = pcall(function()
            return humanoid:GetAppliedDescription()
        end)

        if not success or not description then
            makeLabel(
                output,
                "Could not read outfit.",
                UDim2.new(1, -10, 0, 30),
                UDim2.fromOffset(5, 0)
            )
            return
        end

        local items = {
            "Shirt ID: " .. description.Shirt,
            "Pants ID: " .. description.Pants,
            "Graphic T-Shirt ID: " .. description.GraphicTShirt,
            "Face ID: " .. description.Face,
            "Head ID: " .. description.Head,
            "Torso ID: " .. description.Torso,
            "Left Arm ID: " .. description.LeftArm,
            "Right Arm ID: " .. description.RightArm,
            "Left Leg ID: " .. description.LeftLeg,
            "Right Leg ID: " .. description.RightLeg,
        }

        for _, item in ipairs(description:GetAccessories(true)) do
            table.insert(
                items,
                "Accessory: " .. tostring(item.AssetId)
            )
        end

        for index, itemText in ipairs(items) do
            makeLabel(
                output,
                itemText,
                UDim2.new(1, -10, 0, 26),
                UDim2.fromOffset(5, (index - 1) * 29)
            )
        end

        output.CanvasSize = UDim2.fromOffset(0, #items * 29)
    end)
end

-- TRAINING AIM: NPC ONLY
local function stopAim()
    aimEnabled = false

    if aimConnection then
        aimConnection:Disconnect()
        aimConnection = nil
    end
end

local function showTraining()
    clearContent()
    stopAim()

    makeLabel(
        content,
        "TRAINING AIM ASSIST",
        UDim2.new(1, 0, 0, 25),
        UDim2.fromOffset(0, 0)
    )

    makeLabel(
        content,
        "NPC targets inside workspace.TrainingDummies only.",
        UDim2.new(1, 0, 0, 35),
        UDim2.fromOffset(0, 27)
    ).TextColor3 = CONFIG.Muted

    local targetButton = makeButton(
        content,
        "TARGET PART: HEAD",
        UDim2.new(1, 0, 0, 34),
        UDim2.fromOffset(0, 72)
    )

    targetButton.Activated:Connect(function()
        aimPart = aimPart == "Head"
            and "HumanoidRootPart"
            or "Head"

        targetButton.Text = "TARGET PART: " .. string.upper(aimPart)
    end)

    local toggle = makeButton(
        content,
        "ENABLE TRAINING AIM",
        UDim2.new(1, 0, 0, 36),
        UDim2.fromOffset(0, 116)
    )

    local status = makeLabel(
        content,
        "STATUS: OFF",
        UDim2.new(1, 0, 0, 25),
        UDim2.fromOffset(0, 160)
    )

    toggle.Activated:Connect(function()
        if aimEnabled then
            stopAim()
            toggle.Text = "ENABLE TRAINING AIM"
            status.Text = "STATUS: OFF"
            return
        end

        local folder = workspace:FindFirstChild("TrainingDummies")

        if not folder then
            status.Text = "STATUS: TRAINING DUMMIES FOLDER MISSING"
            return
        end

        aimEnabled = true
        toggle.Text = "DISABLE TRAINING AIM"
        status.Text = "STATUS: ACTIVE"

        aimConnection = RunService.RenderStepped:Connect(function()
            if not aimEnabled then
                return
            end

            if not folder.Parent then
                stopAim()
                status.Text = "STATUS: FOLDER REMOVED"
                toggle.Text = "ENABLE TRAINING AIM"
                return
            end

            local camera = workspace.CurrentCamera
            if not camera then
                return
            end

            local bestPart: BasePart? = nil
            local bestDistance = math.huge

            for _, dummy in ipairs(folder:GetChildren()) do
                local humanoid = dummy:FindFirstChildOfClass("Humanoid")
                local part = dummy:FindFirstChild(aimPart)

                if humanoid
                    and humanoid.Health > 0
                    and part
                    and part:IsA("BasePart") then

                    local screenPos, visible =
                        camera:WorldToViewportPoint(part.Position)

                    if visible and screenPos.Z > 0 then
                        local center = camera.ViewportSize / 2

                        local distance = (
                            Vector2.new(screenPos.X, screenPos.Y) - center
                        ).Magnitude

                        if distance < bestDistance then
                            bestDistance = distance
                            bestPart = part
                        end
                    end
                end
            end

            if bestPart then
                camera.CFrame = CFrame.lookAt(
                    camera.CFrame.Position,
                    bestPart.Position
                )
            end
        end)
    end)
end

-- TAB EVENTS
searchTab.Activated:Connect(showSearch)
outfitTab.Activated:Connect(showOutfit)
aimTab.Activated:Connect(showTraining)

close.Activated:Connect(function()
    root.Visible = false
    stopAim()
end)

-- FLOATING BUTTON
local floating = makeButton(
    gui,
    "J",
    UDim2.fromOffset(48, 48),
    UDim2.new(0, 20, 0.5, 0)
)

floating.Name = "FloatingButton"
floating.BackgroundColor3 = CONFIG.Accent
floating.TextSize = 19
corner(floating, 24)

local dragging = false
local dragStart: Vector2? = nil
local startPosition: UDim2? = nil
local moved = false

floating.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then

        dragging = true
        moved = false
        dragStart = input.Position
        startPosition = floating.Position
    end
end)

inputChangedConnection = UIS.InputChanged:Connect(function(input)
    if not dragging or not dragStart or not startPosition then
        return
    end

    if input.UserInputType == Enum.UserInputType.MouseMovement
        or input.UserInputType == Enum.UserInputType.Touch then

        local delta = input.Position - dragStart

        if delta.Magnitude > 5 then
            moved = true
        end

        floating.Position = UDim2.new(
            startPosition.X.Scale,
            startPosition.X.Offset + delta.X,
            startPosition.Y.Scale,
            startPosition.Y.Offset + delta.Y
        )
    end
end)

inputEndedConnection = UIS.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then
        dragging = false
    end
end)

floating.Activated:Connect(function()
    if moved then
        moved = false
        return
    end

    root.Visible = not root.Visible

    if root.Visible then
        showSearch()
    else
        stopAim()
    end
end)

-- CLEANUP
gui.Destroying:Connect(function()
    stopAim()

    if inputChangedConnection then
        inputChangedConnection:Disconnect()
        inputChangedConnection = nil
    end

    if inputEndedConnection then
        inputEndedConnection:Disconnect()
        inputEndedConnection = nil
    end
end)

gui.Parent = playerGui

print("JACK PLAYER HUB v3.1 loaded")
