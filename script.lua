-- ULTIMATE BLITZ HUB + FTAP LOOP + KICK SPAM + DISTANT SPAM GRAB + LEVITATE (FIXED OFF TOGGLE)
-- LocalScript (Roblox exploit/cheat - use at own risk)

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local StarterGui = game:GetService("StarterGui")
local Debris = game:GetService("Debris")

local player = Players.LocalPlayer

local function waitForChar()
    if player.Character then return player.Character end
    return player.CharacterAdded:Wait()
end

local char = waitForChar()
local hrp = char:WaitForChild("HumanoidRootPart", 8)

-- BLITZ HUB VARIABLES
local CHECKPOINT_CFRAME = CFrame.new(0, 50, 0)
local AUTO_TP_INTERVAL = 0.001
local ESCAPE_WINDOW = 3.2
local PERTURB_STRENGTH = 0.4
local PERTURB_INTERVAL = 0.12
local TPWALK_DISTANCE = 1

local superthrowEnabled = false
local antigrabEnabled = false
local tpwalkEnabled = false
local speedBoostEnabled = false
local infJumpEnabled = false
local antiVoidEnabled = true
local autoTpEnabled = false
local antikickEnabled = false
local levitateEnabled = false

local speedMultiplier = 1.0
local currentGrabPart = nil
local grabModel = nil
local safeCFrame = hrp.CFrame
local grabStartTime = nil
local perturbTimer = 0

local charEvents = ReplicatedStorage:WaitForChild("CharacterEvents", 10)
local struggleEvent = charEvents and charEvents:WaitForChild("Struggle", 5)
local isHeld = player:WaitForChild("IsHeld", 15)

-- Antikick
local SpawnToyRemote = nil
local function findSpawnRemote()
    local paths = {
        ReplicatedStorage:FindFirstChild("MenuToys"),
        ReplicatedStorage:FindFirstChild("Toys"),
        ReplicatedStorage:FindFirstChild("Shop"),
        workspace:FindFirstChild("Remotes")
    }
    for _, folder in paths do
        if folder then
            local r = folder:FindFirstChild("SpawnToyRemoteFunction")
            if r then return r end
        end
    end
    for _, obj in ReplicatedStorage:GetDescendants() do
        if obj:IsA("RemoteFunction") and (obj.Name:find("Spawn") or obj.Name:find("Toy")) then
            return obj
        end
    end
    return nil
end
SpawnToyRemote = findSpawnRemote()

local function isShurikenStuck()
    if not player.Character then return false end
    local areas = {workspace, player.Character}
    for _, area in areas do
        for _, obj in area:GetChildren() do
            if obj.Name:lower():find("shuriken") or obj.Name:lower():find("ninja") then
                if obj:FindFirstChild("Weld") or obj:FindFirstChild("WeldConstraint") then return true end
                if obj:IsDescendantOf(player.Character) then return true end
                local root = player.Character:FindFirstChild("HumanoidRootPart")
                if root and obj:IsA("BasePart") and (obj.Position - root.Position).Magnitude < 8 then return true end
            end
        end
    end
    return false
end

local antikickConnection
local function updateAntikick()
    if antikickConnection then antikickConnection:Disconnect() end
    if not antikickEnabled then return end
    if not SpawnToyRemote then
        SpawnToyRemote = findSpawnRemote()
        if not SpawnToyRemote then return end
    end
    antikickConnection = RunService.Heartbeat:Connect(function()
        if not player.Character or not player.Character:FindFirstChild("HumanoidRootPart") then return end
        if not isShurikenStuck() then
            local root = player.Character.HumanoidRootPart
            local spawnCf = root.CFrame * CFrame.new(0, -5, 17.8)
            pcall(function() SpawnToyRemote:InvokeServer("NinjaShuriken", spawnCf, Vector3.new(0,0,0)) end)
            pcall(function() SpawnToyRemote:InvokeServer("Shuriken", spawnCf) end)
        end
    end)
end

-- Anti-Void
local antiVoidConns = {}
local function updateAntiVoid(enable)
    for _, c in antiVoidConns do pcall(c.Disconnect, c) end
    antiVoidConns = {}
    if not enable then
        pcall(StarterGui.SetCore, StarterGui, "ResetButtonCallback", true)
        pcall(function() workspace.FallenPartsDestroyHeight = -500 end)
        return
    end
    pcall(StarterGui.SetCore, StarterGui, "ResetButtonCallback", false)
    pcall(function() workspace.FallenPartsDestroyHeight = 0/0 end)

    local function protect(c)
        if not c then return end
        local hum = c:WaitForChild("Humanoid", 8)
        if not hum then return end
        pcall(function()
            hum.MaxHealth = math.huge
            hum.Health = math.huge
            hum.BreakJointsOnDeath = false
        end)
        for _, s in {Enum.HumanoidStateType.Dead, Enum.HumanoidStateType.FallingDown, Enum.HumanoidStateType.Ragdoll, Enum.HumanoidStateType.Physics} do
            pcall(hum.SetStateEnabled, hum, s, false)
        end
        table.insert(antiVoidConns, RunService.Heartbeat:Connect(function()
            if hum and hum.Parent then
                pcall(function() if hum.Health < hum.MaxHealth then hum.Health = hum.MaxHealth end end)
            end
        end))
        table.insert(antiVoidConns, hum.HealthChanged:Connect(function(h)
            if h <= 0 then
                pcall(function()
                    hum.Health = hum.MaxHealth
                    hum:ChangeState(Enum.HumanoidStateType.Running)
                end)
            end
        end))
    end
    protect(player.Character)
    table.insert(antiVoidConns, player.CharacterAdded:Connect(function(c)
        task.wait(0.4)
        protect(c)
    end))
