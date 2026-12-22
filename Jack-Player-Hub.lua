--!strict
-- JACK PLAYER HUB v3.2
-- Player Search / Outfit Inspector
-- NPC Training Aim + NPC ESP

local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local RunService = game:GetService("RunService")

local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")

local CONFIG = {
    Accent = Color3.fromRGB(190, 35, 55),
    Background = Color3.fromRGB(17, 17, 23),
    Panel = Color3.fromRGB(27, 27, 36),
    Text = Color3.fromRGB(240, 240, 245),
    Muted = Color3.fromRGB(145, 145, 160),
}

-- STATE
local selectedPlayer: Player? = nil
local aimEnabled = false
local espEnabled = false
local aimPart = "Head"

local aimConnection: RBXScriptConnection? = nil
local espConnection: RBXScriptConnection? = nil
local inputChangedConnection: RBXScriptConnection? = nil
local inputEndedConnection: RBXScriptConnection? = nil

local espHighlights: {[Instance]: Highlight} = {}
local uiConnections: {RBXScriptConnection} = {}

-- DUPLICATE PROTECTION
local previousGui = PlayerGui:FindFirstChild("JackPlayerHub")
if previousGui then
    previousGui:Destroy()
end

-- GUI ROOT
local gui = Instance.new("ScreenGui")
gui.Name = "JackPlayerHub"
gui.ResetOnSpawn = false
gui.DisplayOrder = 999
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

local root = Instance.new("Frame")
root.Name = "Main"
root.Size = UDim2.fromOffset(320, 430)
root.Position = UDim2.new(0.5, -160, 0.5, -215)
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

local function track(connection: RBXScriptConnection)
    table.insert(uiConnections, connection)
    return connection
end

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

-- HEADER
local header = Instance.new("Frame")
header.Size = UDim2.new(1, 0, 0, 43)
header.BackgroundColor3 = Color3.fromRGB(31, 20, 27)
header.BorderSizePixel = 0
header.Parent = root
corner(header, 12)

makeLabel(
    header,
    "JACK PLAYER HUB / v3.2",
    UDim2.new(1, -55, 1, 0),
    UDim2.fromOffset(12, 0)
).Font = Enum.Font.GothamBold

local close = makeButton(
    header, "X",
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
    tabs, "PLAYERS",
    UDim2.new(0.32, -3, 1, 0),
    UDim2.fromScale(0, 0)
)

local outfitTab = makeButton(
    tabs, "OUTFIT",
    UDim2.new(0.32, -3, 1, 0),
    UDim2.new(0.34, 0, 0, 0)
)

local aimTab = makeButton(
    tabs, "TRAINING",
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
    for _, connection in ipairs(uiConnections) do
        connection:Disconnect()
    end
    table.clear(uiConnections)

    for _, child in ipairs(content:GetChildren()) do
        child:Destroy()
    end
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

    local input = makeInput(content, "Enter username / display name", 28)

    local searchButton = makeButton(
        content, "SEARCH",
        UDim2.new(1, 0, 0, 32),
        UDim2.fromOffset(0, 68)
    )

    local result = Instance.new("ScrollingFrame")
    result.Size = UDim2.new(1, 0, 1, -115)
    result.Position = UDim2.fromOffset(0, 108)
    result.BackgroundColor3 = CONFIG.Panel
    result.BorderSizePixel = 0
    result.ScrollBarThickness = 3
    result.CanvasSize = UDim2.new()
    result.Parent = content
    corner(result, 7)

    local layout = Instance.new("UIListLayout")
    layout.Padding = UDim.new(0, 4)
    layout.Parent = result

    local function search()
        for _, child in ipairs(result:GetChildren()) do
            if child:IsA("TextButton") or child:IsA("TextLabel") then
                child:Destroy()
            end
        end

        local query = string.lower(input.Text)
        if query == "" then
            makeLabel(
                result, "Enter a username first.",
                UDim2.new(1, -10, 0, 30),
                UDim2.fromOffset(5, 0)
            )
            return
        end

        local found = 0

        for _, player in ipairs(Players:GetPlayers()) do
            if player == LocalPlayer then
                continue
            end

            local name = string.lower(player.Name)
            local display = string.lower(player.DisplayName)

            if name:find(query, 1, true)
                or display:find(query, 1, true) then

                found += 1

                local button = makeButton(
                    result,
                    player.DisplayName .. "  @" .. player.Name,
                    UDim2.new(1, -8, 0, 34),
                    UDim2.new()
                )

                track(button.Activated:Connect(function()
                    selectedPlayer = player
                    input.Text = player.Name
                }))
            end
        end

        if found == 0 then
            makeLabel(
                result, "No matching player found.",
                UDim2.new(1, -10, 0, 30),
                UDim2.fromOffset(5, 0)
            )
        end

        task.defer(function()
            if result.Parent then
                result.CanvasSize = UDim2.fromOffset(
                    0, layout.AbsoluteContentSize.Y + 5
                )
            end
        end)
    end

    track(searchButton.Activated:Connect(search))
end

