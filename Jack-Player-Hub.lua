
--!strict
-- JACK PLAYER HUB v3.4
-- Client utility - NPC training only

local function report(stage: string, err: any)
    warn("[JACK HUB v3.4] " .. stage .. ": " .. tostring(err))

    if debug and typeof(debug.traceback) == "function" then
        warn(debug.traceback(tostring(err), 2))
    end
end

local function safe(stage: string, callback: () -> ())
    local ok, err = xpcall(callback, function(message)
        return tostring(message)
    end)

    if not ok then
        report(stage, err)
    end

    return ok
end

safe("BOOT", function()
    local Players = game:GetService("Players")
    local RunService = game:GetService("RunService")
    local UIS = game:GetService("UserInputService")

    local LocalPlayer = Players.LocalPlayer
    assert(LocalPlayer, "LocalPlayer tidak ditemukan.")

    local PlayerGui = LocalPlayer:WaitForChild("PlayerGui", 10)
    assert(PlayerGui, "PlayerGui tidak tersedia.")

    local C = {
        Accent = Color3.fromRGB(190, 35, 55),
        Background = Color3.fromRGB(17, 17, 23),
        Panel = Color3.fromRGB(27, 27, 36),
        Text = Color3.fromRGB(240, 240, 245),
        Muted = Color3.fromRGB(145, 145, 160)
    }

    local state = {
        aim = false,
        esp = false,
        aimPart = "Head",
        aimConnection = nil :: RBXScriptConnection?,
        espConnection = nil :: RBXScriptConnection?,
        highlights = {} :: {[Instance]: Highlight}
    }

    local connections = {
        permanent = {} :: {RBXScriptConnection},
        page = {} :: {RBXScriptConnection}
    }

    -- FIX: VARARG HANDLING
    local function connect(
        bucket: string,
        signal: RBXScriptSignal,
        callback: (...any) -> ()
    )
        local connection = signal:Connect(function(...)
            local args = table.pack(...)

            safe("EVENT/" .. bucket, function()
                callback(table.unpack(args, 1, args.n))
            end)
        end)

        table.insert(connections[bucket], connection)
        return connection
    end

    local function disconnect(bucket: string)
        for _, connection in ipairs(connections[bucket]) do
            if connection.Connected then
                connection:Disconnect()
            end
        end

        table.clear(connections[bucket])
    end

    local old = PlayerGui:FindFirstChild("JackPlayerHub")
    if old then
        old:Destroy()
    end

    local gui = Instance.new("ScreenGui")
    gui.Name = "JackPlayerHub"
    gui.ResetOnSpawn = false
    gui.DisplayOrder = 999
    gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

    local root = Instance.new("Frame")
    root.Name = "Main"
    root.Size = UDim2.fromOffset(320, 430)
    root.Position = UDim2.new(0.5, -160, 0.5, -215)
    root.BackgroundColor3 = C.Background
    root.BorderSizePixel = 0
    root.Visible = false
    root.Parent = gui

    local function round(obj: Instance, radius: number)
        local corner = Instance.new("UICorner")
        corner.CornerRadius = UDim.new(0, radius)
        corner.Parent = obj
    end

    round(root, 12)

    local function makeLabel(
        parent: Instance,
        value: string,
        size: UDim2,
        pos: UDim2
    ): TextLabel
        local obj = Instance.new("TextLabel")
        obj.Size = size
        obj.Position = pos
        obj.BackgroundTransparency = 1
        obj.Text = value
        obj.TextColor3 = C.Text
        obj.Font = Enum.Font.Gotham
        obj.TextSize = 12
        obj.TextWrapped = true
        obj.Parent = parent
        return obj
    end

    local function makeButton(
        parent: Instance,
        value: string,
        size: UDim2,
        pos: UDim2
    ): TextButton
        local obj = Instance.new("TextButton")
        obj.Size = size
        obj.Position = pos
        obj.BackgroundColor3 = C.Panel
        obj.TextColor3 = C.Text
        obj.Text = value
        obj.Font = Enum.Font.GothamBold
        obj.TextSize = 11
        obj.Parent = parent
        round(obj, 7)
        return obj
    end

    local function makeInput(
        parent: Instance,
        placeholder: string,
        y: number
    ): TextBox
        local obj = Instance.new("TextBox")
        obj.Size = UDim2.new(1, 0, 0, 34)
        obj.Position = UDim2.fromOffset(0, y)
        obj.BackgroundColor3 = C.Panel
        obj.TextColor3 = C.Text
        obj.PlaceholderColor3 = C.Muted
        obj.PlaceholderText = placeholder
        obj.ClearTextOnFocus = false
        obj.Text = ""
        obj.Font = Enum.Font.Gotham
        obj.TextSize = 12
        obj.Parent = parent
        round(obj, 7)
        return obj
    end

    local header = Instance.new("Frame")
    header.Size = UDim2.new(1, 0, 0, 43)
    header.BackgroundColor3 = Color3.fromRGB(31, 20, 27)
    header.BorderSizePixel = 0
    header.Parent = root
    round(header, 12)

    local title = makeLabel(
        header,
        "JACK PLAYER HUB / v3.4",
        UDim2.new(1, -55, 1, 0),
        UDim2.fromOffset(12, 0)
    )
    title.Font = Enum.Font.GothamBold

    local close = makeButton(
        header,
        "X",
        UDim2.fromOffset(30, 27),
        UDim2.new(1, -37, 0, 8)
    )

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

    local trainingTab = makeButton(
        tabs, "TRAINING",
        UDim2.new(0.32, -3, 1, 0),
        UDim2.new(0.68, 0, 0, 0)
    )

    local content = Instance.new("Frame")
    content.Size = UDim2.new(1, -20, 1, -105)
    content.Position = UDim2.fromOffset(10, 95)
    content.BackgroundTransparency = 1
    content.Parent = root

    local function clearPage()
        disconnect("page")

        for _, child in ipairs(content:GetChildren()) do
            child:Destroy()
        end
    end

    -- PLAYER SEARCH
    local function showSearch()
        clearPage()

        makeLabel(
            content, "SEARCH PLAYERS",
            UDim2.new(1, 0, 0, 22),
            UDim2.fromOffset(0, 0)
        )

        local query = makeInput(
            content, "Username / Display Name", 28
        )

        local searchButton = makeButton(
            content, "SEARCH",
            UDim2.new(1, 0, 0, 32),
            UDim2.fromOffset(0, 68)
        )

        local results = Instance.new("ScrollingFrame")
        results.Size = UDim2.new(1, 0, 1, -115)
        results.Position = UDim2.fromOffset(0, 108)
        results.BackgroundColor3 = C.Panel
        results.BorderSizePixel = 0
        results.ScrollBarThickness = 3
        results.Parent = content
        round(results, 7)

        local layout = Instance.new("UIListLayout")
        layout.Padding = UDim.new(0, 4)
        layout.Parent = results

        connect("page", searchButton.Activated, function()
            for _, child in ipairs(results:GetChildren()) do
                if child:IsA("TextButton")
                    or child:IsA("TextLabel") then
                    child:Destroy()
                end
            end

            local term = string.lower(query.Text)

            if term == "" then
                makeLabel(
                    results, "Enter a search term.",
                    UDim2.new(1, -10, 0, 30),
                    UDim2.fromOffset(5, 0)
                )
                return
            end

            local count = 0

            for _, player in ipairs(Players:GetPlayers()) do
                if player ~= LocalPlayer then
                    local username = string.lower(player.Name)
                    local display = string.lower(player.DisplayName)

                    if string.find(username, term, 1, true)
                        or string.find(display, term, 1, true) then

                        count += 1

                        local resultButton = makeButton(
                            results,
                            player.DisplayName .. "  @" .. player.Name,
                            UDim2.new(1, -8, 0, 34),
                            UDim2.new()
                        )

                        connect("page", resultButton.Activated, function()
                            query.Text = player.Name
                        end)
                    end
                end
            end

            if count == 0 then
                makeLabel(
                    results, "No matching player.",
                    UDim2.new(1, -10, 0, 30),
                    UDim2.fromOffset(5, 0)
                )
            end

            task.defer(function()
                if results.Parent then
                    results.CanvasSize = UDim2.fromOffset(
                        0, layout.AbsoluteContentSize.Y + 6
                    )
                end
            end)
        end)
    end

    -- OUTFIT INSPECTOR
    local function showOutfit()
        clearPage()

        makeLabel(
            content, "OUTFIT INSPECTOR",
            UDim2.new(1, 0, 0, 22),
            UDim2.fromOffset(0, 0)
        )

        local username = makeInput(content, "Exact username", 28)

        local inspect = makeButton(
            content, "INSPECT OUTFIT",
            UDim2.new(1, 0, 0, 32),
            UDim2.fromOffset(0, 68)
        )

        local output = Instance.new("ScrollingFrame")
        output.Size = UDim2.new(1, 0, 1, -110)
        output.Position = UDim2.fromOffset(0, 108)
        output.BackgroundColor3 = C.Panel
        output.BorderSizePixel = 0
        output.ScrollBarThickness = 3
        output.Parent = content
        round(output, 7)

        local layout = Instance.new("UIListLayout")
        layout.Padding = UDim.new(0, 5)
        layout.Parent = output

        local function addAsset(name: string, id: number)
            local row = Instance.new("Frame")
            row.Size = UDim2.new(1, -8, 0, 35)
            row.BackgroundColor3 = C.Background
            row.Parent = output
            round(row, 6)

            local textLabel = makeLabel(
                row,
                name .. ": " .. tostring(id),
                UDim2.new(1, -78, 1, 0),
                UDim2.fromOffset(7, 0)
            )

            textLabel.TextXAlignment = Enum.TextXAlignment.Left
            textLabel.TextSize = 10

            local copy = makeButton(
                row, "COPY ID",
                UDim2.fromOffset(65, 25),
                UDim2.new(1, -70, 0, 5)
            )

            connect("page", copy.Activated, function()
                local clipboard = _G
                local copyFunction = clipboard.setclipboard

                if typeof(copyFunction) == "function" then
                    local ok = pcall(copyFunction, tostring(id))
                    copy.Text = ok and "COPIED" or tostring(id)
                else
                    copy.Text = tostring(id)
                end
            end)
        end

        connect("page", inspect.Activated, function()
            for _, child in ipairs(output:GetChildren()) do
                if child ~= layout then
                    child:Destroy()
                end
            end

            local target: Player? = nil
            local term = string.lower(username.Text)

            for _, player in ipairs(Players:GetPlayers()) do
                if string.lower(player.Name) == term then
                    target = player
                    break
                end
            end

            if not target then
                makeLabel(
                    output, "Player not found in this server.",
                    UDim2.new(1, -10, 0, 30),
                    UDim2.fromOffset(5, 0)
                )
                return
            end

            local thumbOK, thumbnail = pcall(function()
                return Players:GetUserThumbnailAsync(
                    target.UserId,
                    Enum.ThumbnailType.AvatarBust,
                    Enum.ThumbnailSize.Size150x150
                )
            end)

            if thumbOK and typeof(thumbnail) == "string" then
                local avatar = Instance.new("ImageLabel")
                avatar.Size = UDim2.fromOffset(100, 100)
                avatar.BackgroundColor3 = C.Background
                avatar.Image = thumbnail
                avatar.Parent = output
                round(avatar, 8)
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

            local ok, description = pcall(function()
                return humanoid:GetAppliedDescription()
            end)

            if not ok or not description then
                makeLabel(
                    output, "Could not read outfit.",
                    UDim2.new(1, -10, 0, 30),
                    UDim2.fromOffset(5, 0)
                )
                return
            end

            local assets = {
                {"Shirt", description.Shirt},
                {"Pants", description.Pants},
                {"Graphic T-Shirt", description.GraphicTShirt},
                {"Face", description.Face},
                {"Head", description.Head},
                {"Torso", description.Torso},
                {"Left Arm", description.LeftArm},
                {"Right Arm", description.RightArm},
                {"Left Leg", description.LeftLeg},
                {"Right Leg", description.RightLeg}
            }

            for _, item in ipairs(assets) do
                local id = item[2]

                if typeof(id) == "number" and id > 0 then
                    addAsset(item[1], id)
                end
            end

            local accessoryOK, accessories = pcall(function()
                return description:GetAccessories(true)
            end)

            if accessoryOK and typeof(accessories) == "table" then
                for _, accessory in ipairs(accessories) do
                    local id = accessory.AssetId

                    if typeof(id) == "number" and id > 0 then
                        addAsset("Accessory", id)
                    end
                end
            end

            task.defer(function()
                if output.Parent then
                    output.CanvasSize = UDim2.fromOffset(
                        0, layout.AbsoluteContentSize.Y + 8
                    )
                end
            end)
        end)
    end

    local function stopAim()
        state.aim = false

        if state.aimConnection then
            state.aimConnection:Disconnect()
            state.aimConnection = nil
        end
    end

    local function stopESP()
        state.esp = false

        if state.espConnection then
            state.espConnection:Disconnect()
            state.espConnection = nil
        end

        for instance, highlight in pairs(state.highlights) do
            highlight:Destroy()
            state.highlights[instance] = nil
        end
    end

    local function showTraining()
        clearPage()

        makeLabel(
            content, "NPC TRAINING ONLY",
            UDim2.new(1, 0, 0, 24),
            UDim2.fromOffset(0, 0)
        )

        local note = makeLabel(
            content,
            "Targets: workspace.TrainingDummies",
            UDim2.new(1, 0, 0, 30),
            UDim2.fromOffset(0, 27)
        )

        note.TextColor3 = C.Muted

        local partButton = makeButton(
            content,
            "TARGET: " .. string.upper(state.aimPart),
            UDim2.new(1, 0, 0, 34),
            UDim2.fromOffset(0, 66)
        )

        local aimButton = makeButton(
            content, "ENABLE TRAINING AIM",
            UDim2.new(1, 0, 0, 36),
            UDim2.fromOffset(0, 108)
        )

        local aimStatus = makeLabel(
            content, "AIM: OFF",
            UDim2.new(1, 0, 0, 24),
            UDim2.fromOffset(0, 148)
        )

        local espButton = makeButton(
            content, "ENABLE NPC ESP",
            UDim2.new(1, 0, 0, 36),
            UDim2.fromOffset(0, 182)
        )

        local espStatus = makeLabel(
            content, "ESP: OFF",
            UDim2.new(1, 0, 0, 24),
            UDim2.fromOffset(0, 222)
        )

        connect("page", partButton.Activated, function()
            state.aimPart = state.aimPart == "Head"
                and "HumanoidRootPart"
                or "Head"

            partButton.Text = "TARGET: "
                .. string.upper(state.aimPart)
        end)

        connect("page", aimButton.Activated, function()
            if state.aim then
                stopAim()
                aimButton.Text = "ENABLE TRAINING AIM"
                aimStatus.Text = "AIM: OFF"
                return
            end

            local folder = workspace:FindFirstChild(
                "TrainingDummies"
            )

            if not folder then
                aimStatus.Text = "FOLDER MISSING"
                return
            end

            state.aim = true
            aimButton.Text = "DISABLE TRAINING AIM"
            aimStatus.Text = "AIM: ACTIVE"

            state.aimConnection =
                RunService.RenderStepped:Connect(function()

                if not state.aim or not folder.Parent then
                    stopAim()
                    aimButton.Text = "ENABLE TRAINING AIM"
                    aimStatus.Text = "AIM: OFF"
                    return
                end

                local camera = workspace.CurrentCamera
                if not camera then
                    return
                end

                local chosen: BasePart? = nil
                local nearest = math.huge

                for _, dummy in ipairs(folder:GetChildren()) do
                    local hum = dummy:FindFirstChildOfClass(
                        "Humanoid"
                    )

                    local part = dummy:FindFirstChild(
                        state.aimPart
                    )

                    if hum and hum.Health > 0
                        and part and part:IsA("BasePart") then

                        local screen, visible =
                            camera:WorldToViewportPoint(
                                part.Position
                            )

                        if visible and screen.Z > 0 then
                            local center = camera.ViewportSize / 2

                            local distance = (
                                Vector2.new(screen.X, screen.Y)
                                - center
                            ).Magnitude

                            if distance < nearest then
                                nearest = distance
                                chosen = part
                            end
                        end
                    end
                end

                if chosen then
                    camera.CFrame = CFrame.lookAt(
                        camera.CFrame.Position,
                        chosen.Position
                    )
                end
            end)
        end)

        connect("page", espButton.Activated, function()
            if state.esp then
                stopESP()
                espButton.Text = "ENABLE NPC ESP"
                espStatus.Text = "ESP: OFF"
                return
            end

            local folder = workspace:FindFirstChild(
                "TrainingDummies"
            )

            if not folder then
                espStatus.Text = "FOLDER MISSING"
                return
            end

            state.esp = true
            espButton.Text = "DISABLE NPC ESP"
            espStatus.Text = "ESP: ACTIVE"

            state.espConnection =
                RunService.Heartbeat:Connect(function()

                if not state.esp or not folder.Parent then
                    stopESP()
                    espButton.Text = "ENABLE NPC ESP"
                    espStatus.Text = "ESP: OFF"
                    return
                end

                local alive: {[Instance]: boolean} = {}

                for _, dummy in ipairs(folder:GetChildren()) do
                    local hum = dummy:FindFirstChildOfClass(
                        "Humanoid"
                    )

                    if hum and hum.Health > 0 then
                        alive[dummy] = true

                        if not state.highlights[dummy] then
                            local highlight = Instance.new(
                                "Highlight"
                            )

                            highlight.Name = "JackTrainingESP"
                            highlight.Adornee = dummy
                            highlight.FillColor = C.Accent
                            highlight.OutlineColor =
                                Color3.new(1, 1, 1)

                            highlight.FillTransparency = 0.65
                            highlight.Parent = dummy

                            state.highlights[dummy] = highlight
                        end
                    end
                end

                for instance, highlight in pairs(
                    state.highlights
                ) do
                    if not alive[instance] then
                        highlight:Destroy()
                        state.highlights[instance] = nil
                    end
                end
            end)
        end)
    end

    -- PERMANENT UI EVENTS
    connect("permanent", searchTab.Activated, showSearch)
    connect("permanent", outfitTab.Activated, showOutfit)
    connect("permanent", trainingTab.Activated, showTraining)

    connect("permanent", close.Activated, function()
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
    floating.BackgroundColor3 = C.Accent
    floating.TextSize = 19
    round(floating, 24)

    -- DRAG SYSTEM
    local dragging = false
    local dragStart: Vector2? = nil
    local startPosition: UDim2? = nil
    local moved = false

    connect("permanent", floating.InputBegan, function(
        inputObject: InputObject
    )
        if inputObject.UserInputType ==
            Enum.UserInputType.MouseButton1
            or inputObject.UserInputType ==
            Enum.UserInputType.Touch then

            dragging = true
            moved = false
            dragStart = inputObject.Position
            startPosition = floating.Position
        end
    end)

    connect("permanent", UIS.InputChanged, function(
        inputObject: InputObject
    )
        if not dragging or not dragStart or not startPosition then
            return
        end

        if inputObject.UserInputType ==
            Enum.UserInputType.MouseMovement
            or inputObject.UserInputType ==
            Enum.UserInputType.Touch then

            local delta = inputObject.Position - dragStart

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

    connect("permanent", UIS.InputEnded, function(
        inputObject: InputObject
    )
        if inputObject.UserInputType ==
            Enum.UserInputType.MouseButton1
            or inputObject.UserInputType ==
            Enum.UserInputType.Touch then

            dragging = false
        end
    end)

    connect("permanent", floating.Activated, function()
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
    connect("permanent", gui.Destroying, function()
        stopAim()
        stopESP()

        disconnect("page")
        disconnect("permanent")
    end)

    -- FINALIZE
    gui.Parent = PlayerGui

    print("[JACK HUB v3.4] Loaded successfully.")
end)