end
updateAntiVoid(true)

-- Safe CFrame tracker
task.spawn(function()
    while task.wait(0.04) do
        local cHrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
        if cHrp and isHeld and isHeld.Value == false then
            safeCFrame = cHrp.CFrame
        end
    end
end)

-- Anti-Grab
local struggleConn, cframeConn, ownershipConn
local function updateAntiGrab()
    if struggleConn then struggleConn:Disconnect() end
    if cframeConn then cframeConn:Disconnect() end
    if ownershipConn then ownershipConn:Disconnect() end
    if not antigrabEnabled or not isHeld then return end
    if struggleEvent then
        struggleConn = RunService.Heartbeat:Connect(function()
            if isHeld.Value then pcall(struggleEvent.FireServer, struggleEvent) end
        end)
    end
    local justGrabbed = false
    cframeConn = RunService.Heartbeat:Connect(function(dt)
        local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
        if not root then return end
        if not isHeld.Value then
            grabStartTime = nil
            perturbTimer = 0
            justGrabbed = false
            return
        end
        local now = tick()
        if not grabStartTime then
            grabStartTime = now
            justGrabbed = true
            root.CFrame = safeCFrame
            root.AssemblyLinearVelocity = Vector3.zero
            root.AssemblyAngularVelocity = Vector3.zero
        end
        root.CFrame = safeCFrame
        if now - grabStartTime > ESCAPE_WINDOW then
            perturbTimer += dt
            if perturbTimer >= PERTURB_INTERVAL then
                perturbTimer -= PERTURB_INTERVAL
                local offset = Vector3.new(
                    math.random(-PERTURB_STRENGTH*100, PERTURB_STRENGTH*100)/100,
                    math.random(-PERTURB_STRENGTH*30, PERTURB_STRENGTH*60)/100,
                    math.random(-PERTURB_STRENGTH*100, PERTURB_STRENGTH*100)/100
                )
                root.CFrame = safeCFrame + offset
            end
        end
        if justGrabbed then
            justGrabbed = false
            task.delay(0.04, function()
                if root and root.Parent and isHeld.Value then
                    root.CFrame = safeCFrame
                end
            end)
        end
    end)
    ownershipConn = RunService.Heartbeat:Connect(function()
        local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
        if isHeld.Value and root then
            pcall(root.SetNetworkOwner, root, player)
        end
    end)
end

-- TP Walk
local tpwalkConn
local function updateTPWalk()
    if tpwalkConn then tpwalkConn:Disconnect() end
    if not tpwalkEnabled then return end
    tpwalkConn = RunService.RenderStepped:Connect(function()
        local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
        if not root then return end
        local dir = Vector3.new()
        if UserInputService:IsKeyDown(Enum.KeyCode.W) then dir += workspace.CurrentCamera.CFrame.LookVector end
        if UserInputService:IsKeyDown(Enum.KeyCode.S) then dir -= workspace.CurrentCamera.CFrame.LookVector end
        if UserInputService:IsKeyDown(Enum.KeyCode.A) then dir -= workspace.CurrentCamera.CFrame.RightVector end
        if UserInputService:IsKeyDown(Enum.KeyCode.D) then dir += workspace.CurrentCamera.CFrame.RightVector end
        if dir.Magnitude > 0 then
            dir = Vector3.new(dir.X, 0, dir.Z).Unit * TPWALK_DISTANCE
            root.CFrame += dir
        end
    end)
end

-- Speed Boost
local speedConn
local function updateSpeedBoost()
    if speedConn then speedConn:Disconnect() end
    local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
    if not hum then return end
    if not speedBoostEnabled then
        hum.WalkSpeed = 16
        return
    end
    hum.WalkSpeed = 16 * speedMultiplier
    speedConn = hum:GetPropertyChangedSignal("WalkSpeed"):Connect(function()
        if hum.WalkSpeed ~= 16 * speedMultiplier then
            hum.WalkSpeed = 16 * speedMultiplier
        end
    end)
end

-- Infinite Jump
local infJumpConn
local function updateInfJump()
    if infJumpConn then infJumpConn:Disconnect() end
    if not infJumpEnabled then return end
    infJumpConn = UserInputService.JumpRequest:Connect(function()
        local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
        if hum then
            pcall(hum.ChangeState, hum, Enum.HumanoidStateType.Jumping)
        end
    end)
end

-- Auto TP
local autoTpConn
local function updateAutoTp()
    if autoTpConn then autoTpConn:Disconnect() end
    if not autoTpEnabled then return end
    autoTpConn = RunService.Heartbeat:Connect(function()
        local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
        if not root then return end
        if not root:GetAttribute("LastAutoTp") or (tick() - root:GetAttribute("LastAutoTp") >= AUTO_TP_INTERVAL) then
            root.CFrame = CHECKPOINT_CFRAME
            pcall(function()
                root.AssemblyLinearVelocity = Vector3.new()
                root.AssemblyAngularVelocity = Vector3.new()
                root.Velocity = Vector3.new()
                root.RotVelocity = Vector3.new()
            end)
            root:SetAttribute("LastAutoTp", tick())
        end
    end)
end