-- OUTFIT INSPECTOR
local function showOutfit()
    clearContent()

    makeLabel(
        content, "OUTFIT INSPECTOR",
        UDim2.new(1, 0, 0, 22),
        UDim2.fromOffset(0, 0)
    )

    local input = makeInput(content, "Enter exact username", 28)

    local inspect = makeButton(
        content, "INSPECT OUTFIT",
        UDim2.new(1, 0, 0, 32),
        UDim2.fromOffset(0, 68)
    )

    local output = Instance.new("ScrollingFrame")
    output.Size = UDim2.new(1, 0, 1, -110)
    output.Position = UDim2.fromOffset(0, 108)
    output.BackgroundColor3 = CONFIG.Panel
    output.BorderSizePixel = 0
    output.ScrollBarThickness = 3
    output.CanvasSize = UDim2.new()
    output.Parent = content
    corner(output, 7)

    local layout = Instance.new("UIListLayout")
    layout.Padding = UDim.new(0, 5)
    layout.Parent = output

    local function clearOutput()
        for _, child in ipairs(output:GetChildren()) do
            if child ~= layout then
                child:Destroy()
            end
        end
    end

    local function addItem(title: string, assetId: number)
        local row = Instance.new("Frame")
        row.Size = UDim2.new(1, -8, 0, 35)
        row.BackgroundColor3 = CONFIG.Background
        row.Parent = output
        corner(row, 6)

        local label = makeLabel(
            row,
            title .. ": " .. tostring(assetId),
            UDim2.new(1, -78, 1, 0),
            UDim2.fromOffset(7, 0)
        )
        label.TextXAlignment = Enum.TextXAlignment.Left
        label.TextSize = 10

        local copy = makeButton(
            row, "COPY ID",
            UDim2.fromOffset(65, 25),
            UDim2.new(1, -70, 0, 5)
        )

        track(copy.Activated:Connect(function()
            local copied = false

            if typeof(setclipboard) == "function" then
                local success = pcall(function()
                    setclipboard(tostring(assetId))
                end)
                copied = success
            end

            copy.Text = copied and "COPIED" or "ID: " .. tostring(assetId)
        end))
    end

    track(inspect.Activated:Connect(function()
        clearOutput()

        local query = string.lower(input.Text)
        local target: Player? = nil

        for _, player in ipairs(Players:GetPlayers()) do
            if string.lower(player.Name) == query then
                target = player
                break
            end
        end

        if not target then
            makeLabel(
                output, "Player not found. Use exact username.",
                UDim2.new(1, -10, 0, 30),
                UDim2.fromOffset(5, 0)
            )
            return
        end

        local thumbnailSuccess, thumbnail = pcall(function()
            return Players:GetUserThumbnailAsync(
                target.UserId,
                Enum.ThumbnailType.AvatarBust,
                Enum.ThumbnailSize.Size150x150
            )
        end)

        if thumbnailSuccess then
            local avatar = Instance.new("ImageLabel")
            avatar.Size = UDim2.fromOffset(100, 100)
            avatar.BackgroundColor3 = CONFIG.Background
            avatar.Image = thumbnail
            avatar.Parent = output
            corner(avatar, 8)
        end

        local character = target.Character
        local humanoid = character
            and character:FindFirstChildOfClass("Humanoid")

        if not humanoid then
            makeLabel(
                output, "Character unavailable.",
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
                output, "Could not read outfit.",
                UDim2.new(1, -10, 0, 30),
                UDim2.fromOffset(5, 0)
            )
            return
        end

        local items = {
            {"Shirt", description.Shirt},
            {"Pants", description.Pants},
            {"Graphic T-Shirt", description.GraphicTShirt},
            {"Face", description.Face},
            {"Head", description.Head},
            {"Torso", description.Torso},
            {"Left Arm", description.LeftArm},
            {"Right Arm", description.RightArm},
            {"Left Leg", description.LeftLeg},
            {"Right Leg", description.RightLeg},
        }

        for _, item in ipairs(items) do
            if item[2] > 0 then
                addItem(item[1], item[2])
            end
        end

        for _, accessory in ipairs(description:GetAccessories(true)) do
            local assetId = accessory.AssetId
            if assetId and assetId > 0 then
                addItem("Accessory", assetId)
            end
        end

        task.defer(function()
            if output.Parent then
                output.CanvasSize = UDim2.fromOffset(
                    0, layout.AbsoluteContentSize.Y + 8
                )
            end
        end)
    end))
end

-- TRAINING AIM: NPC ONLY
local function stopAim()
    aimEnabled = false

    if aimConnection then
        aimConnection:Disconnect()
        aimConnection = nil
    end
end