-- Superthrow
workspace.ChildAdded:Connect(function(model)
    if model.Name == "GrabParts" then
        local grabPart = model:WaitForChild("GrabPart", 1)
        if grabPart then
            currentGrabPart = grabPart
            grabModel = model
        end
    end
end)

UserInputService.InputBegan:Connect(function(input, gpe)
    if gpe then return end
    if input.UserInputType == Enum.UserInputType.MouseButton3 and superthrowEnabled and currentGrabPart and grabModel then
        local mouse = player:GetMouse()
        local direction = (mouse.Hit.Position - currentGrabPart.Position).Unit
        local bv = Instance.new("BodyVelocity")
        bv.MaxForce = Vector3.new(math.huge, math.huge, math.huge)
        bv.Velocity = direction * 5000 + Vector3.new(0, 2000, 0)
        bv.Parent = currentGrabPart
        for _, part in grabModel:GetChildren() do
            if part:IsA("BasePart") then
                local subBv = Instance.new("BodyVelocity")
                subBv.MaxForce = Vector3.new(math.huge, math.huge, math.huge)
                subBv.Velocity = bv.Velocity
                subBv.Parent = part
                Debris:AddItem(subBv, 0.5)
            end
        end
        Debris:AddItem(bv, 1)
        task.wait(0.1)
        currentGrabPart = nil
        grabModel = nil
    end
end)

player.CharacterAdded:Connect(function()
    currentGrabPart = nil
    grabModel = nil
end)

-- FTAP + KICK + SPAM + LEVITATE
local GrabEvents = ReplicatedStorage:WaitForChild("GrabEvents", 8)
local CreateGrabLine   = GrabEvents and GrabEvents:FindFirstChild("CreateGrabLine")
local SetNetworkOwner  = GrabEvents and GrabEvents:FindFirstChild("SetNetworkOwner")
local ExtendGrabLine   = GrabEvents and GrabEvents:FindFirstChild("ExtendGrabLine")
local EndGrabEarly     = GrabEvents and GrabEvents:FindFirstChild("EndGrabEarly")
local DestroyGrabLine  = GrabEvents and GrabEvents:FindFirstChild("DestoryGrabLine")

local selectedPlayer = nil
local isLooping = false
local loopConn = nil
local kickSpamConn = nil
local kickTarget = nil
local spamGrabEnabled = false
local spamGrabConn = nil

-- Levitate
local levitateConn = nil
local currentlyLevitating = {}   -- part → true
local isCleaningUpLevitate = false

local farPartsPool = {}
local lastPoolRefresh = 0
local POOL_REFRESH_INTERVAL = 6

local function refreshFarPartsPool()
    local now = tick()
    if now - lastPoolRefresh < POOL_REFRESH_INTERVAL then return end
    lastPoolRefresh = now
    farPartsPool = {}
    local myRoot = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
    if not myRoot then return end
    local myPos = myRoot.Position
    local count = 0
    for _, obj in ipairs(workspace:GetDescendants()) do
        if count >= 100 then break end
        if obj:IsA("BasePart") and not obj:IsDescendantOf(player.Character) then
            local dist = (myPos - obj.Position).Magnitude
            if dist >= 600 and dist <= 750 then
                table.insert(farPartsPool, obj)
                count = count + 1
            end
        end
    end
end

local function trySpamRandomFarPart()
    if not spamGrabEnabled then return end
    refreshFarPartsPool()
    if #farPartsPool == 0 then task.wait(1) return end
    local targetPart = farPartsPool[math.random(1, #farPartsPool)]
    pcall(function() CreateGrabLine:FireServer(targetPart, targetPart.CFrame) end)
    task.wait(0.018)
    pcall(function() SetNetworkOwner:FireServer(targetPart, targetPart.CFrame) end)
    for _ = 1, math.random(2,4) do
        task.wait(0.012)
        pcall(function() ExtendGrabLine:FireServer() end)
    end
end

local function updateSpamGrab()
    if spamGrabConn then spamGrabConn:Disconnect() spamGrabConn = nil end
    if not spamGrabEnabled then farPartsPool = {} return end
    refreshFarPartsPool()
    spamGrabConn = RunService.Heartbeat:Connect(trySpamRandomFarPart)
end

local function teleportTo(target)
    if not target or not target.Character or not target.Character.PrimaryPart then return end
    local myChar = player.Character
    if not myChar or not myChar.PrimaryPart then return end
    pcall(function()
        myChar.PrimaryPart.CFrame = target.Character.PrimaryPart.CFrame * CFrame.new(0, -6, 0)
    end)
end

local function grabAndFling(root)
    if not root or not CreateGrabLine or not SetNetworkOwner then return end
    pcall(function() CreateGrabLine:FireServer(root, root.CFrame) end)
    task.wait(0.01)
    pcall(function() SetNetworkOwner:FireServer(root, root.CFrame) end)
    task.wait(0.01)
    for _ = 1, 10 do
        pcall(function() ExtendGrabLine:FireServer() end)
        task.wait(0.001)
    end
    local myRoot = player.Character.PrimaryPart
    local dir = (root.Position - myRoot.Position).Unit
    local spin = Vector3.new(math.random(-10,10), math.random(5,12), math.random(-10,10)).Unit
    local bv = Instance.new("BodyVelocity")
    bv.MaxForce = Vector3.new(3e7, 3e7, 3e7)
    bv.Velocity = dir * 180000000000 + Vector3.new(0,12000,0) + spin * 100000000
    bv.Parent = root
    local ba = Instance.new("BodyAngularVelocity")
    ba.MaxTorque = Vector3.new(3e7, 3e7, 3e7)
    ba.AngularVelocity = spin * 5000000000 + Vector3.new(0,8000,0)
    ba.Parent = root
    for _ = 1, 300 do
        task.wait(0.0018)
        root.Velocity = root.Velocity + dir * 1800 + Vector3.new(0,1200,0)
        root.AngularVelocity = root.AngularVelocity + spin * 1000
    end
    task.delay(7, function()
        pcall(function() bv:Destroy() end)
        pcall(function() ba:Destroy() end)
    end)
    task.wait(1)
    pcall(function() EndGrabEarly:FireServer() end)
    task.wait(0.12)
    pcall(function() DestroyGrabLine:FireServer() end)
end

local function startLoop(target)
    if isLooping or not target then return end
    isLooping = true
    loopConn = RunService.Heartbeat:Connect(function()
        if not target or not target.Character or not target.Character.PrimaryPart then
            isLooping = false
            if loopConn then loopConn:Disconnect() end
            return
        end
        local root = target.Character.PrimaryPart
        local hum = target.Character:FindFirstChildOfClass("Humanoid")
        if not hum or hum.Health <= 0 then
            isLooping = false
            if loopConn then loopConn:Disconnect() end
            return
        end
        if root.AssemblyLinearVelocity.Magnitude > 100 then
            isLooping = false
            if loopConn then loopConn:Disconnect() end
            return
        end
        teleportTo(target)
        task.wait(0.5)
        if root and root.Parent and hum and hum.Health > 0 then
            grabAndFling(root)
        end
    end)
end

local function stopLoop()
    if loopConn then loopConn:Disconnect() loopConn = nil end
    isLooping = false
end

local function startKickSpam(target)
    if kickSpamConn then return end
    kickTarget = target
    local initialMyRoot = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
    local initialTargetRoot = target.Character and target.Character:FindFirstChild("HumanoidRootPart")
    if initialMyRoot and initialTargetRoot then
        pcall(function()
            initialMyRoot.CFrame = initialTargetRoot.CFrame * CFrame.new(0, -4, -6) * CFrame.Angles(0, math.pi, 0)
        end)
    end
    local function kickLoop()
        if not kickTarget or not kickTarget.Character then return end
        local targetChar = kickTarget.Character
        local targetRoot = targetChar:FindFirstChild("HumanoidRootPart")
        local myChar = player.Character
        local myRoot = myChar and myChar:FindFirstChild("HumanoidRootPart")
        if not targetRoot or not myRoot then return end
        pcall(function() EndGrabEarly:FireServer() end)
        pcall(function() DestroyGrabLine:FireServer() end)
        pcall(function() CreateGrabLine:FireServer(targetRoot, targetRoot.CFrame) end)
        pcall(function() SetNetworkOwner:FireServer(targetRoot, targetRoot.CFrame) end)
        pcall(function()
            targetRoot.CFrame = myRoot.CFrame * CFrame.new(0, 19, 0)
            targetRoot.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
            myRoot.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
            myRoot.AssemblyAngularVelocity = Vector3.new(0, 0, 0)
        end)
    end
    kickSpamConn = RunService.Heartbeat:Connect(kickLoop)
end

local function stopKickSpam()
    if kickSpamConn then kickSpamConn:Disconnect() kickSpamConn = nil end
    kickTarget = nil
    pcall(function() EndGrabEarly:FireServer() end)
    pcall(function() DestroyGrabLine:FireServer() end)
end

-- LEVITATE LOGIC (FIXED)
local function isValidLevitateTarget(part)
    if not part or not part:IsA("BasePart") then return false end
    if part:IsDescendantOf(player.Character) then return false end
    if part.Parent and part.Parent:FindFirstChildOfClass("Humanoid") then
        if part.Name ~= "HumanoidRootPart" and part.Name ~= "Torso" and part.Name ~= "UpperTorso" then
            return false
        end
    end
    return true
end

local function startLevitateOn(part)
    if currentlyLevitating[part] or isCleaningUpLevitate then return end
    currentlyLevitating[part] = true

    task.spawn(function()
        pcall(function() CreateGrabLine:FireServer(part, part.CFrame) end)
        task.wait(0.018)
        pcall(function() SetNetworkOwner:FireServer(part, part.CFrame) end)
        task.wait(0.018)
        for _ = 1, 5 do
            task.wait(0.01)
            pcall(function() ExtendGrabLine:FireServer() end)
        end

        local bv = Instance.new("BodyVelocity")
        bv.MaxForce = Vector3.new(1400000, 3500000, 1400000)
        bv.Velocity = Vector3.new(0, 10, 0)
        bv.Parent = part

        while currentlyLevitating[part] and part and part.Parent and levitateEnabled do
            local up = 7 + math.random() * 9
            local swayX = (math.random() - 0.5) * 4
            local swayZ = (math.random() - 0.5) * 4
            bv.Velocity = Vector3.new(swayX, up, swayZ)
            task.wait(0.22 + math.random() * 0.16)
        end

        if bv and bv.Parent then bv:Destroy() end
        currentlyLevitating[part] = nil
    end)
end

local function stopAllLevitations()
    if isCleaningUpLevitate then return end
    isCleaningUpLevitate = true

    local partsToClean = {}
    for part in pairs(currentlyLevitating) do
        table.insert(partsToClean, part)
    end

    for _, part in ipairs(partsToClean) do
        task.spawn(function()
            pcall(function() EndGrabEarly:FireServer() end)
            task.wait(0.12)
            pcall(function() DestroyGrabLine:FireServer() end)
        end)
        if currentlyLevitating[part] then
            currentlyLevitating[part] = nil
        end
        task.wait(0.06)  -- spacing to avoid rate limits
    end

    task.wait(0.8)
    isCleaningUpLevitate = false
end

local function updateLevitate()
    if levitateConn then
        levitateConn:Disconnect()
        levitateConn = nil
    end

    if not levitateEnabled then
        stopAllLevitations()
        return
    end

    levitateConn = RunService.Heartbeat:Connect(function()
        if not levitateEnabled then return end
        local myRoot = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
        if not myRoot then return end

        local already = {}
        for p in pairs(currentlyLevitating) do already[p] = true end

        for _, part in ipairs(workspace:GetPartBoundsInRadius(myRoot.Position, 19)) do
            if already[part] then continue end
            if not isValidLevitateTarget(part) then continue end
            startLevitateOn(part)
        end
    end)
end

player.CharacterAdded:Connect(function(newChar)
    hrp = newChar:WaitForChild("HumanoidRootPart", 8)
    if kickTarget and kickSpamConn then
        task.delay(1, function()
            if kickSpamConn then startKickSpam(kickTarget) end
        end)
    end
    if spamGrabEnabled then
        task.delay(1.5, function()
            if spamGrabEnabled then refreshFarPartsPool() end
        end)
    end
end)

-- GUI 1 – BLITZ HUB
local sg1 = Instance.new("ScreenGui")
sg1.Name = "BlitzUltimate"
sg1.ResetOnSpawn = false
sg1.DisplayOrder = 9999
sg1.ZIndexBehavior = Enum.ZIndexBehavior.Global
sg1.Parent = player:WaitForChild("PlayerGui")

local main = Instance.new("Frame")
main.Size = UDim2.new(0,350,0,500)
main.Position = UDim2.new(0.5,-175,0.5,-250)
main.BackgroundColor3 = Color3.fromRGB(18,18,28)
main.BorderSizePixel = 0
main.ClipsDescendants = true
main.Parent = sg1

local corner = Instance.new("UICorner"); corner.CornerRadius = UDim.new(0,16); corner.Parent = main
local stroke = Instance.new("UIStroke"); stroke.Color = Color3.fromRGB(0,200,255); stroke.Thickness = 2.5; stroke.Transparency = 0.4; stroke.Parent = main

local titleBar = Instance.new("Frame")
titleBar.Size = UDim2.new(1,0,0,50)
titleBar.BackgroundColor3 = Color3.fromRGB(25,25,40)
titleBar.BorderSizePixel = 0
titleBar.Parent = main

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1,0,1,0)
title.BackgroundTransparency = 1
title.Text = "🚀 BLITZ ULTIMATE HUB + FTAP COMBINED"
title.TextColor3 = Color3.fromRGB(0,220,255)
title.TextSize = 22
title.Font = Enum.Font.GothamBlack
title.Parent = titleBar

local scroll = Instance.new("ScrollingFrame")
scroll.Size = UDim2.new(1,-20,1,-70)
scroll.Position = UDim2.new(0,10,0,60)
scroll.BackgroundTransparency = 1
scroll.ScrollBarThickness = 6
scroll.ScrollBarImageColor3 = Color3.fromRGB(0,180,255)
scroll.CanvasSize = UDim2.new(0,0,0,0)
scroll.Parent = main

local uiList = Instance.new("UIListLayout")
uiList.Padding = UDim.new(0,12)
uiList.SortOrder = Enum.SortOrder.LayoutOrder
uiList.Parent = scroll

uiList:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
    scroll.CanvasSize = UDim2.new(0,0,0, uiList.AbsoluteContentSize.Y + 30)
end)