local function startAim(status: TextLabel)
    local folder = workspace:FindFirstChild("TrainingDummies")

    if not folder then
        status.Text = "STATUS: FOLDER MISSING"
        return
    end

    stopAim()
    aimEnabled = true
    status.Text = "STATUS: ACTIVE"

    aimConnection = RunService.RenderStepped:Connect(function()
        if not aimEnabled then
            return
        end

        if not folder.Parent then
            stopAim()
            status.Text = "STATUS: FOLDER REMOVED"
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
end

-- NPC ESP
local function clearESP()
    for instance, highlight in pairs(espHighlights) do
        if highlight then
            highlight:Destroy()
        end
        espHighlights[instance] = nil
    end
end

local function stopESP()
    espEnabled = false

    if espConnection then
        espConnection:Disconnect()
        espConnection = nil
    end

    clearESP()
end

local function startESP(status: TextLabel)
    local folder = workspace:FindFirstChild("TrainingDummies")

    if not folder then
        status.Text = "ESP: FOLDER MISSING"
        return
    end

    stopESP()
    espEnabled = true
    status.Text = "ESP: ACTIVE"

    espConnection = RunService.Heartbeat:Connect(function()
        if not espEnabled then
            return
        end

        if not folder.Parent then
            stopESP()
            status.Text = "ESP: FOLDER REMOVED"
            return
        end

        local active: {[Instance]: boolean} = {}

        for _, dummy in ipairs(folder:GetChildren()) do
            local humanoid = dummy:FindFirstChildOfClass("Humanoid")

            if humanoid and humanoid.Health > 0 then
                active[dummy] = true

                if not espHighlights[dummy] then
                    local highlight = Instance.new("Highlight")
                    highlight.Name = "JackTrainingESP"
                    highlight.Adornee = dummy
                    highlight.FillColor = CONFIG.Accent
                    highlight.OutlineColor = Color3.fromRGB(255, 255, 255)
                    highlight.FillTransparency = 0.65
                    highlight.OutlineTransparency = 0
                    highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
                    highlight.Parent = dummy

                    espHighlights[dummy] = highlight
                end
            end
        end

        for instance, highlight in pairs(espHighlights) do
            if not active[instance] then
                highlight:Destroy()
                espHighlights[instance] = nil
            end
        end
    end)
end

-- TRAINING TAB
local function showTraining()
    clearContent()

    makeLabel(
        content,
        "NPC TRAINING SYSTEM",
        UDim2.new(1, 0, 0, 24),
        UDim2.fromOffset(0, 0)
    )

    makeLabel(
        content,
        "Targets: workspace.TrainingDummies only.",
        UDim2.new(1, 0, 0, 32),
        UDim2.fromOffset(0, 27)
    ).TextColor3 = CONFIG.Muted

    local targetButton = makeButton(
        content,
        "TARGET PART: " .. string.upper(aimPart),
        UDim2.new(1, 0, 0, 34),
        UDim2.fromOffset(0, 68)
    )

    local aimButton = makeButton(
        content,
        aimEnabled and "DISABLE TRAINING AIM" or "ENABLE TRAINING AIM",
        UDim2.new(1, 0, 0, 36),
        UDim2.fromOffset(0, 110)
    )

    local aimStatus = makeLabel(
        content,
        aimEnabled and "STATUS: ACTIVE" or "STATUS: OFF",
        UDim2.new(1, 0, 0, 24),
        UDim2.fromOffset(0, 150)
    )

    local espButton = makeButton(
        content,
        espEnabled and "DISABLE NPC ESP" or "ENABLE NPC ESP",
        UDim2.new(1, 0, 0, 36),
        UDim2.fromOffset(0, 184)
    )

    local espStatus = makeLabel(
        content,
        espEnabled and "ESP: ACTIVE" or "ESP: OFF",
        UDim2.new(1, 0, 0, 24),
        UDim2.fromOffset(0, 224)
    )

    track(targetButton.Activated:Connect(function()
        aimPart = aimPart == "Head"
            and "HumanoidRootPart"
            or "Head"

        targetButton.Text = "TARGET PART: " .. string.upper(aimPart)
    end))

    track(aimButton.Activated:Connect(function()
        if aimEnabled then
            stopAim()
            aimButton.Text = "ENABLE TRAINING AIM"
            aimStatus.Text = "STATUS: OFF"
        else
            startAim(aimStatus)

            if aimEnabled then
                aimButton.Text = "DISABLE TRAINING AIM"
            end
        end
    end))

    track(espButton.Activated:Connect(function()
        if espEnabled then
            stopESP()
            espButton.Text = "ENABLE NPC ESP"
            espStatus.Text = "ESP: OFF"
        else
            startESP(espStatus)

            if espEnabled then
                espButton.Text = "DISABLE NPC ESP"
            end
        end
    end))
end

-- TAB EVENTS
searchTab.Activated:Connect(showSearch)
outfitTab.Activated:Connect(showOutfit)
aimTab.Activated:Connect(showTraining)

-- CLOSE: HIDE GUI ONLY
close.Activated:Connect(function()
    root.Visible = false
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

-- DRAG SYSTEM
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
    end
end)

-- CLEANUP
gui.Destroying:Connect(function()
    stopAim()
    stopESP()

    for _, connection in ipairs(uiConnections) do
        connection:Disconnect()
    end
    table.clear(uiConnections)

    if inputChangedConnection then
        inputChangedConnection:Disconnect()
        inputChangedConnection = nil
    end

    if inputEndedConnection then
        inputEndedConnection:Disconnect()
        inputEndedConnection = nil
    end

    clearESP()
end)

gui.Parent = PlayerGui

print("JACK PLAYER HUB v3.2 loaded")