-- dragging
local dragging, dragStart, startPos
main.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        dragging = true
        dragStart = input.Position
        startPos = main.Position
        input.Changed:Connect(function() if input.UserInputState == Enum.UserInputState.End then dragging = false end end)
    end
end)

main.InputChanged:Connect(function(input)
    if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
        local delta = input.Position - dragStart
        main.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
    end
end)

local function createToggle(name, getState, toggleFunc)
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(1,-20,0,52)
    btn.BackgroundColor3 = Color3.fromRGB(35,35,55)
    btn.BorderSizePixel = 0
    btn.AutoButtonColor = false
    btn.TextColor3 = Color3.fromRGB(220,220,255)
    btn.TextSize = 18
    btn.Font = Enum.Font.GothamSemibold
    btn.Parent = scroll

    local bc = Instance.new("UICorner"); bc.CornerRadius = UDim.new(0,12); bc.Parent = btn
    local bs = Instance.new("UIStroke"); bs.Color = Color3.fromRGB(0,180,255); bs.Thickness = 1.8; bs.Transparency = 0.5; bs.Parent = btn

    local function refresh()
        local on = getState()
        btn.Text = name .. ": " .. (on and "ON" or "OFF")
        btn.BackgroundColor3 = on and Color3.fromRGB(0,180,100) or Color3.fromRGB(35,35,55)
    end
    refresh()

    btn.MouseEnter:Connect(function()
        TweenService:Create(btn, TweenInfo.new(0.22), {BackgroundColor3 = getState() and Color3.fromRGB(20,200,120) or Color3.fromRGB(50,50,75)}):Play()
    end)
    btn.MouseLeave:Connect(refresh)

    btn.MouseButton1Click:Connect(function()
        TweenService:Create(btn, TweenInfo.new(0.08), {BackgroundColor3 = Color3.fromRGB(0,140,255)}):Play()
        task.delay(0.12, function() toggleFunc() refresh() end)
    end)
    return btn
end

local function createSpeedSlider()
    local frame = Instance.new("Frame")
    frame.Size = UDim2.new(1,-20,0,70)
    frame.BackgroundTransparency = 1
    frame.Parent = scroll

    local label = Instance.new("TextLabel")
    label.Size = UDim2.new(1,0,0,30)
    label.BackgroundTransparency = 1
    label.Text = "Speed × " .. string.format("%.1f", speedMultiplier)
    label.TextColor3 = Color3.fromRGB(220,220,255)
    label.TextSize = 18
    label.Font = Enum.Font.GothamSemibold
    label.Parent = frame

    local sliderBg = Instance.new("Frame")
    sliderBg.Size = UDim2.new(1,0,0,20)
    sliderBg.Position = UDim2.new(0,0,0,40)
    sliderBg.BackgroundColor3 = Color3.fromRGB(50,50,70)
    sliderBg.BorderSizePixel = 0
    sliderBg.Parent = frame
    Instance.new("UICorner", sliderBg).CornerRadius = UDim.new(1,0)

    local fill = Instance.new("Frame")
    fill.Size = UDim2.new(speedMultiplier/20, 0, 1,0)
    fill.BackgroundColor3 = Color3.fromRGB(0,180,255)
    fill.BorderSizePixel = 0
    fill.Parent = sliderBg
    Instance.new("UICorner", fill).CornerRadius = UDim.new(1,0)

    local knob = Instance.new("Frame")
    knob.Size = UDim2.new(0,24,0,24)
    knob.Position = UDim2.new(speedMultiplier/20, -12, 0.5, -12)
    knob.BackgroundColor3 = Color3.fromRGB(220,220,255)
    knob.BorderSizePixel = 0
    knob.ZIndex = 2
    knob.Parent = sliderBg
    Instance.new("UICorner", knob).CornerRadius = UDim.new(1,0)

    local draggingSlider = false

    local function updateSlider(x)
        local rel = math.clamp((x - sliderBg.AbsolutePosition.X) / sliderBg.AbsoluteSize.X, 0, 1)
        speedMultiplier = math.clamp(math.round(rel * 200)/10, 1.0, 20.0)
        fill.Size = UDim2.new(rel,0,1,0)
        knob.Position = UDim2.new(rel, -12, 0.5, -12)
        label.Text = "Speed × " .. string.format("%.1f", speedMultiplier)
        if speedBoostEnabled then updateSpeedBoost() end
    end

    sliderBg.InputBegan:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 then
            draggingSlider = true
            updateSlider(i.Position.X)
        end
    end)

    knob.InputBegan:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 then
            draggingSlider = true
            updateSlider(i.Position.X)
        end
    end)

    UserInputService.InputEnded:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 then draggingSlider = false end
    end)

    UserInputService.InputChanged:Connect(function(i)
        if draggingSlider and i.UserInputType == Enum.UserInputType.MouseMovement then
            updateSlider(i.Position.X)
        end
    end)
end

createToggle("🗡️ AntiKick", function() return antikickEnabled end, function() antikickEnabled = not antikickEnabled updateAntikick() end)
createToggle("🎯 Superthrow (MW3)", function() return superthrowEnabled end, function() superthrowEnabled = not superthrowEnabled end)
createToggle("🛡️ Antigrab", function() return antigrabEnabled end, function() antigrabEnabled = not antigrabEnabled updateAntiGrab() end)
createToggle("🚶 TP Walk", function() return tpwalkEnabled end, function() tpwalkEnabled = not tpwalkEnabled updateTPWalk() end)
createToggle("⚡ Speed Boost", function() return speedBoostEnabled end, function() speedBoostEnabled = not speedBoostEnabled updateSpeedBoost() end)
createSpeedSlider()
createToggle("🦘 Inf Jump", function() return infJumpEnabled end, function() infJumpEnabled = not infJumpEnabled updateInfJump() end)
createToggle("🛑 Anti-Void", function() return antiVoidEnabled end, function() antiVoidEnabled = not antiVoidEnabled updateAntiVoid(antiVoidEnabled) end)
createToggle("⚡ Auto TP", function() return autoTpEnabled end, function() autoTpEnabled = not autoTpEnabled updateAutoTp() end)

-- FTAP HUB GUI
local sg2 = Instance.new("ScreenGui")
sg2.Name = "FTapHub"
sg2.DisplayOrder = 10000
sg2.ResetOnSpawn = false
sg2.Parent = player:WaitForChild("PlayerGui")

local mainFrame = Instance.new("Frame")
mainFrame.Size = UDim2.new(0,360,0,640)
mainFrame.Position = UDim2.new(0.5,-180,0.5,-320)
mainFrame.BackgroundColor3 = Color3.fromRGB(12,12,22)
mainFrame.BackgroundTransparency = 0.15
mainFrame.Active = true
mainFrame.Draggable = true
mainFrame.Parent = sg2
Instance.new("UICorner", mainFrame).CornerRadius = UDim.new(0,18)

local title2 = Instance.new("TextLabel")
title2.Size = UDim2.new(1,0,0,55)
title2.BackgroundColor3 = Color3.fromRGB(220,40,130)
title2.BackgroundTransparency = 0.25
title2.Text = "FTap Loop Hub - Combined"
title2.TextColor3 = Color3.new(1,1,1)
title2.TextSize = 22
title2.Font = Enum.Font.GothamBlack
title2.Parent = mainFrame
Instance.new("UICorner", title2).CornerRadius = UDim.new(0,18)

local status = Instance.new("TextLabel")
status.Size = UDim2.new(0.9,0,0,28)
status.Position = UDim2.new(0.05,0,0.10,0)
status.BackgroundTransparency = 1
status.Text = "Status: Ready"
status.TextColor3 = Color3.fromRGB(180,255,180)
status.TextSize = 15
status.Font = Enum.Font.GothamSemibold
status.Parent = mainFrame

local toggleListBtn = Instance.new("TextButton")
toggleListBtn.Size = UDim2.new(0,80,0,38)
toggleListBtn.Position = UDim2.new(0.05,0,0.17,0)
toggleListBtn.BackgroundColor3 = Color3.fromRGB(50,140,255)
toggleListBtn.Text = "📋 LIST"
toggleListBtn.TextColor3 = Color3.new(1,1,1)
toggleListBtn.TextSize = 14
toggleListBtn.Font = Enum.Font.GothamBold
toggleListBtn.Parent = mainFrame
Instance.new("UICorner", toggleListBtn).CornerRadius = UDim.new(0,10)

local stopBtn = Instance.new("TextButton")
stopBtn.Size = UDim2.new(0,80,0,38)
stopBtn.Position = UDim2.new(0.28,0,0.17,0)
stopBtn.BackgroundColor3 = Color3.fromRGB(255,70,70)
stopBtn.Text = "STOP ALL"
stopBtn.TextColor3 = Color3.new(1,1,1)
stopBtn.TextSize = 14
stopBtn.Font = Enum.Font.GothamBold
stopBtn.Parent = mainFrame
Instance.new("UICorner", stopBtn).CornerRadius = UDim.new(0,10)

local loopBtn = Instance.new("TextButton")
loopBtn.Size = UDim2.new(0.9,0,0,65)
loopBtn.Position = UDim2.new(0.05,0,0.25,0)
loopBtn.BackgroundColor3 = Color3.fromRGB(180,60,255)
loopBtn.Text = "START LOOP\n(TP → 0.5s → GRAB+FLING)"
loopBtn.TextColor3 = Color3.new(1,1,1)
loopBtn.TextSize = 17
loopBtn.Font = Enum.Font.GothamBold
loopBtn.Parent = mainFrame
Instance.new("UICorner", loopBtn).CornerRadius = UDim.new(0,14)

local kickSpamBtn = Instance.new("TextButton")
kickSpamBtn.Size = UDim2.new(0.9,0,0,65)
kickSpamBtn.Position = UDim2.new(0.05,0,0.38,0)
kickSpamBtn.BackgroundColor3 = Color3.fromRGB(255,70,40)
kickSpamBtn.Text = "START INFINITE KICK SPAM\n(19 studs lift)"
kickSpamBtn.TextColor3 = Color3.new(1,1,1)
kickSpamBtn.TextSize = 17
kickSpamBtn.Font = Enum.Font.GothamBold
kickSpamBtn.Parent = mainFrame
Instance.new("UICorner", kickSpamBtn).CornerRadius = UDim.new(0,14)

local spamGrabBtn = Instance.new("TextButton")
spamGrabBtn.Size = UDim2.new(0.9,0,0,65)
spamGrabBtn.Position = UDim2.new(0.05,0,0.51,0)
spamGrabBtn.BackgroundColor3 = Color3.fromRGB(200,90,255)
spamGrabBtn.Text = "SPAM GRAB\n(600-750 studs random)"
spamGrabBtn.TextColor3 = Color3.new(1,1,1)
spamGrabBtn.TextSize = 17
spamGrabBtn.Font = Enum.Font.GothamBold
spamGrabBtn.Parent = mainFrame
Instance.new("UICorner", spamGrabBtn).CornerRadius = UDim.new(0,14)

local levitateBtn = Instance.new("TextButton")
levitateBtn.Size = UDim2.new(0.9,0,0,65)
levitateBtn.Position = UDim2.new(0.05,0,0.64,0)
levitateBtn.BackgroundColor3 = Color3.fromRGB(40,220,180)
levitateBtn.Text = "LEVITATE\n(19 studs radius)"
levitateBtn.TextColor3 = Color3.new(1,1,1)
levitateBtn.TextSize = 17
levitateBtn.Font = Enum.Font.GothamBold
levitateBtn.Parent = mainFrame
Instance.new("UICorner", levitateBtn).CornerRadius = UDim.new(0,14)

local listFrame = Instance.new("ScrollingFrame")
listFrame.Size = UDim2.new(0.9,0,0.28,0)
listFrame.Position = UDim2.new(0.05,0,0.72,0)
listFrame.BackgroundTransparency = 0.5
listFrame.BackgroundColor3 = Color3.fromRGB(18,18,35)
listFrame.BorderSizePixel = 0
listFrame.ScrollBarThickness = 5
listFrame.Visible = false
listFrame.Parent = mainFrame

local listLayout = Instance.new("UIListLayout")
listLayout.Padding = UDim.new(0,6)
listLayout.SortOrder = Enum.SortOrder.Name
listLayout.Parent = listFrame

local listVisible = false

local function updatePlayerList()
    for _, child in listFrame:GetChildren() do
        if child:IsA("GuiButton") then child:Destroy() end
    end
    local myChar = player.Character
    if not myChar or not myChar.PrimaryPart then return end
    local myPos = myChar.PrimaryPart.Position
    for _, p in Players:GetPlayers() do
        if p == player or not p.Character or not p.Character.PrimaryPart then continue end
        local dist = math.floor((myPos - p.Character.PrimaryPart.Position).Magnitude)
        local speed = p.Character.PrimaryPart.AssemblyLinearVelocity.Magnitude
        local hum = p.Character:FindFirstChildOfClass("Humanoid")
        local alive = hum and hum.Health > 0
        local btn = Instance.new("TextButton")
        btn.Size = UDim2.new(1,0,0,38)
        btn.BackgroundColor3 = (selectedPlayer == p) and Color3.fromRGB(70,130,255) or Color3.fromRGB(25,30,50)
        btn.Text = p.Name .. " • " .. dist .. "m • " .. math.floor(speed) .. "s" .. (alive and "" or " [DEAD]")
        btn.TextColor3 = (not alive or speed > 100) and Color3.fromRGB(255,120,120) or Color3.new(1,1,1)
        btn.TextSize = 14
        btn.Font = Enum.Font.GothamSemibold
        btn.TextXAlignment = Enum.TextXAlignment.Left
        btn.Parent = listFrame
        Instance.new("UICorner", btn).CornerRadius = UDim.new(0,10)
        btn.MouseButton1Click:Connect(function()
            selectedPlayer = p
            updatePlayerList()
        end)
    end
end

toggleListBtn.MouseButton1Click:Connect(function()
    listVisible = not listVisible
    listFrame.Visible = listVisible
    toggleListBtn.Text = listVisible and "❌ HIDE" or "📋 LIST"
    if listVisible then updatePlayerList() end
end)

loopBtn.MouseButton1Click:Connect(function()
    if not selectedPlayer then
        status.Text = "Select player first!"
        task.delay(2, function() status.Text = "Status: Ready" end)
        return
    end
    if isLooping then
        stopLoop()
        loopBtn.Text = "START LOOP\n(TP → 0.5s → GRAB+FLING)"
        status.Text = "Status: Idle"
        status.TextColor3 = Color3.fromRGB(180,255,180)
    else
        startLoop(selectedPlayer)
        loopBtn.Text = "STOP LOOP"
        status.Text = "Loop active: " .. selectedPlayer.Name
        status.TextColor3 = Color3.fromRGB(255,220,100)
    end
end)

kickSpamBtn.MouseButton1Click:Connect(function()
    if not selectedPlayer then
        status.Text = "Select player first!"
        task.delay(2, function() status.Text = "Status: Ready" end)
        return
    end
    startKickSpam(selectedPlayer)
    status.Text = "Infinite kick spam started"
    status.TextColor3 = Color3.fromRGB(255,140,100)
end)

spamGrabBtn.MouseButton1Click:Connect(function()
    spamGrabEnabled = not spamGrabEnabled
    updateSpamGrab()
    spamGrabBtn.BackgroundColor3 = spamGrabEnabled and Color3.fromRGB(140,40,220) or Color3.fromRGB(200,90,255)
    spamGrabBtn.Text = spamGrabEnabled and "FAR RANDOM SPAM ACTIVE\n(600-750 studs)" or "SPAM GRAB\n(600-750 studs random)"
    status.Text = spamGrabEnabled and "Random far spam active" or "Spam stopped"
    status.TextColor3 = spamGrabEnabled and Color3.fromRGB(220,140,255) or Color3.fromRGB(180,255,180)
    task.delay(3, function()
        if status.Text:find("stopped") or status.Text == "Status: Ready" then
            status.Text = "Status: Ready"
            status.TextColor3 = Color3.fromRGB(180,255,180)
        end
    end)
end)

levitateBtn.MouseButton1Click:Connect(function()
    levitateEnabled = not levitateEnabled
    updateLevitate()
    levitateBtn.BackgroundColor3 = levitateEnabled and Color3.fromRGB(20,180,140) or Color3.fromRGB(40,220,180)
    levitateBtn.Text = levitateEnabled and "LEVITATING ACTIVE\n(19 studs)" or "LEVITATE\n(19 studs radius)"
    status.Text = levitateEnabled and "Levitate ON" or "Levitate OFF → releasing..."
    status.TextColor3 = levitateEnabled and Color3.fromRGB(100,255,220) or Color3.fromRGB(255,180,180)
    if not levitateEnabled then
        task.delay(1.5, function()
            if not levitateEnabled then
                status.Text = "Status: Ready"
                status.TextColor3 = Color3.fromRGB(180,255,180)
            end
        end)
    end
end)

stopBtn.MouseButton1Click:Connect(function()
    stopLoop()
    stopKickSpam()
    spamGrabEnabled = false
    updateSpamGrab()
    levitateEnabled = false
    updateLevitate()
    loopBtn.Text = "START LOOP\n(TP → 0.5s → GRAB+FLING)"
    status.Text = "Status: Idle"
    status.TextColor3 = Color3.fromRGB(180,255,180)
end)

task.spawn(function()
    while task.wait(0.6) do
        if listVisible then updatePlayerList() end
    end
end)

Players.PlayerRemoving:Connect(function(p)
    if selectedPlayer == p then
        stopLoop()
        stopKickSpam()
    end
    if listVisible then updatePlayerList() end
end)

print("ULTIMATE HUB + FIXED LEVITATE TOGGLE loaded - now properly releases on OFF")
