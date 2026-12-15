-- ============================================================
-- ЛИДЕРБОРД
-- ============================================================
local function loadLeaderboard()
    local ok, data = pcall(function()
        if readfile then
            local raw = readfile("ExsutClub_Leaderboard.json")
            if raw and raw ~= "" then return HttpService:JSONDecode(raw) end
        end
        return nil
    end)
    if ok and type(data) == "table" then leaderboardData = data else leaderboardData = {} end
    if type(leaderboardData.totalCoins) == "number" then totalCoins = leaderboardData.totalCoins else totalCoins = 0 end
    if type(leaderboardData.dailyCoins) == "table" then dailyCoins = leaderboardData.dailyCoins else dailyCoins = {} end
end
local function saveLeaderboard()
    pcall(function()
        if writefile then
            leaderboardData.totalCoins = totalCoins
            leaderboardData.dailyCoins = dailyCoins
            writefile("ExsutClub_Leaderboard.json", HttpService:JSONEncode(leaderboardData))
        end
    end)
end
local function updateLeaderboardEntry(name, coins)
    if not leaderboardData[name] or type(leaderboardData[name]) ~= "number" then leaderboardData[name] = 0 end
    leaderboardData[name] = leaderboardData[name] + coins
    totalCoins = totalCoins + coins
    local day = os.date("%Y-%m-%d")
    dailyCoins[day] = (dailyCoins[day] or 0) + coins
    saveLeaderboard()
end
loadLeaderboard()
local function getTop10()
    local arr = {}
    for name, coins in pairs(leaderboardData) do
        if type(coins) == "number" then table.insert(arr, {Name = name, Coins = coins}) end
    end
    table.sort(arr, function(a, b) return a.Coins > b.Coins end)
    local top = {}
    for i = 1, math.min(10, #arr) do top[i] = arr[i] end
    return top
end
task.spawn(function() while true do task.wait(3600); saveLeaderboard() end end)

-- ============================================================
-- РОЛИ
-- ============================================================
local function detectRole(plr)
    if roleCache[plr] then return roleCache[plr] end
    if not plr.Character then return "Innocent" end
    local attrRole = plr:GetAttribute("Role") or plr.Character:GetAttribute("Role")
    if attrRole then
        local roleStr = tostring(attrRole):lower()
        if roleStr:find("murder") then roleCache[plr] = "Murderer"; return "Murderer" end
        if roleStr:find("sheriff") then roleCache[plr] = "Sheriff"; return "Sheriff" end
    end
    for _, container in ipairs({plr.Character, plr:FindFirstChild("Backpack")}) do
        if container then
            for _, t2 in ipairs(container:GetChildren()) do
                if t2:IsA("Tool") then
                    local name = t2.Name:lower()
                    if name:find("knife") then roleCache[plr] = "Murderer"; return "Murderer" end
                    if name:find("gun") or name:find("revolver") then roleCache[plr] = "Sheriff"; return "Sheriff" end
                end
            end
        end
    end
    roleCache[plr] = "Innocent"
    return "Innocent"
end
local function cleanHighlights(tbl)
    for obj, hl in pairs(tbl) do
        if not obj or not obj.Parent then
            if hl and hl.Parent then hl:Destroy() end
            tbl[obj] = nil
        end
    end
end
LP.CharacterAdded:Connect(function(char)
    roleCache = {}; collected = {}; antiMurdererCooldown = 0; lastHrpPos = Vector3.new(0, 0, 0)
    deathsCount = deathsCount + 1
    char:WaitForChild("HumanoidRootPart", 5)
end)

-- ============================================================
-- ESP
-- ============================================================
task.spawn(function()
    while true do
        task.wait(0.5)
        if CONFIG.ESP_Players or CONFIG.ESP_Coins then
            for _, plr in ipairs(Players:GetPlayers()) do
                if plr ~= LP and plr.Character then
                    local role = detectRole(plr)
                    local show = false
                    local color = Color3.fromRGB(255, 255, 255)
                    if CONFIG.ESP_Players and (role == "Murderer" or role == "Sheriff") then
                        show = true
                        if role == "Murderer" then color = Color3.fromRGB(255, 0, 0)
                        elseif role == "Sheriff" then color = Color3.fromRGB(0, 170, 255) end
                    end
                    if show then
                        if not highlights[plr] or not highlights[plr].Parent then
                            if highlights[plr] then highlights[plr]:Destroy() end
                            local hl = Instance.new("Highlight")
                            hl.Adornee = plr.Character
                            hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
                            hl.Parent = plr.Character
                            highlights[plr] = hl
                        end
                        highlights[plr].FillColor = color
                    else
                        if highlights[plr] then highlights[plr]:Destroy(); highlights[plr] = nil end
                    end
                else
                    if highlights[plr] then highlights[plr]:Destroy(); highlights[plr] = nil end
                end
            end
            cleanHighlights(highlights)
        end
        if CONFIG.ExsutTags then
            for _, plr in ipairs(Players:GetPlayers()) do
                if plr ~= LP and plr.Character then
                    local isExsut = plr:GetAttribute("ExsutUser")
                    local head = plr.Character:FindFirstChild("Head")
                    if isExsut and head and not tagGuis[plr] then
                        local bg = Instance.new("BillboardGui")
                        bg.Name = "ExsutTag"; bg.Size = UDim2.new(0, 150, 0, 30); bg.StudsOffset = Vector3.new(0, 2.5, 0); bg.AlwaysOnTop = true; bg.Parent = head
                        local lbl = Instance.new("TextLabel", bg)
                        lbl.Size = UDim2.new(1, 0, 1, 0); lbl.BackgroundTransparency = 1; lbl.Text = "❄ ExsutClub User"
                        lbl.TextColor3 = Color3.fromRGB(255, 50, 50); lbl.Font = Enum.Font.GothamBold; lbl.TextSize = 14
                        tagGuis[plr] = bg
                    elseif not isExsut and tagGuis[plr] then
                        tagGuis[plr]:Destroy(); tagGuis[plr] = nil
                    end
                end
            end
        else
            for plr, bg in pairs(tagGuis) do bg:Destroy(); tagGuis[plr] = nil end
        end
    end
end)

-- ============================================================
-- АИМ, KILLAURA, GODMODE, HITBOX
-- ============================================================
RunService.RenderStepped:Connect(function()
    local myHrp = LP.Character and LP.Character:FindFirstChild("HumanoidRootPart")
    if not myHrp then return end
    local target = nil
    local shortestDist = 500
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LP and plr.Character then
            local role = detectRole(plr)
            local isTarget = (role == "Sheriff" and CONFIG.AimbotSheriff) or (role == "Murderer" and CONFIG.AimbotMurderer)
            if isTarget then
                local hrp = plr.Character:FindFirstChild("HumanoidRootPart")
                if hrp and (hrp.Position - myHrp.Position).Magnitude < shortestDist then
                    shortestDist = (hrp.Position - myHrp.Position).Magnitude
                    target = hrp
                end
            end
        end
    end
    if target then
        workspace.CurrentCamera.CFrame = CFrame.new(workspace.CurrentCamera.CFrame.Position, target.Position)
    end
end)

RunService.Heartbeat:Connect(function()
    if not CONFIG.KillAura then return end
    local char = LP.Character
    if not char then return end
    if detectRole(LP) ~= "Murderer" then return end
    local myHrp = char:FindFirstChild("HumanoidRootPart")
    if not myHrp then return end
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LP and plr.Character then
            local thrp = plr.Character:FindFirstChild("HumanoidRootPart")
            if thrp and (thrp.Position - myHrp.Position).Magnitude < 20 then
                local knife = nil
                for _, tool in ipairs(char:GetChildren()) do
                    if tool:IsA("Tool") and tool.Name:lower():find("knife") then knife = tool; break end
                end
                if knife then pcall(function() knife:Activate() end) end
            end
        end
    end
end)

RunService.Heartbeat:Connect(function()
    if not CONFIG.GodMode then return end
    local hum = LP.Character and LP.Character:FindFirstChildOfClass("Humanoid")
    if hum then hum.Health = hum.MaxHealth end
end)

RunService.Heartbeat:Connect(function()
    if CONFIG.BigHitbox then
        local char = LP.Character
        if char then
            for _, p in ipairs(char:GetDescendants()) do
                if p:IsA("BasePart") then
                    if not originalSizes[p] then originalSizes[p] = {Size = p.Size, Transparency = p.Transparency} end
                    p.Size = Vector3.new(8, 8, 8); p.Transparency = 0.3
                end
            end
        end
    else
        for p, orig in pairs(originalSizes) do
            if p and p.Parent then p.Size = orig.Size; p.Transparency = orig.Transparency end
            originalSizes[p] = nil
        end
    end
end)

task.spawn(function()
    while true do
        task.wait(0.3)
        if CONFIG.GunGrabber then
            local hrp = LP.Character and LP.Character:FindFirstChild("HumanoidRootPart")
            if hrp then
                for _, obj in ipairs(workspace:GetDescendants()) do
                    if obj:IsA("Tool") and (obj.Name:lower():find("gun") or obj.Name:lower():find("revolver")) then
                        if obj:FindFirstChild("Handle") and (obj.Handle.Position - hrp.Position).Magnitude < 200 then
                            hrp.CFrame = obj.Handle.CFrame + Vector3.new(0, 3, 0); break
                        end
                    end
                end
            end
        end
    end
end)

UIS.JumpRequest:Connect(function()
    if CONFIG.InfiniteJump then
        local char = LP.Character
        if char then
            local hum = char:FindFirstChildOfClass("Humanoid")
            if hum then hum:ChangeState(Enum.HumanoidStateType.Jumping) end
        end
    end
end)

RunService.Stepped:Connect(function()
    if not LP.Character then return end
    if CONFIG.Noclip or CONFIG.Fly then
        for _, p in ipairs(LP.Character:GetDescendants()) do
            if p:IsA("BasePart") then p.CanCollide = false end
        end
    end
    if CONFIG.SpeedHack then
        local hum = LP.Character:FindFirstChildOfClass("Humanoid")
        if hum then hum.WalkSpeed = 50 end
    end
end)

RunService.RenderStepped:Connect(function()
    if not CONFIG.Fly then
        if manualVel then manualVel:Destroy(); manualVel = nil end
        return
    end
    local hrp = LP.Character and LP.Character:FindFirstChild("HumanoidRootPart")
    if not hrp then return end
    if not manualVel then
        manualVel = Instance.new("BodyVelocity")
        manualVel.MaxForce = Vector3.new(math.huge, math.huge, math.huge)
        manualVel.Parent = hrp
    end
    local camera = workspace.CurrentCamera
    local dir = Vector3.new()
    if UIS:IsKeyDown(Enum.KeyCode.W) then dir = dir + camera.CFrame.LookVector end
    if UIS:IsKeyDown(Enum.KeyCode.S) then dir = dir - camera.CFrame.LookVector end
    if UIS:IsKeyDown(Enum.KeyCode.A) then dir = dir - camera.CFrame.RightVector end
    if UIS:IsKeyDown(Enum.KeyCode.D) then dir = dir + camera.CFrame.RightVector end
    if UIS:IsKeyDown(Enum.KeyCode.Space) then dir = dir + Vector3.new(0, 1, 0) end
    if UIS:IsKeyDown(Enum.KeyCode.LeftControl) then dir = dir - Vector3.new(0, 1, 0) end
    manualVel.Velocity = dir.Magnitude > 0 and dir.Unit * CONFIG.Speed or Vector3.new(0, 0, 0)
end)

-- ============================================================
-- ANTI-AFK, ANTI-KNOCKBACK, ANTI-MURDERER
-- ============================================================
LP.Idled:Connect(function()
    if CONFIG.AntiAFK then
        pcall(function()
            VirtualUser:CaptureController()
            VirtualUser:ClickButton2(Vector2.new())
        end)
    end
end)

task.spawn(function()
    while true do
        task.wait(10)
        if CONFIG.AntiAFK then
            local char = LP.Character
            if char then
                local hum = char:FindFirstChildOfClass("Humanoid")
                if hum then hum.Jump = true end
                pcall(function()
                    VirtualUser:CaptureController()
                    VirtualUser:ClickButton2(Vector2.new())
                end)
                local camera = workspace.CurrentCamera
                if camera then camera.CFrame = camera.CFrame * CFrame.Angles(0, math.rad(5), 0) end
            end
        end
    end
end)

RunService.Heartbeat:Connect(function()
    if not CONFIG.AutoKnockback then return end
    local char = LP.Character
    if not char then return end
    local hrp = char:FindFirstChild("HumanoidRootPart")
    if not hrp then return end
    if not CONFIG.Fly then
        local vel = hrp.AssemblyLinearVelocity
        if vel.Magnitude > CONFIG.Speed * 1.2 and vel.Y > -15 then
            hrp.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
        end
    end
end)

RunService.Heartbeat:Connect(function()
    if not CONFIG.AntiMurderer then return end
    local now = tick()
    if now - antiMurdererCooldown < 0.2 or detectRole(LP) ~= "Innocent" then return end
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LP and plr.Character and detectRole(plr) == "Murderer" then
            local myHrp = LP.Character and LP.Character:FindFirstChild("HumanoidRootPart")
            local murderHrp = plr.Character:FindFirstChild("HumanoidRootPart")
            if myHrp and murderHrp and (myHrp.Position - murderHrp.Position).Magnitude < 40 then
                antiMurdererCooldown = now
                local bv = myHrp:FindFirstChild("AntiMurdererBV")
                if not bv then
                    bv = Instance.new("BodyVelocity")
                    bv.Name = "AntiMurdererBV"
                    bv.MaxForce = Vector3.new(math.huge, math.huge, math.huge)
                    bv.Parent = myHrp
                end
                local escapeDir = (myHrp.Position - murderHrp.Position).Unit
                bv.Velocity = escapeDir * 50
                task.delay(0.3, function() if bv and bv.Parent then bv:Destroy() end end)
            end
        end
    end
end)

-- ============================================================
-- FOV + СНЕГ (без изменений)
-- ============================================================
task.spawn(function()
    while true do
        task.wait(0.3)
        if CONFIG.FOVEnabled then
            if not fovFrame or not fovFrame.Parent then
                local pgui = LP:FindFirstChild("PlayerGui")
                if pgui then
                    fovFrame = Instance.new("Frame")
                    fovFrame.Name = "ExsutFOV"
                    fovFrame.Size = UDim2.new(0, CONFIG.FOVSize, 0, CONFIG.FOVSize)
                    fovFrame.Position = UDim2.new(0.5, -CONFIG.FOVSize / 2, 0.5, -CONFIG.FOVSize / 2)
                    fovFrame.BackgroundTransparency = 1
                    fovFrame.ZIndex = 100
                    fovFrame.Parent = pgui
                    Instance.new("UICorner", fovFrame).CornerRadius = UDim.new(1, 0)
                    fovStroke = Instance.new("UIStroke", fovFrame)
                    fovStroke.Color = CONFIG.FOVColor
                    fovStroke.Transparency = CONFIG.FOVTransparency
                    fovStroke.Thickness = 2
                end
            end
        elseif fovFrame then
            fovFrame:Destroy(); fovFrame = nil; fovStroke = nil
        end
    end
end)

local function createSnowEmitter()
    if isInLobbyCache then return end
    local char = LP.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    if not hrp then return end
    if snowEmitters[hrp] then return end
    local part = Instance.new("Part")
    part.Name = "ExsutSnowPart"
    part.Size = Vector3.new(60, 1, 60)
    part.Position = hrp.Position + Vector3.new(0, 25, 0)
    part.Anchored = true
    part.CanCollide = false
    part.Transparency = 1
    part.Parent = workspace
    local emitter = Instance.new("ParticleEmitter")
    emitter.Texture = "rbxasset://textures/particles/smoke_main.dds"
    emitter.Color = ColorSequence.new(Color3.fromRGB(255, 255, 255))
    emitter.Size = NumberSequence.new(0.6)
    emitter.Transparency = NumberSequence.new(0.2)
    emitter.Lifetime = NumberRange.new(3, 6)
    emitter.Rate = 80
    emitter.Speed = NumberRange.new(3, 6)
    emitter.SpreadAngle = Vector2.new(30, 30)
    emitter.Acceleration = Vector3.new(0, -2, 0)
    emitter.Parent = part
    snowEmitters[hrp] = part
end

task.spawn(function()
    while true do
        task.wait(1)
        if CONFIG.SnowOnMap and not isInLobbyCache then
            createSnowEmitter()
            local char = LP.Character
            local hrp = char and char:FindFirstChild("HumanoidRootPart")
            if hrp then
                for h, part in pairs(snowEmitters) do
                    if h == hrp and part.Parent then
                        part.Position = hrp.Position + Vector3.new(0, 25, 0)
                    elseif h ~= hrp then
                        part:Destroy(); snowEmitters[h] = nil
                    end
                end
            end
        else
            for h, part in pairs(snowEmitters) do
                if part and part.Parent then part:Destroy() end
                snowEmitters[h] = nil
            end
        end
    end
end)

if CONFIG.AutoSave then
    task.spawn(function()
        while true do
            task.wait(30)
            pcall(function()
                if writefile then
                    writefile("ExsutClub_Config.json", HttpService:JSONEncode(CONFIG))
                end
            end)
        end
    end)
end

-- ============================================================
-- UI ОСНОВА
-- ============================================================
local gui = Instance.new("ScreenGui")
gui.Name = "ExsutClubUI"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.Parent = LP:WaitForChild("PlayerGui")

local openBtn = Instance.new("TextButton")
openBtn.Name = "OpenBtn"
openBtn.Size = UDim2.new(0, 170, 0, 42)
openBtn.Position = UDim2.new(0, 15, 0.5, -21)
openBtn.BackgroundColor3 = Color3.fromRGB(25, 15, 20)
openBtn.BackgroundTransparency = 0.15
openBtn.Text = "ExsutClub | Script"
openBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
openBtn.Font = Enum.Font.GothamBlack
openBtn.TextSize = 14
openBtn.Visible = true
openBtn.Active = true
openBtn.Parent = gui
Instance.new("UICorner", openBtn).CornerRadius = UDim.new(0, 8)
Instance.new("UIStroke", openBtn).Color = Color3.fromRGB(255, 50, 50)
Instance.new("UIStroke", openBtn).Thickness = 2

local draggingBtn = false
local dragStartBtn, startPosBtn
openBtn.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        draggingBtn = true
        dragStartBtn = input.Position
        startPosBtn = openBtn.Position
        input.Changed:Connect(function()
            if input.UserInputState == Enum.UserInputState.End then draggingBtn = false end
        end)
    end
end)
UIS.InputChanged:Connect(function(input)
    if draggingBtn and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
        local delta = input.Position - dragStartBtn
        openBtn.Position = UDim2.new(startPosBtn.X.Scale, startPosBtn.X.Offset + delta.X, startPosBtn.Y.Scale, startPosBtn.Y.Offset + delta.Y)
    end
end)

local main = Instance.new("Frame")
main.Size = UDim2.new(0, 620, 0, 500)
main.Position = UDim2.new(0.5, -310, 0.5, -250)
main.BackgroundColor3 = Color3.fromRGB(18, 15, 25)
main.BackgroundTransparency = 0.05
main.Active = true
main.Draggable = false
main.ClipsDescendants = true
main.Visible = false
main.Parent = gui
Instance.new("UICorner", main).CornerRadius = UDim.new(0, 14)
Instance.new("UIStroke", main).Color = Color3.fromRGB(255, 50, 50)

local draggingMain = false
local dragStartMain, startPosMain
local topBar = Instance.new("Frame")
topBar.Size = UDim2.new(1, 0, 0, 42)
topBar.BackgroundColor3 = Color3.fromRGB(20, 18, 28)
topBar.BackgroundTransparency = 0.35
topBar.ZIndex = 5
topBar.Parent = main
Instance.new("UICorner", topBar).CornerRadius = UDim.new(0, 14)
topBar.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        draggingMain = true
        dragStartMain = input.Position
        startPosMain = main.Position
        input.Changed:Connect(function()
            if input.UserInputState == Enum.UserInputState.End then draggingMain = false end
        end)
    end
end)
UIS.InputChanged:Connect(function(input)
    if draggingMain and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
        local delta = input.Position - dragStartMain
        main.Position = UDim2.new(startPosMain.X.Scale, startPosMain.X.Offset + delta.X, startPosMain.Y.Scale, startPosMain.Y.Offset + delta.Y)
    end
end)

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, -80, 1, 0)
title.Position = UDim2.new(0, 15, 0, 0)
title.BackgroundTransparency = 1
title.Text = t("title")
title.TextColor3 = Color3.fromRGB(255, 255, 255)
title.Font = Enum.Font.GothamBold
title.TextSize = 16
title.TextXAlignment = Enum.TextXAlignment.Left
title.ZIndex = 6
title.Parent = topBar

local closeBtn = Instance.new("TextButton")
closeBtn.Size = UDim2.new(0, 28, 0, 28)
closeBtn.Position = UDim2.new(1, -38, 0, 7)
closeBtn.BackgroundColor3 = Color3.fromRGB(255, 50, 50)
closeBtn.Text = "✕"
closeBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
closeBtn.Font = Enum.Font.GothamBold
closeBtn.TextSize = 14
closeBtn.ZIndex = 6
closeBtn.Parent = topBar
Instance.new("UICorner", closeBtn).CornerRadius = UDim.new(0, 6)

closeBtn.MouseButton1Click:Connect(function() main.Visible = false; openBtn.Visible = true end)
openBtn.MouseButton1Click:Connect(function() main.Visible = true; openBtn.Visible = false end)

local sidebar = Instance.new("Frame")
sidebar.Size = UDim2.new(0, 150, 1, -142)
sidebar.Position = UDim2.new(0, 0, 0, 42)
sidebar.BackgroundColor3 = Color3.fromRGB(20, 18, 28)
sidebar.BackgroundTransparency = 0.3
sidebar.ZIndex = 5
sidebar.Parent = main
Instance.new("UICorner", sidebar).CornerRadius = UDim.new(0, 10)

local sidebarLayout = Instance.new("UIListLayout")
sidebarLayout.Padding = UDim.new(0, 5)
sidebarLayout.SortOrder = Enum.SortOrder.LayoutOrder
sidebarLayout.Parent = sidebar
Instance.new("UIPadding", sidebar).PaddingTop = UDim.new(0, 10)

local content = Instance.new("Frame")
content.Size = UDim2.new(1, -160, 1, -150)
content.Position = UDim2.new(0, 150, 0, 42)
content.BackgroundTransparency = 1
content.ZIndex = 5
content.Parent = main
Instance.new("UIPadding", content).PaddingLeft = UDim.new(0, 10)
Instance.new("UIPadding", content).PaddingTop = UDim.new(0, 5)

local pages = {}
local currentPage = "Rules"

local function createTab(name, icon, pageName)
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(1, -10, 0, 35)
    btn.Position = UDim2.new(0, 5, 0, 0)
    btn.BackgroundColor3 = (pageName == currentPage) and Color3.fromRGB(60, 25, 35) or Color3.fromRGB(30, 20, 26)
    btn.Text = icon .. "  " .. name
    btn.TextColor3 = Color3.fromRGB(230, 230, 230)
    btn.Font = Enum.Font.GothamBold
    btn.TextSize = 12
    btn.TextXAlignment = Enum.TextXAlignment.Left
    btn.ZIndex = 6
    btn.Parent = sidebar
    Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 8)
    Instance.new("UIPadding", btn).PaddingLeft = UDim.new(0, 10)
    btn.MouseButton1Click:Connect(function()
        currentPage = pageName
        for _, v in ipairs(sidebar:GetChildren()) do
            if v:IsA("TextButton") then
                if v.Text:find(pageName) then v.BackgroundColor3 = Color3.fromRGB(60, 25, 35)
                else v.BackgroundColor3 = Color3.fromRGB(30, 20, 26) end
            end
        end
        for pName, pFrame in pairs(pages) do pFrame.Visible = (pName == pageName) end
    end)
end

local function createPage(name)
    local frame = Instance.new("ScrollingFrame")
    frame.Size = UDim2.new(1, 0, 1, 0)
    frame.BackgroundTransparency = 1
    frame.Visible = false
    frame.CanvasSize = UDim2.new(0, 0, 0, 0)
    frame.AutomaticCanvasSize = Enum.AutomaticSize.Y
    frame.ScrollBarThickness = 3
    frame.ScrollBarImageColor3 = Color3.fromRGB(255, 50, 50)
    frame.ZIndex = 6
    frame.Parent = content
    Instance.new("UIListLayout", frame).Padding = UDim.new(0, 6)
    pages[name] = frame
    return frame
end

local pageRules = createPage("Rules")
local pageLeaderboard = createPage("Leaderboard")
local pageESP = createPage("ESP")
local pageLocal = createPage("Local Player")
local pageAim = createPage("Aim")
local pageMisc = createPage("Misc")
local pageFarm = createPage("Farm")
local pageTeleport = createPage("Teleports")
local pageSettings = createPage("Settings")

createTab(t("rules"), "📜", "Rules")
createTab(t("leaders"), "🏆", "Leaderboard")
createTab(t("esp"), "👁", "ESP")
createTab(t("localp"), "🏃", "Local Player")
createTab(t("aim"), "🎯", "Aim")
createTab(t("misc"), "⚙", "Misc")
createTab(t("teleport"), "🌐", "Teleports")
createTab(t("farm"), "💰", "Farm")
createTab(t("settings"), "⚙️", "Settings")

-- Правила
local rulesLabel = Instance.new("TextLabel", pageRules)
rulesLabel.Size = UDim2.new(1, -10, 0, 460)
rulesLabel.BackgroundColor3 = Color3.fromRGB(28, 20, 24)
rulesLabel.BackgroundTransparency = 0.25
rulesLabel.TextColor3 = Color3.fromRGB(230, 230, 230)
rulesLabel.Font = Enum.Font.Gotham
rulesLabel.TextSize = 13
rulesLabel.TextXAlignment = Enum.TextXAlignment.Left
rulesLabel.TextYAlignment = Enum.TextYAlignment.Top
rulesLabel.TextWrapped = true
rulesLabel.ZIndex = 7
Instance.new("UICorner", rulesLabel).CornerRadius = UDim.new(0, 8)
rulesLabel.Text = [[

📜 Правила и информация ExsutClub

1. ⚡ Правило скорости
Включайте скорость автофарма на 30–25. Это оптимальный режим для стабильной работы без вылетов и багов.

2. 🛠 Нашли баг?
Если нашли баг — напишите в Telegram-канал @ExsutClub.
]]

-- Лидерборд
local lbTitle = Instance.new("TextLabel", pageLeaderboard)
lbTitle.Size = UDim2.new(1, -10, 0, 26)
lbTitle.BackgroundTransparency = 1
lbTitle.Text = "🏆 Топ-10 фармил ExsutClub"
lbTitle.TextColor3 = Color3.fromRGB(255, 215, 0)
lbTitle.Font = Enum.Font.GothamBold
lbTitle.TextSize = 15
lbTitle.TextXAlignment = Enum.TextXAlignment.Left
lbTitle.ZIndex = 7

leaderboardUI = Instance.new("Frame", pageLeaderboard)
leaderboardUI.Size = UDim2.new(1, -10, 0, 360)
leaderboardUI.BackgroundColor3 = Color3.fromRGB(28, 20, 24)
leaderboardUI.BackgroundTransparency = 0.25
leaderboardUI.ZIndex = 7
Instance.new("UICorner", leaderboardUI).CornerRadius = UDim.new(0, 8)
local lbLayout = Instance.new("UIListLayout", leaderboardUI)
lbLayout.Padding = UDim.new(0, 4)
lbLayout.SortOrder = Enum.SortOrder.LayoutOrder
Instance.new("UIPadding", leaderboardUI).PaddingTop = UDim.new(0, 8)

local function renderLeaderboard()
    for _, child in ipairs(leaderboardUI:GetChildren()) do
        if child:IsA("Frame") then child:Destroy() end
    end
    local top = getTop10()
    if #top == 0 then
        local empty = Instance.new("TextLabel", leaderboardUI)
        empty.Size = UDim2.new(1, -20, 0, 30)
        empty.BackgroundTransparency = 1
        empty.Text = "Пока нет данных. Пофармите немного!"
        empty.TextColor3 = Color3.fromRGB(200, 200, 200)
        empty.Font = Enum.Font.Gotham
        empty.TextSize = 12
        return
    end
    for i, entry in ipairs(top) do
        local row = Instance.new("Frame", leaderboardUI)
        row.Size = UDim2.new(1, -16, 0, 32)
        row.BackgroundColor3 = (i == 1) and Color3.fromRGB(80, 60, 10)
            or (i == 2) and Color3.fromRGB(70, 70, 70)
            or (i == 3) and Color3.fromRGB(80, 50, 20)
            or Color3.fromRGB(40, 40, 40)
        row.BackgroundTransparency = 0.35
        row.ZIndex = 8
        Instance.new("UICorner", row).CornerRadius = UDim.new(0, 6)
        local rank = Instance.new("TextLabel", row)
        rank.Size = UDim2.new(0, 26, 1, 0)
        rank.Position = UDim2.new(0, 4, 0, 0)
        rank.BackgroundTransparency = 1
        rank.Text = "#" .. i
        rank.TextColor3 = Color3.fromRGB(255, 215, 0)
        rank.Font = Enum.Font.GothamBold
        rank.TextSize = 13
        rank.ZIndex = 9
        local nameLbl = Instance.new("TextLabel", row)
        nameLbl.Size = UDim2.new(1, -110, 1, 0)
        nameLbl.Position = UDim2.new(0, 34, 0, 0)
        nameLbl.BackgroundTransparency = 1
        nameLbl.Text = entry.Name
        nameLbl.TextColor3 = Color3.fromRGB(255, 255, 255)
        nameLbl.Font = Enum.Font.GothamBold
        nameLbl.TextSize = 12
        nameLbl.TextXAlignment = Enum.TextXAlignment.Left
        nameLbl.ZIndex = 9
        local coinsLbl = Instance.new("TextLabel", row)
        coinsLbl.Size = UDim2.new(0, 80, 1, 0)
        coinsLbl.Position = UDim2.new(1, -84, 0, 0)
        coinsLbl.BackgroundTransparency = 1
        coinsLbl.Text = tostring(entry.Coins) .. " 💰"
        coinsLbl.TextColor3 = Color3.fromRGB(255, 215, 0)
        coinsLbl.Font = Enum.Font.GothamBold
        coinsLbl.TextSize = 12
        coinsLbl.TextXAlignment = Enum.TextXAlignment.Right
        coinsLbl.ZIndex = 9
    end
end
renderLeaderboard()
task.spawn(function() while true do task.wait(3600); renderLeaderboard() end end)

-- UI хелперы
local function createToggle(parent, text, defaultState, callback)
    local frame = Instance.new("Frame", parent)
    frame.Size = UDim2.new(1, -10, 0, 38)
    frame.BackgroundColor3 = Color3.fromRGB(28, 20, 24)
    frame.BackgroundTransparency = 0.25
    frame.ZIndex = 7
    Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 8)
    local lbl = Instance.new("TextLabel", frame)
    lbl.Size = UDim2.new(1, -70, 1, 0)
    lbl.Position = UDim2.new(0, 12, 0, 0)
    lbl.BackgroundTransparency = 1
    lbl.Text = text
    lbl.TextColor3 = Color3.fromRGB(230, 230, 230)
    lbl.Font = Enum.Font.Gotham
    lbl.TextSize = 13
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.ZIndex = 8
    local btn = Instance.new("TextButton", frame)
    btn.Size = UDim2.new(0, 44, 0, 22)
    btn.Position = UDim2.new(1, -54, 0.5, -11)
    btn.BackgroundColor3 = defaultState and Color3.fromRGB(255, 50, 50) or Color3.fromRGB(50, 45, 50)
    btn.Text = ""
    btn.ZIndex = 8
    btn.Parent = frame
    Instance.new("UICorner", btn).CornerRadius = UDim.new(1, 0)
    local circle = Instance.new("Frame", btn)
    circle.Size = UDim2.new(0, 16, 0, 16)
    circle.Position = defaultState and UDim2.new(1, -18, 0.5, -8) or UDim2.new(0, 2, 0.5, -8)
    circle.BackgroundColor3 = Color3.new(1, 1, 1)
    circle.ZIndex = 9
    Instance.new("UICorner", circle).CornerRadius = UDim.new(1, 0)
    local state = defaultState
    btn.MouseButton1Click:Connect(function()
        state = not state
        btn.BackgroundColor3 = state and Color3.fromRGB(255, 50, 50) or Color3.fromRGB(50, 45, 50)
        circle.Position = state and UDim2.new(1, -18, 0.5, -8) or UDim2.new(0, 2, 0.5, -8)
        callback(state)
    end)
    return {btn = btn, circle = circle, state = state}
end

local function createButton(parent, text, callback)
    local btn = Instance.new("TextButton", parent)
    btn.Size = UDim2.new(1, -10, 0, 36)
    btn.BackgroundColor3 = Color3.fromRGB(40, 28, 35)
    btn.Text = text
    btn.TextColor3 = Color3.fromRGB(255, 255, 255)
    btn.Font = Enum.Font.GothamBold
    btn.TextSize = 13
    btn.ZIndex = 7
    Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 8)
    btn.MouseButton1Click:Connect(callback)
end

local function createLabel(parent, text)
    local lbl = Instance.new("TextLabel", parent)
    lbl.Size = UDim2.new(1, -10, 0, 24)
    lbl.BackgroundTransparency = 1
    lbl.Text = text
    lbl.TextColor3 = Color3.fromRGB(255, 50, 50)
    lbl.Font = Enum.Font.GothamBold
    lbl.TextSize = 13
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.ZIndex = 7
    return lbl
end

-- СЛАЙДЕР СКОРОСТИ ФАРМА
local function createSlider(parent, text, min, max, default, callback)
    local frame = Instance.new("Frame", parent)
    frame.Size = UDim2.new(1, -10, 0, 48)
    frame.BackgroundColor3 = Color3.fromRGB(28, 20, 24)
    frame.BackgroundTransparency = 0.25
    frame.ZIndex = 7
    Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 8)
    local lbl = Instance.new("TextLabel", frame)
    lbl.Size = UDim2.new(1, -20, 0, 20)
    lbl.Position = UDim2.new(0, 10, 0, 4)
    lbl.BackgroundTransparency = 1
    lbl.Text = text .. ": " .. default
    lbl.TextColor3 = Color3.fromRGB(230, 230, 230)
    lbl.Font = Enum.Font.GothamBold
    lbl.TextSize = 12
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.ZIndex = 8
    local bar = Instance.new("Frame", frame)
    bar.Size = UDim2.new(1, -20, 0, 6)
    bar.Position = UDim2.new(0, 10, 0, 30)
    bar.BackgroundColor3 = Color3.fromRGB(60, 60, 60)
    bar.ZIndex = 8
    Instance.new("UICorner", bar).CornerRadius = UDim.new(1, 0)
    local fill = Instance.new("Frame", bar)
    fill.Size = UDim2.new((default - min)/(max - min), 0, 1, 0)
    fill.BackgroundColor3 = Color3.fromRGB(255, 50, 50)
    fill.ZIndex = 9
    Instance.new("UICorner", fill).CornerRadius = UDim.new(1, 0)
    local knob = Instance.new("Frame", bar)
    knob.Size = UDim2.new(0, 16, 0, 16)
    knob.Position = UDim2.new((default - min)/(max - min), -8, 0.5, -8)
    knob.BackgroundColor3 = Color3.new(1, 1, 1)
    knob.ZIndex = 10
    Instance.new("UICorner", knob).CornerRadius = UDim.new(1, 0)
    local dragging = false
    bar.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 then dragging = true; main.Active = false end
    end)
    UIS.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 then dragging = false; main.Active = true end
    end)
    UIS.InputChanged:Connect(function(input)
        if dragging and input.UserInputType == Enum.UserInputType.MouseMovement then
            local pct = math.clamp((UIS:GetMouseLocation().X - bar.AbsolutePosition.X) / bar.AbsoluteSize.X, 0, 1)
            fill.Size = UDim2.new(pct, 0, 1, 0)
            knob.Position = UDim2.new(pct, -8, 0.5, -8)
            local val = math.floor(min + (max - min) * pct)
            lbl.Text = text .. ": " .. val
            callback(val)
        end
    end)
end

-- Вкладки
createToggle(pageESP, t("playeresp"), CONFIG.ESP_Players, function(s) CONFIG.ESP_Players = s end)
createToggle(pageESP, t("coinesp"), CONFIG.ESP_Coins, function(s) CONFIG.ESP_Coins = s end)
createToggle(pageESP, t("gunesp"), CONFIG.ESP_Guns, function(s) CONFIG.ESP_Guns = s end)
createToggle(pageESP, t("exsuttags"), CONFIG.ExsutTags, function(s) CONFIG.ExsutTags = s end)

createToggle(pageLocal, t("speedhack"), CONFIG.SpeedHack, function(s) CONFIG.SpeedHack = s end)
createToggle(pageLocal, t("infjump"), CONFIG.InfiniteJump, function(s) CONFIG.InfiniteJump = s end)
createToggle(pageLocal, t("fly"), CONFIG.Fly, function(s) CONFIG.Fly = s end)
createToggle(pageLocal, t("noclip"), CONFIG.Noclip, function(s) CONFIG.Noclip = s end)
createToggle(pageLocal, t("bighitbox"), CONFIG.BigHitbox, function(s) CONFIG.BigHitbox = s end)

createToggle(pageAim, t("aimmurder"), CONFIG.AimbotMurderer, function(s) CONFIG.AimbotMurderer = s end)
createToggle(pageAim, t("aimsheriff"), CONFIG.AimbotSheriff, function(s) CONFIG.AimbotSheriff = s end)
createToggle(pageAim, t("autoshoot"), CONFIG.AutoShoot, function(s) CONFIG.AutoShoot = s end)
createToggle(pageAim, t("killaura"), CONFIG.KillAura, function(s) CONFIG.KillAura = s end)
createToggle(pageAim, t("gungrab"), CONFIG.GunGrabber, function(s) CONFIG.GunGrabber = s end)
createToggle(pageAim, t("autoequip"), CONFIG.AutoEquip, function(s) CONFIG.AutoEquip = s end)
createToggle(pageAim, t("proxknife"), CONFIG.ProximityKnife, function(s) CONFIG.ProximityKnife = s end)
createToggle(pageAim, t("fov"), CONFIG.FOVEnabled, function(s) CONFIG.FOVEnabled = s end)

createToggle(pageMisc, t("autorejoin"), CONFIG.AutoRejoin, function(s) CONFIG.AutoRejoin = s end)
createToggle(pageMisc, t("fpsboost"), CONFIG.FPSBoost, function(s) CONFIG.FPSBoost = s end)
createToggle(pageMisc, t("coinhud"), CONFIG.CoinHUD, function(s) CONFIG.CoinHUD = s end)
createToggle(pageMisc, t("antiafk"), CONFIG.AntiAFK, function(s) CONFIG.AntiAFK = s end)
createToggle(pageMisc, t("godmode"), CONFIG.GodMode, function(s) CONFIG.GodMode = s end)
createToggle(pageMisc, t("antiknock"), CONFIG.AutoKnockback, function(s) CONFIG.AutoKnockback = s end)
createToggle(pageMisc, t("sprint"), CONFIG.SprintWhenChased, function(s) CONFIG.SprintWhenChased = s end)
createToggle(pageMisc, t("autosave"), CONFIG.AutoSave, function(s) CONFIG.AutoSave = s end)

-- FARM
createLabel(pageFarm, "— АВТОФАРМ (EXSUT) —")
local farmBtn = createToggle(pageFarm, t("autofarm"), false, function(s)
    CONFIG.AutoFarm = s
    if s then startZynicFarm() else stopZynicFarm() end
end)
autoFarmToggleRef = farmBtn
createSlider(pageFarm, t("speed"), 10, 150, 25, function(val)
    CONFIG.Speed = val
    rt.walkspeed = val
end)

-- ПАНЕЛЬ ПРОФИТА (2 части)
createLabel(pageFarm, "📊 ПРОФИТ")
local profitFrame = Instance.new("Frame", pageFarm)
profitFrame.Size = UDim2.new(1, -10, 0, 170)
profitFrame.BackgroundColor3 = Color3.fromRGB(28, 20, 24)
profitFrame.BackgroundTransparency = 0.25
profitFrame.ZIndex = 7
Instance.new("UICorner", profitFrame).CornerRadius = UDim.new(0, 8)

local leftDiag = Instance.new("Frame", profitFrame)
leftDiag.Size = UDim2.new(0.5, -5, 1, -10)
leftDiag.Position = UDim2.new(0, 5, 0, 5)
leftDiag.BackgroundTransparency = 1
leftDiag.ZIndex = 8
leftDiag.Parent = profitFrame

local diagTitle = Instance.new("TextLabel", leftDiag)
diagTitle.Size = UDim2.new(1, 0, 0, 18)
diagTitle.BackgroundTransparency = 1
diagTitle.Text = "График по дням"
diagTitle.TextColor3 = Color3.fromRGB(255, 215, 0)
diagTitle.Font = Enum.Font.GothamBold
diagTitle.TextSize = 11
diagTitle.ZIndex = 9
diagTitle.Parent = leftDiag

local graphFrame = Instance.new("Frame", leftDiag)
graphFrame.Size = UDim2.new(1, 0, 1, -22)
graphFrame.Position = UDim2.new(0, 0, 0, 22)
graphFrame.BackgroundColor3 = Color3.fromRGB(15, 12, 18)
graphFrame.ZIndex = 9
graphFrame.Parent = leftDiag
Instance.new("UICorner", graphFrame).CornerRadius = UDim.new(0, 6)

local rightStats = Instance.new("Frame", profitFrame)
rightStats.Size = UDim2.new(0.5, -5, 1, -10)
rightStats.Position = UDim2.new(0.5, 0, 0, 5)
rightStats.BackgroundTransparency = 1
rightStats.ZIndex = 8
rightStats.Parent = profitFrame

local totalCoinsLbl = Instance.new("TextLabel", rightStats)
totalCoinsLbl.Size = UDim2.new(1, 0, 0, 22)
totalCoinsLbl.Position = UDim2.new(0, 0, 0, 0)
totalCoinsLbl.BackgroundTransparency = 1
totalCoinsLbl.Text = t("total") .. ": 0"
totalCoinsLbl.TextColor3 = Color3.fromRGB(255, 215, 0)
totalCoinsLbl.Font = Enum.Font.GothamBold
totalCoinsLbl.TextSize = 12
totalCoinsLbl.TextXAlignment = Enum.TextXAlignment.Left
totalCoinsLbl.ZIndex = 9
totalCoinsLbl.Parent = rightStats

local perDayLbl = Instance.new("TextLabel", rightStats)
perDayLbl.Size = UDim2.new(1, 0, 0, 22)
perDayLbl.Position = UDim2.new(0, 0, 0, 22)
perDayLbl.BackgroundTransparency = 1
perDayLbl.Text = t("perday") .. ": 0"
perDayLbl.TextColor3 = Color3.fromRGB(255, 255, 255)
perDayLbl.Font = Enum.Font.GothamBold
perDayLbl.TextSize = 12
perDayLbl.TextXAlignment = Enum.TextXAlignment.Left
perDayLbl.ZIndex = 9
perDayLbl.Parent = rightStats

local perRoundLbl = Instance.new("TextLabel", rightStats)
perRoundLbl.Size = UDim2.new(1, 0, 0, 22)
perRoundLbl.Position = UDim2.new(0, 0, 0, 44)
perRoundLbl.BackgroundTransparency = 1
perRoundLbl.Text = t("perround") .. ": 0"
perRoundLbl.TextColor3 = Color3.fromRGB(200, 200, 200)
perRoundLbl.Font = Enum.Font.GothamBold
perRoundLbl.TextSize = 12
perRoundLbl.TextXAlignment = Enum.TextXAlignment.Left
perRoundLbl.ZIndex = 9
perRoundLbl.Parent = rightStats

local roundsDayLbl = Instance.new("TextLabel", rightStats)
roundsDayLbl.Size = UDim2.new(1, 0, 0, 22)
roundsDayLbl.Position = UDim2.new(0, 0, 0, 66)
roundsDayLbl.BackgroundTransparency = 1
roundsDayLbl.Text = t("roundsday") .. ": 0"
roundsDayLbl.TextColor3 = Color3.fromRGB(200, 200, 200)
roundsDayLbl.Font = Enum.Font.GothamBold
roundsDayLbl.TextSize = 12
roundsDayLbl.TextXAlignment = Enum.TextXAlignment.Left
roundsDayLbl.ZIndex = 9
roundsDayLbl.Parent = rightStats

local function updateProfitPanel()
    local perRound = CONFIG.CoinsPerRound
    local roundsPerHour = 3600 / CONFIG.RoundDuration
    local perDay = perRound * roundsPerHour * 24
    local roundsDay = roundsPerHour * 24
    totalCoinsLbl.Text = t("total") .. ": " .. totalCoins
    perDayLbl.Text = t("perday") .. ": " .. math.floor(perDay)
    perRoundLbl.Text = t("perround") .. ": " .. perRound
    roundsDayLbl.Text = t("roundsday") .. ": " .. math.floor(roundsDay)
    for _, b in ipairs(graphBars) do b:Destroy() end
    graphBars = {}
    local days = {}
    for d, c in pairs(dailyCoins) do table.insert(days, {day = d, coins = c}) end
    table.sort(days, function(a, b) return a.day < b.day end)
    local maxCoins = 1
    for _, d in ipairs(days) do if d.coins > maxCoins then maxCoins = d.coins end end
    for i, d in ipairs(days) do
        if i > 10 then break end
        local h = (d.coins / maxCoins) * (graphFrame.AbsoluteSize.Y - 10)
        local bar = Instance.new("Frame", graphFrame)
        bar.Size = UDim2.new(0, 14, 0, h)
        bar.Position = UDim2.new(0, (i - 1) * 18 + 4, 1, -h - 2)
        bar.BackgroundColor3 = Color3.fromRGB(255, 50, 50)
        bar.ZIndex = 10
        Instance.new("UICorner", bar).CornerRadius = UDim.new(0, 3)
        table.insert(graphBars, bar)
    end
end

task.spawn(function()
    while true do
        task.wait(5)
        updateProfitPanel()
    end
end)

-- TELEPORT
createButton(pageTeleport, t("serverhop"), function()
    pcall(function() TeleportService:Teleport(game.PlaceId, LP) end)
end)
createButton(pageTeleport, t("rejoin"), function()
    pcall(function() TeleportService:Teleport(game.PlaceId, LP) end)
end)

-- SETTINGS
local langBtn = Instance.new("TextButton", pageSettings)
langBtn.Size = UDim2.new(1, -10, 0, 36)
langBtn.BackgroundColor3 = Color3.fromRGB(40, 28, 35)
langBtn.Text = "🌐 " .. t("lang") .. ": RU"
langBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
langBtn.Font = Enum.Font.GothamBold
langBtn.TextSize = 13
langBtn.ZIndex = 7
Instance.new("UICorner", langBtn).CornerRadius = UDim.new(0, 8)
langBtn.MouseButton1Click:Connect(function()
    LANG = (LANG == "ru") and "en" or "ru"
    langBtn.Text = "🌐 " .. t("lang") .. ": " .. LANG:upper()
    title.Text = t("title")
end)

createToggle(pageSettings, t("snowmap"), CONFIG.SnowOnMap, function(s) CONFIG.SnowOnMap = s end)
createToggle(pageSettings, t("snowpanel"), CONFIG.SnowOnPanel, function(s) CONFIG.SnowOnPanel = s end)

-- ПРОФИЛЬ (расширенный: время, монеты, смерти)
local profilePanel = Instance.new("Frame", main)
profilePanel.Size = UDim2.new(1, -20, 0, 70)
profilePanel.Position = UDim2.new(0.5, -290, 1, -76)
profilePanel.BackgroundColor3 = Color3.fromRGB(15, 10, 14)
profilePanel.BackgroundTransparency = 0.35
profilePanel.ZIndex = 6
Instance.new("UICorner", profilePanel).CornerRadius = UDim.new(0, 14)
Instance.new("UIStroke", profilePanel).Color = Color3.fromRGB(255, 50, 50)

local avatarImg = Instance.new("ImageLabel", profilePanel)
avatarImg.Size = UDim2.new(0, 48, 0, 48)
avatarImg.Position = UDim2.new(0, 12, 0.5, -24)
avatarImg.BackgroundColor3 = Color3.fromRGB(30, 20, 25)
avatarImg.ZIndex = 8
avatarImg.Parent = profilePanel
Instance.new("UICorner", avatarImg).CornerRadius = UDim.new(1, 0)

task.spawn(function()
    local ok, thumb = pcall(function()
        return Players:GetUserThumbnailAsync(LP.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size48x48)
    end)
    if ok and thumb then avatarImg.Image = thumb end
end)

local nameLbl = Instance.new("TextLabel", profilePanel)
nameLbl.Size = UDim2.new(0, 200, 0, 20)
nameLbl.Position = UDim2.new(0, 70, 0, 5)
nameLbl.BackgroundTransparency = 1
nameLbl.Text = LP.DisplayName .. " (@" .. LP.Name .. ")"
nameLbl.TextColor3 = Color3.fromRGB(255, 255, 255)
nameLbl.Font = Enum.Font.GothamBold
nameLbl.TextSize = 13
nameLbl.TextXAlignment = Enum.TextXAlignment.Left
nameLbl.ZIndex = 8
nameLbl.Parent = profilePanel

profileTimeLbl = Instance.new("TextLabel", profilePanel)
profileTimeLbl.Size = UDim2.new(0, 200, 0, 14)
profileTimeLbl.Position = UDim2.new(0, 70, 0, 24)
profileTimeLbl.BackgroundTransparency = 1
profileTimeLbl.Text = t("gametime") .. ": 00:00"
profileTimeLbl.TextColor3 = Color3.fromRGB(200, 200, 200)
profileTimeLbl.Font = Enum.Font.GothamBold
profileTimeLbl.TextSize = 10
profileTimeLbl.TextXAlignment = Enum.TextXAlignment.Left
profileTimeLbl.ZIndex = 8
profileTimeLbl.Parent = profilePanel

profileCoinsLbl = Instance.new("TextLabel", profilePanel)
profileCoinsLbl.Size = UDim2.new(0, 200, 0, 14)
profileCoinsLbl.Position = UDim2.new(0, 70, 0, 38)
profileCoinsLbl.BackgroundTransparency = 1
profileCoinsLbl.Text = t("total") .. ": 0"
profileCoinsLbl.TextColor3 = Color3.fromRGB(255, 215, 0)
profileCoinsLbl.Font = Enum.Font.GothamBold
profileCoinsLbl.TextSize = 10
profileCoinsLbl.TextXAlignment = Enum.TextXAlignment.Left
profileCoinsLbl.ZIndex = 8
profileCoinsLbl.Parent = profilePanel

profileDeathsLbl = Instance.new("TextLabel", profilePanel)
profileDeathsLbl.Size = UDim2.new(0, 200, 0, 14)
profileDeathsLbl.Position = UDim2.new(0, 70, 0, 52)
profileDeathsLbl.BackgroundTransparency = 1
profileDeathsLbl.Text = t("deaths") .. ": 0"
profileDeathsLbl.TextColor3 = Color3.fromRGB(255, 100, 100)
profileDeathsLbl.Font = Enum.Font.GothamBold
profileDeathsLbl.TextSize = 10
profileDeathsLbl.TextXAlignment = Enum.TextXAlignment.Left
profileDeathsLbl.ZIndex = 8
profileDeathsLbl.Parent = profilePanel

local tgLbl = Instance.new("TextLabel", profilePanel)
tgLbl.Size = UDim2.new(0, 120, 0, 20)
tgLbl.Position = UDim2.new(1, -130, 0.5, -10)
tgLbl.BackgroundTransparency = 1
tgLbl.Text = "📱 @ExsutClub"
tgLbl.TextColor3 = Color3.fromRGB(0, 170, 255)
tgLbl.Font = Enum.Font.GothamBold
tgLbl.TextSize = 11
tgLbl.TextXAlignment = Enum.TextXAlignment.Right
tgLbl.ZIndex = 8
tgLbl.Parent = profilePanel
tgLbl.MouseButton1Click:Connect(function()
    pcall(function() setclipboard("@ExsutClub") end)
end)

task.spawn(function()
    while true do
        task.wait(1)
        if profileTimeLbl then
            local elapsed = tick() - playTimeStart
            local h = math.floor(elapsed / 3600)
            local m = math.floor((elapsed % 3600) / 60)
            local s = math.floor(elapsed % 60)
            profileTimeLbl.Text = string.format("%s: %02d:%02d:%02d", t("gametime"), h, m, s)
        end
        if profileCoinsLbl then
            profileCoinsLbl.Text = t("total") .. ": " .. totalCoins
        end
        if profileDeathsLbl then
            profileDeathsLbl.Text = t("deaths") .. ": " .. deathsCount
        end
    end
end)

-- СТРАЖ ТЕЛЕПОРТА + АВТОСМЕРТЬ + АВТОПЕРЕКЛЮЧЕНИЕ
task.spawn(function()
    while true do
        task.wait(0.5)
        local char = LP.Character
        local hrp = char and char:FindFirstChild("HumanoidRootPart")
        if hrp then
            local now = tick()
            local jump = (hrp.Position - lastHrpPos).Magnitude
            if lastHrpPos ~= Vector3.new(0,0,0) and jump > 120 and now - lastTeleportReset > 1 then
                stopZynicFarm()
                lastTeleportReset = now
            end
            lastHrpPos = hrp.Position
        end
        if CONFIG.AutoDeath or CONFIG.AutoFarmAutoSwitch then
            local count = getBagCoinCount()
            local lobby = isInLobbyCache
            local char = LP.Character
            local hum = char and char:FindFirstChildOfClass("Humanoid")
            if lobby then
                if CONFIG.AutoFarm and CONFIG.AutoFarmAutoSwitch then
                    CONFIG.AutoFarm = false
                    farmDisabledByLobby = true
                    if autoFarmToggleRef then
                        autoFarmToggleRef.btn.BackgroundColor3 = Color3.fromRGB(50,45,50)
                        autoFarmToggleRef.circle.Position = UDim2.new(0,2,0.5,-8)
                    end
                    stopZynicFarm()
                end
                stopZynicFarm()
            else
                if count >= CONFIG.AutoDeathBagLimit and not waitingForBagReset then
                    if CONFIG.AutoDeath then
                        waitingForBagReset = true
                        if CONFIG.AutoFarmAutoSwitch then
                            CONFIG.AutoFarm = false
                            if autoFarmToggleRef then
                                autoFarmToggleRef.btn.BackgroundColor3 = Color3.fromRGB(50,45,50)
                                autoFarmToggleRef.circle.Position = UDim2.new(0,2,0.5,-8)
                            end
                        end
                        stopZynicFarm()
                        updateLeaderboardEntry(LP.Name, count)
                        if hum and hum.Health > 0 then hum.Health = 0 end
                        task.wait(3)
                        collected = {}
                    end
                elseif count == 0 and CONFIG.AutoFarmAutoSwitch then
                    if not CONFIG.AutoFarm and not farmDisabledByLobby then
                        CONFIG.AutoFarm = true
                        if autoFarmToggleRef then
                            autoFarmToggleRef.btn.BackgroundColor3 = Color3.fromRGB(255,50,50)
                            autoFarmToggleRef.circle.Position = UDim2.new(1,-18,0.5,-8)
                        end
                        startZynicFarm()
                    end
                    waitingForBagReset = false
                end
            end
        end
    end
end)

print("✅ ExsutClub V95 FULL загружен! Фикс фарма + скорость + профит + профиль.")
-- ============================================================
-- ЛИДЕРБОРД
-- ============================================================
local function loadLeaderboard()
    local ok, data = pcall(function()
        if readfile then
            local raw = readfile("ExsutClub_Leaderboard.json")
            if raw and raw ~= "" then return HttpService:JSONDecode(raw) end
        end
        return nil
    end)
    if ok and type(data) == "table" then leaderboardData = data else leaderboardData = {} end
    if type(leaderboardData.totalCoins) == "number" then totalCoins = leaderboardData.totalCoins else totalCoins = 0 end
    if type(leaderboardData.dailyCoins) == "table" then dailyCoins = leaderboardData.dailyCoins else dailyCoins = {} end
end
local function saveLeaderboard()
    pcall(function()
        if writefile then
            leaderboardData.totalCoins = totalCoins
            leaderboardData.dailyCoins = dailyCoins
            writefile("ExsutClub_Leaderboard.json", HttpService:JSONEncode(leaderboardData))
        end
    end)
end
local function updateLeaderboardEntry(name, coins)
    if not leaderboardData[name] or type(leaderboardData[name]) ~= "number" then leaderboardData[name] = 0 end
    leaderboardData[name] = leaderboardData[name] + coins
    totalCoins = totalCoins + coins
    local day = os.date("%Y-%m-%d")
    dailyCoins[day] = (dailyCoins[day] or 0) + coins
    saveLeaderboard()
end
loadLeaderboard()
local function getTop10()
    local arr = {}
    for name, coins in pairs(leaderboardData) do
        if type(coins) == "number" then table.insert(arr, {Name = name, Coins = coins}) end
    end
    table.sort(arr, function(a, b) return a.Coins > b.Coins end)
    local top = {}
    for i = 1, math.min(10, #arr) do top[i] = arr[i] end
    return top
end
task.spawn(function() while true do task.wait(3600); saveLeaderboard() end end)

-- ============================================================
-- РОЛИ
-- ============================================================
local function detectRole(plr)
    if roleCache[plr] then return roleCache[plr] end
    if not plr.Character then return "Innocent" end
    local attrRole = plr:GetAttribute("Role") or plr.Character:GetAttribute("Role")
    if attrRole then
        local roleStr = tostring(attrRole):lower()
        if roleStr:find("murder") then roleCache[plr] = "Murderer"; return "Murderer" end
        if roleStr:find("sheriff") then roleCache[plr] = "Sheriff"; return "Sheriff" end
    end
    for _, container in ipairs({plr.Character, plr:FindFirstChild("Backpack")}) do
        if container then
            for _, t2 in ipairs(container:GetChildren()) do
                if t2:IsA("Tool") then
                    local name = t2.Name:lower()
                    if name:find("knife") then roleCache[plr] = "Murderer"; return "Murderer" end
                    if name:find("gun") or name:find("revolver") then roleCache[plr] = "Sheriff"; return "Sheriff" end
                end
            end
        end
    end
    roleCache[plr] = "Innocent"
    return "Innocent"
end
local function cleanHighlights(tbl)
    for obj, hl in pairs(tbl) do
        if not obj or not obj.Parent then
            if hl and hl.Parent then hl:Destroy() end
            tbl[obj] = nil
        end
    end
end
LP.CharacterAdded:Connect(function(char)
    roleCache = {}; collected = {}; antiMurdererCooldown = 0; lastHrpPos = Vector3.new(0, 0, 0)
    deathsCount = deathsCount + 1
    char:WaitForChild("HumanoidRootPart", 5)
end)

-- ============================================================
-- ESP
-- ============================================================
task.spawn(function()
    while true do
        task.wait(0.5)
        if CONFIG.ESP_Players or CONFIG.ESP_Coins then
            for _, plr in ipairs(Players:GetPlayers()) do
                if plr ~= LP and plr.Character then
                    local role = detectRole(plr)
                    local show = false
                    local color = Color3.fromRGB(255, 255, 255)
                    if CONFIG.ESP_Players and (role == "Murderer" or role == "Sheriff") then
                        show = true
                        if role == "Murderer" then color = Color3.fromRGB(255, 0, 0)
                        elseif role == "Sheriff" then color = Color3.fromRGB(0, 170, 255) end
                    end
                    if show then
                        if not highlights[plr] or not highlights[plr].Parent then
                            if highlights[plr] then highlights[plr]:Destroy() end
                            local hl = Instance.new("Highlight")
                            hl.Adornee = plr.Character
                            hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
                            hl.Parent = plr.Character
                            highlights[plr] = hl
                        end
                        highlights[plr].FillColor = color
                    else
                        if highlights[plr] then highlights[plr]:Destroy(); highlights[plr] = nil end
                    end
                else
                    if highlights[plr] then highlights[plr]:Destroy(); highlights[plr] = nil end
                end
            end
            cleanHighlights(highlights)
        end
        if CONFIG.ExsutTags then
            for _, plr in ipairs(Players:GetPlayers()) do
                if plr ~= LP and plr.Character then
                    local isExsut = plr:GetAttribute("ExsutUser")
                    local head = plr.Character:FindFirstChild("Head")
                    if isExsut and head and not tagGuis[plr] then
                        local bg = Instance.new("BillboardGui")
                        bg.Name = "ExsutTag"; bg.Size = UDim2.new(0, 150, 0, 30); bg.StudsOffset = Vector3.new(0, 2.5, 0); bg.AlwaysOnTop = true; bg.Parent = head
                        local lbl = Instance.new("TextLabel", bg)
                        lbl.Size = UDim2.new(1, 0, 1, 0); lbl.BackgroundTransparency = 1; lbl.Text = "❄ ExsutClub User"
                        lbl.TextColor3 = Color3.fromRGB(255, 50, 50); lbl.Font = Enum.Font.GothamBold; lbl.TextSize = 14
                        tagGuis[plr] = bg
                    elseif not isExsut and tagGuis[plr] then
                        tagGuis[plr]:Destroy(); tagGuis[plr] = nil
                    end
                end
            end
        else
            for plr, bg in pairs(tagGuis) do bg:Destroy(); tagGuis[plr] = nil end
        end
    end
end)

-- ============================================================
-- АИМ, KILLAURA, GODMODE, HITBOX
-- ============================================================
RunService.RenderStepped:Connect(function()
    local myHrp = LP.Character and LP.Character:FindFirstChild("HumanoidRootPart")
    if not myHrp then return end
    local target = nil
    local shortestDist = 500
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LP and plr.Character then
            local role = detectRole(plr)
            local isTarget = (role == "Sheriff" and CONFIG.AimbotSheriff) or (role == "Murderer" and CONFIG.AimbotMurderer)
            if isTarget then
                local hrp = plr.Character:FindFirstChild("HumanoidRootPart")
                if hrp and (hrp.Position - myHrp.Position).Magnitude < shortestDist then
                    shortestDist = (hrp.Position - myHrp.Position).Magnitude
                    target = hrp
                end
            end
        end
    end
    if target then
        workspace.CurrentCamera.CFrame = CFrame.new(workspace.CurrentCamera.CFrame.Position, target.Position)
    end
end)

RunService.Heartbeat:Connect(function()
    if not CONFIG.KillAura then return end
    local char = LP.Character
    if not char then return end
    if detectRole(LP) ~= "Murderer" then return end
    local myHrp = char:FindFirstChild("HumanoidRootPart")
    if not myHrp then return end
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LP and plr.Character then
            local thrp = plr.Character:FindFirstChild("HumanoidRootPart")
            if thrp and (thrp.Position - myHrp.Position).Magnitude < 20 then
                local knife = nil
                for _, tool in ipairs(char:GetChildren()) do
                    if tool:IsA("Tool") and tool.Name:lower():find("knife") then knife = tool; break end
                end
                if knife then pcall(function() knife:Activate() end) end
            end
        end
    end
end)

RunService.Heartbeat:Connect(function()
    if not CONFIG.GodMode then return end
    local hum = LP.Character and LP.Character:FindFirstChildOfClass("Humanoid")
    if hum then hum.Health = hum.MaxHealth end
end)

RunService.Heartbeat:Connect(function()
    if CONFIG.BigHitbox then
        local char = LP.Character
        if char then
            for _, p in ipairs(char:GetDescendants()) do
                if p:IsA("BasePart") then
                    if not originalSizes[p] then originalSizes[p] = {Size = p.Size, Transparency = p.Transparency} end
                    p.Size = Vector3.new(8, 8, 8); p.Transparency = 0.3
                end
            end
        end
    else
        for p, orig in pairs(originalSizes) do
            if p and p.Parent then p.Size = orig.Size; p.Transparency = orig.Transparency end
            originalSizes[p] = nil
        end
    end
end)

task.spawn(function()
    while true do
        task.wait(0.3)
        if CONFIG.GunGrabber then
            local hrp = LP.Character and LP.Character:FindFirstChild("HumanoidRootPart")
            if hrp then
                for _, obj in ipairs(workspace:GetDescendants()) do
                    if obj:IsA("Tool") and (obj.Name:lower():find("gun") or obj.Name:lower():find("revolver")) then
                        if obj:FindFirstChild("Handle") and (obj.Handle.Position - hrp.Position).Magnitude < 200 then
                            hrp.CFrame = obj.Handle.CFrame + Vector3.new(0, 3, 0); break
                        end
                    end
                end
            end
        end
    end
end)

UIS.JumpRequest:Connect(function()
    if CONFIG.InfiniteJump then
        local char = LP.Character
        if char then
            local hum = char:FindFirstChildOfClass("Humanoid")
            if hum then hum:ChangeState(Enum.HumanoidStateType.Jumping) end
        end
    end
end)

RunService.Stepped:Connect(function()
    if not LP.Character then return end
    if CONFIG.Noclip or CONFIG.Fly then
        for _, p in ipairs(LP.Character:GetDescendants()) do
            if p:IsA("BasePart") then p.CanCollide = false end
        end
    end
    if CONFIG.SpeedHack then
        local hum = LP.Character:FindFirstChildOfClass("Humanoid")
        if hum then hum.WalkSpeed = 50 end
    end
end)

RunService.RenderStepped:Connect(function()
    if not CONFIG.Fly then
        if manualVel then manualVel:Destroy(); manualVel = nil end
        return
    end
    local hrp = LP.Character and LP.Character:FindFirstChild("HumanoidRootPart")
    if not hrp then return end
    if not manualVel then
        manualVel = Instance.new("BodyVelocity")
        manualVel.MaxForce = Vector3.new(math.huge, math.huge, math.huge)
        manualVel.Parent = hrp
    end
    local camera = workspace.CurrentCamera
    local dir = Vector3.new()
    if UIS:IsKeyDown(Enum.KeyCode.W) then dir = dir + camera.CFrame.LookVector end
    if UIS:IsKeyDown(Enum.KeyCode.S) then dir = dir - camera.CFrame.LookVector end
    if UIS:IsKeyDown(Enum.KeyCode.A) then dir = dir - camera.CFrame.RightVector end
    if UIS:IsKeyDown(Enum.KeyCode.D) then dir = dir + camera.CFrame.RightVector end
    if UIS:IsKeyDown(Enum.KeyCode.Space) then dir = dir + Vector3.new(0, 1, 0) end
    if UIS:IsKeyDown(Enum.KeyCode.LeftControl) then dir = dir - Vector3.new(0, 1, 0) end
    manualVel.Velocity = dir.Magnitude > 0 and dir.Unit * CONFIG.Speed or Vector3.new(0, 0, 0)
end)

-- ============================================================
-- ANTI-AFK, ANTI-KNOCKBACK, ANTI-MURDERER
-- ============================================================
LP.Idled:Connect(function()
    if CONFIG.AntiAFK then
        pcall(function()
            VirtualUser:CaptureController()
            VirtualUser:ClickButton2(Vector2.new())
        end)
    end
end)

task.spawn(function()
    while true do
        task.wait(10)
        if CONFIG.AntiAFK then
            local char = LP.Character
            if char then
                local hum = char:FindFirstChildOfClass("Humanoid")
                if hum then hum.Jump = true end
                pcall(function()
                    VirtualUser:CaptureController()
                    VirtualUser:ClickButton2(Vector2.new())
                end)
                local camera = workspace.CurrentCamera
                if camera then camera.CFrame = camera.CFrame * CFrame.Angles(0, math.rad(5), 0) end
            end
        end
    end
end)

RunService.Heartbeat:Connect(function()
    if not CONFIG.AutoKnockback then return end
    local char = LP.Character
    if not char then return end
    local hrp = char:FindFirstChild("HumanoidRootPart")
    if not hrp then return end
    if not CONFIG.Fly then
        local vel = hrp.AssemblyLinearVelocity
        if vel.Magnitude > CONFIG.Speed * 1.2 and vel.Y > -15 then
            hrp.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
        end
    end
end)

RunService.Heartbeat:Connect(function()
    if not CONFIG.AntiMurderer then return end
    local now = tick()
    if now - antiMurdererCooldown < 0.2 or detectRole(LP) ~= "Innocent" then return end
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LP and plr.Character and detectRole(plr) == "Murderer" then
            local myHrp = LP.Character and LP.Character:FindFirstChild("HumanoidRootPart")
            local murderHrp = plr.Character:FindFirstChild("HumanoidRootPart")
            if myHrp and murderHrp and (myHrp.Position - murderHrp.Position).Magnitude < 40 then
                antiMurdererCooldown = now
                local bv = myHrp:FindFirstChild("AntiMurdererBV")
                if not bv then
                    bv = Instance.new("BodyVelocity")
                    bv.Name = "AntiMurdererBV"
                    bv.MaxForce = Vector3.new(math.huge, math.huge, math.huge)
                    bv.Parent = myHrp
                end
                local escapeDir = (myHrp.Position - murderHrp.Position).Unit
                bv.Velocity = escapeDir * 50
                task.delay(0.3, function() if bv and bv.Parent then bv:Destroy() end end)
            end
        end
    end
end)

-- ============================================================
-- FOV
-- ============================================================
task.spawn(function()
    while true do
        task.wait(0.3)
        if CONFIG.FOVEnabled then
            if not fovFrame or not fovFrame.Parent then
                local pgui = LP:FindFirstChild("PlayerGui")
                if pgui then
                    fovFrame = Instance.new("Frame")
                    fovFrame.Name = "ExsutFOV"
                    fovFrame.Size = UDim2.new(0, CONFIG.FOVSize, 0, CONFIG.FOVSize)
                    fovFrame.Position = UDim2.new(0.5, -CONFIG.FOVSize / 2, 0.5, -CONFIG.FOVSize / 2)
                    fovFrame.BackgroundTransparency = 1
                    fovFrame.ZIndex = 100
                    fovFrame.Parent = pgui
                    Instance.new("UICorner", fovFrame).CornerRadius = UDim.new(1, 0)
                    fovStroke = Instance.new("UIStroke", fovFrame)
                    fovStroke.Color = CONFIG.FOVColor
                    fovStroke.Transparency = CONFIG.FOVTransparency
                    fovStroke.Thickness = 2
                end
            end
            if fovFrame then
                fovFrame.Size = UDim2.new(0, CONFIG.FOVSize, 0, CONFIG.FOVSize)
                fovFrame.Position = UDim2.new(0.5, -CONFIG.FOVSize / 2, 0.5, -CONFIG.FOVSize / 2)
                if fovStroke then
                    fovStroke.Color = CONFIG.FOVColor
                    fovStroke.Transparency = CONFIG.FOVTransparency
                end
            end
        elseif fovFrame then
            fovFrame:Destroy(); fovFrame = nil; fovStroke = nil
        end
    end
end)

-- ============================================================
-- СНЕГ НА КАРТЕ
-- ============================================================
local function createSnowEmitter()
    if isInLobbyCache then return end
    local char = LP.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    if not hrp then return end
    if snowEmitters[hrp] then return end
    local part = Instance.new("Part")
    part.Name = "ExsutSnowPart"
    part.Size = Vector3.new(60, 1, 60)
    part.Position = hrp.Position + Vector3.new(0, 25, 0)
    part.Anchored = true
    part.CanCollide = false
    part.Transparency = 1
    part.Parent = workspace
    local emitter = Instance.new("ParticleEmitter")
    emitter.Texture = "rbxasset://textures/particles/smoke_main.dds"
    emitter.Color = ColorSequence.new(Color3.fromRGB(255, 255, 255))
    emitter.Size = NumberSequence.new(0.6)
    emitter.Transparency = NumberSequence.new(0.2)
    emitter.Lifetime = NumberRange.new(3, 6)
    emitter.Rate = 80
    emitter.Speed = NumberRange.new(3, 6)
    emitter.SpreadAngle = Vector2.new(30, 30)
    emitter.Acceleration = Vector3.new(0, -2, 0)
    emitter.Parent = part
    snowEmitters[hrp] = part
end

task.spawn(function()
    while true do
        task.wait(1)
        if CONFIG.SnowOnMap and not isInLobbyCache then
            createSnowEmitter()
            local char = LP.Character
            local hrp = char and char:FindFirstChild("HumanoidRootPart")
            if hrp then
                for h, part in pairs(snowEmitters) do
                    if h == hrp and part.Parent then
                        part.Position = hrp.Position + Vector3.new(0, 25, 0)
                    elseif h ~= hrp then
                        part:Destroy(); snowEmitters[h] = nil
                    end
                end
            end
        else
            for h, part in pairs(snowEmitters) do
                if part and part.Parent then part:Destroy() end
                snowEmitters[h] = nil
            end
        end
    end
end)

if CONFIG.AutoSave then
    task.spawn(function()
        while true do
            task.wait(30)
            pcall(function()
                if writefile then
                    writefile("ExsutClub_Config.json", HttpService:JSONEncode(CONFIG))
                end
            end)
        end
    end)
end

-- ============================================================
-- UI ОСНОВА
-- ============================================================
local gui = Instance.new("ScreenGui")
gui.Name = "ExsutClubUI"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.Parent = LP:WaitForChild("PlayerGui")

local openBtn = Instance.new("TextButton")
openBtn.Name = "OpenBtn"
openBtn.Size = UDim2.new(0, 170, 0, 42)
openBtn.Position = UDim2.new(0, 15, 0.5, -21)
openBtn.BackgroundColor3 = Color3.fromRGB(25, 15, 20)
openBtn.BackgroundTransparency = 0.15
openBtn.Text = "ExsutClub | Script"
openBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
openBtn.Font = Enum.Font.GothamBlack
openBtn.TextSize = 14
openBtn.Visible = true
openBtn.Active = true
openBtn.Parent = gui
Instance.new("UICorner", openBtn).CornerRadius = UDim.new(0, 8)
Instance.new("UIStroke", openBtn).Color = Color3.fromRGB(255, 50, 50)
Instance.new("UIStroke", openBtn).Thickness = 2

local draggingBtn = false
local dragStartBtn, startPosBtn
openBtn.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        draggingBtn = true
        dragStartBtn = input.Position
        startPosBtn = openBtn.Position
        input.Changed:Connect(function()
            if input.UserInputState == Enum.UserInputState.End then draggingBtn = false end
        end)
    end
end)
UIS.InputChanged:Connect(function(input)
    if draggingBtn and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
        local delta = input.Position - dragStartBtn
        openBtn.Position = UDim2.new(startPosBtn.X.Scale, startPosBtn.X.Offset + delta.X, startPosBtn.Y.Scale, startPosBtn.Y.Offset + delta.Y)
    end
end)

local main = Instance.new("Frame")
main.Size = UDim2.new(0, 620, 0, 500)
main.Position = UDim2.new(0.5, -310, 0.5, -250)
main.BackgroundColor3 = Color3.fromRGB(18, 15, 25)
main.BackgroundTransparency = 0.05
main.Active = true
main.Draggable = false
main.ClipsDescendants = true
main.Visible = false
main.Parent = gui
Instance.new("UICorner", main).CornerRadius = UDim.new(0, 14)
Instance.new("UIStroke", main).Color = Color3.fromRGB(255, 50, 50)

local draggingMain = false
local dragStartMain, startPosMain
local topBar = Instance.new("Frame")
topBar.Size = UDim2.new(1, 0, 0, 42)
topBar.BackgroundColor3 = Color3.fromRGB(20, 18, 28)
topBar.BackgroundTransparency = 0.35
topBar.ZIndex = 5
topBar.Parent = main
Instance.new("UICorner", topBar).CornerRadius = UDim.new(0, 14)
topBar.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        draggingMain = true
        dragStartMain = input.Position
        startPosMain = main.Position
        input.Changed:Connect(function()
            if input.UserInputState == Enum.UserInputState.End then draggingMain = false end
        end)
    end
end)
UIS.InputChanged:Connect(function(input)
    if draggingMain and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
        local delta = input.Position - dragStartMain
        main.Position = UDim2.new(startPosMain.X.Scale, startPosMain.X.Offset + delta.X, startPosMain.Y.Scale, startPosMain.Y.Offset + delta.Y)
    end
end)

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, -80, 1, 0)
title.Position = UDim2.new(0, 15, 0, 0)
title.BackgroundTransparency = 1
title.Text = t("title")
title.TextColor3 = Color3.fromRGB(255, 255, 255)
title.Font = Enum.Font.GothamBold
title.TextSize = 16
title.TextXAlignment = Enum.TextXAlignment.Left
title.ZIndex = 6
title.Parent = topBar

local closeBtn = Instance.new("TextButton")
closeBtn.Size = UDim2.new(0, 28, 0, 28)
closeBtn.Position = UDim2.new(1, -38, 0, 7)
closeBtn.BackgroundColor3 = Color3.fromRGB(255, 50, 50)
closeBtn.Text = "✕"
closeBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
closeBtn.Font = Enum.Font.GothamBold
closeBtn.TextSize = 14
closeBtn.ZIndex = 6
closeBtn.Parent = topBar
Instance.new("UICorner", closeBtn).CornerRadius = UDim.new(0, 6)

closeBtn.MouseButton1Click:Connect(function() main.Visible = false; openBtn.Visible = true end)
openBtn.MouseButton1Click:Connect(function() main.Visible = true; openBtn.Visible = false end)

local sidebar = Instance.new("Frame")
sidebar.Size = UDim2.new(0, 150, 1, -142)
sidebar.Position = UDim2.new(0, 0, 0, 42)
sidebar.BackgroundColor3 = Color3.fromRGB(20, 18, 28)
sidebar.BackgroundTransparency = 0.3
sidebar.ZIndex = 5
sidebar.Parent = main
Instance.new("UICorner", sidebar).CornerRadius = UDim.new(0, 10)

local sidebarLayout = Instance.new("UIListLayout")
sidebarLayout.Padding = UDim.new(0, 5)
sidebarLayout.SortOrder = Enum.SortOrder.LayoutOrder
sidebarLayout.Parent = sidebar
Instance.new("UIPadding", sidebar).PaddingTop = UDim.new(0, 10)

local content = Instance.new("Frame")
content.Size = UDim2.new(1, -160, 1, -150)
content.Position = UDim2.new(0, 150, 0, 42)
content.BackgroundTransparency = 1
content.ZIndex = 5
content.Parent = main
Instance.new("UIPadding", content).PaddingLeft = UDim.new(0, 10)
Instance.new("UIPadding", content).PaddingTop = UDim.new(0, 5)

local pages = {}
local currentPage = "Rules"

local function createTab(name, icon, pageName)
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(1, -10, 0, 35)
    btn.Position = UDim2.new(0, 5, 0, 0)
    btn.BackgroundColor3 = (pageName == currentPage) and Color3.fromRGB(60, 25, 35) or Color3.fromRGB(30, 20, 26)
    btn.Text = icon .. "  " .. name
    btn.TextColor3 = Color3.fromRGB(230, 230, 230)
    btn.Font = Enum.Font.GothamBold
    btn.TextSize = 12
    btn.TextXAlignment = Enum.TextXAlignment.Left
    btn.ZIndex = 6
    btn.Parent = sidebar
    Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 8)
    Instance.new("UIPadding", btn).PaddingLeft = UDim.new(0, 10)
    btn.MouseButton1Click:Connect(function()
        currentPage = pageName
        for _, v in ipairs(sidebar:GetChildren()) do
            if v:IsA("TextButton") then
                if v.Text:find(pageName) then v.BackgroundColor3 = Color3.fromRGB(60, 25, 35)
                else v.BackgroundColor3 = Color3.fromRGB(30, 20, 26) end
            end
        end
        for pName, pFrame in pairs(pages) do pFrame.Visible = (pName == pageName) end
    end)
end

local function createPage(name)
    local frame = Instance.new("ScrollingFrame")
    frame.Size = UDim2.new(1, 0, 1, 0)
    frame.BackgroundTransparency = 1
    frame.Visible = false
    frame.CanvasSize = UDim2.new(0, 0, 0, 0)
    frame.AutomaticCanvasSize = Enum.AutomaticSize.Y
    frame.ScrollBarThickness = 3
    frame.ScrollBarImageColor3 = Color3.fromRGB(255, 50, 50)
    frame.ZIndex = 6
    frame.Parent = content
    Instance.new("UIListLayout", frame).Padding = UDim.new(0, 6)
    pages[name] = frame
    return frame
end

local pageRules = createPage("Rules")
local pageLeaderboard = createPage("Leaderboard")
local pageESP = createPage("ESP")
local pageLocal = createPage("Local Player")
local pageAim = createPage("Aim")
local pageMisc = createPage("Misc")
local pageFarm = createPage("Farm")
local pageTeleport = createPage("Teleports")
local pageSettings = createPage("Settings")

createTab(t("rules"), "📜", "Rules")
createTab(t("leaders"), "🏆", "Leaderboard")
createTab(t("esp"), "👁", "ESP")
createTab(t("localp"), "🏃", "Local Player")
createTab(t("aim"), "🎯", "Aim")
createTab(t("misc"), "⚙", "Misc")
createTab(t("teleport"), "🌐", "Teleports")
createTab(t("farm"), "💰", "Farm")
createTab(t("settings"), "⚙️", "Settings")

-- Правила
local rulesLabel = Instance.new("TextLabel", pageRules)
rulesLabel.Size = UDim2.new(1, -10, 0, 460)
rulesLabel.BackgroundColor3 = Color3.fromRGB(28, 20, 24)
rulesLabel.BackgroundTransparency = 0.25
rulesLabel.TextColor3 = Color3.fromRGB(230, 230, 230)
rulesLabel.Font = Enum.Font.Gotham
rulesLabel.TextSize = 13
rulesLabel.TextXAlignment = Enum.TextXAlignment.Left
rulesLabel.TextYAlignment = Enum.TextYAlignment.Top
rulesLabel.TextWrapped = true
rulesLabel.ZIndex = 7
Instance.new("UICorner", rulesLabel).CornerRadius = UDim.new(0, 8)
rulesLabel.Text = [[

📜 Правила и информация ExsutClub

1. ⚡ Правило скорости
Включайте скорость автофарма на 30–25. Это оптимальный режим для стабильной работы без вылетов и багов.

2. 🛠 Нашли баг?
Если нашли баг — напишите в Telegram-канал @ExsutClub.
]]

-- Лидерборд
local lbTitle = Instance.new("TextLabel", pageLeaderboard)
lbTitle.Size = UDim2.new(1, -10, 0, 26)
lbTitle.BackgroundTransparency = 1
lbTitle.Text = "🏆 Топ-10 фармил ExsutClub"
lbTitle.TextColor3 = Color3.fromRGB(255, 215, 0)
lbTitle.Font = Enum.Font.GothamBold
lbTitle.TextSize = 15
lbTitle.TextXAlignment = Enum.TextXAlignment.Left
lbTitle.ZIndex = 7

leaderboardUI = Instance.new("Frame", pageLeaderboard)
leaderboardUI.Size = UDim2.new(1, -10, 0, 360)
leaderboardUI.BackgroundColor3 = Color3.fromRGB(28, 20, 24)
leaderboardUI.BackgroundTransparency = 0.25
leaderboardUI.ZIndex = 7
Instance.new("UICorner", leaderboardUI).CornerRadius = UDim.new(0, 8)
local lbLayout = Instance.new("UIListLayout", leaderboardUI)
lbLayout.Padding = UDim.new(0, 4)
lbLayout.SortOrder = Enum.SortOrder.LayoutOrder
Instance.new("UIPadding", leaderboardUI).PaddingTop = UDim.new(0, 8)

local function renderLeaderboard()
    for _, child in ipairs(leaderboardUI:GetChildren()) do
        if child:IsA("Frame") then child:Destroy() end
    end
    local top = getTop10()
    if #top == 0 then
        local empty = Instance.new("TextLabel", leaderboardUI)
        empty.Size = UDim2.new(1, -20, 0, 30)
        empty.BackgroundTransparency = 1
        empty.Text = "Пока нет данных. Пофармите немного!"
        empty.TextColor3 = Color3.fromRGB(200, 200, 200)
        empty.Font = Enum.Font.Gotham
        empty.TextSize = 12
        return
    end
    for i, entry in ipairs(top) do
        local row = Instance.new("Frame", leaderboardUI)
        row.Size = UDim2.new(1, -16, 0, 32)
        row.BackgroundColor3 = (i == 1) and Color3.fromRGB(80, 60, 10)
            or (i == 2) and Color3.fromRGB(70, 70, 70)
            or (i == 3) and Color3.fromRGB(80, 50, 20)
            or Color3.fromRGB(40, 40, 40)
        row.BackgroundTransparency = 0.35
        row.ZIndex = 8
        Instance.new("UICorner", row).CornerRadius = UDim.new(0, 6)
        local rank = Instance.new("TextLabel", row)
        rank.Size = UDim2.new(0, 26, 1, 0)
        rank.Position = UDim2.new(0, 4, 0, 0)
        rank.BackgroundTransparency = 1
        rank.Text = "#" .. i
        rank.TextColor3 = Color3.fromRGB(255, 215, 0)
        rank.Font = Enum.Font.GothamBold
        rank.TextSize = 13
        rank.ZIndex = 9
        local nameLbl = Instance.new("TextLabel", row)
        nameLbl.Size = UDim2.new(1, -110, 1, 0)
        nameLbl.Position = UDim2.new(0, 34, 0, 0)
        nameLbl.BackgroundTransparency = 1
        nameLbl.Text = entry.Name
        nameLbl.TextColor3 = Color3.fromRGB(255, 255, 255)
        nameLbl.Font = Enum.Font.GothamBold
        nameLbl.TextSize = 12
        nameLbl.TextXAlignment = Enum.TextXAlignment.Left
        nameLbl.ZIndex = 9
        local coinsLbl = Instance.new("TextLabel", row)
        coinsLbl.Size = UDim2.new(0, 80, 1, 0)
        coinsLbl.Position = UDim2.new(1, -84, 0, 0)
        coinsLbl.BackgroundTransparency = 1
        coinsLbl.Text = tostring(entry.Coins) .. " 💰"
        coinsLbl.TextColor3 = Color3.fromRGB(255, 215, 0)
        coinsLbl.Font = Enum.Font.GothamBold
        coinsLbl.TextSize = 12
        coinsLbl.TextXAlignment = Enum.TextXAlignment.Right
        coinsLbl.ZIndex = 9
    end
end
renderLeaderboard()
task.spawn(function() while true do task.wait(3600); renderLeaderboard() end end)

-- UI хелперы
local function createToggle(parent, text, defaultState, callback)
    local frame = Instance.new("Frame", parent)
    frame.Size = UDim2.new(1, -10, 0, 38)
    frame.BackgroundColor3 = Color3.fromRGB(28, 20, 24)
    frame.BackgroundTransparency = 0.25
    frame.ZIndex = 7
    Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 8)
    local lbl = Instance.new("TextLabel", frame)
    lbl.Size = UDim2.new(1, -70, 1, 0)
    lbl.Position = UDim2.new(0, 12, 0, 0)
    lbl.BackgroundTransparency = 1
    lbl.Text = text
    lbl.TextColor3 = Color3.fromRGB(230, 230, 230)
    lbl.Font = Enum.Font.Gotham
    lbl.TextSize = 13
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.ZIndex = 8
    local btn = Instance.new("TextButton", frame)
    btn.Size = UDim2.new(0, 44, 0, 22)
    btn.Position = UDim2.new(1, -54, 0.5, -11)
    btn.BackgroundColor3 = defaultState and Color3.fromRGB(255, 50, 50) or Color3.fromRGB(50, 45, 50)
    btn.Text = ""
    btn.ZIndex = 8
    btn.Parent = frame
    Instance.new("UICorner", btn).CornerRadius = UDim.new(1, 0)
    local circle = Instance.new("Frame", btn)
    circle.Size = UDim2.new(0, 16, 0, 16)
    circle.Position = defaultState and UDim2.new(1, -18, 0.5, -8) or UDim2.new(0, 2, 0.5, -8)
    circle.BackgroundColor3 = Color3.new(1, 1, 1)
    circle.ZIndex = 9
    Instance.new("UICorner", circle).CornerRadius = UDim.new(1, 0)
    local state = defaultState
    btn.MouseButton1Click:Connect(function()
        state = not state
        btn.BackgroundColor3 = state and Color3.fromRGB(255, 50, 50) or Color3.fromRGB(50, 45, 50)
        circle.Position = state and UDim2.new(1, -18, 0.5, -8) or UDim2.new(0, 2, 0.5, -8)
        callback(state)
    end)
    return {btn = btn, circle = circle, state = state}
end

local function createButton(parent, text, callback)
    local btn = Instance.new("TextButton", parent)
    btn.Size = UDim2.new(1, -10, 0, 36)
    btn.BackgroundColor3 = Color3.fromRGB(40, 28, 35)
    btn.Text = text
    btn.TextColor3 = Color3.fromRGB(255, 255, 255)
    btn.Font = Enum.Font.GothamBold
    btn.TextSize = 13
    btn.ZIndex = 7
    Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 8)
    btn.MouseButton1Click:Connect(callback)
end

local function createLabel(parent, text)
    local lbl = Instance.new("TextLabel", parent)
    lbl.Size = UDim2.new(1, -10, 0, 24)
    lbl.BackgroundTransparency = 1
    lbl.Text = text
    lbl.TextColor3 = Color3.fromRGB(255, 50, 50)
    lbl.Font = Enum.Font.GothamBold
    lbl.TextSize = 13
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.ZIndex = 7
    return lbl
end

-- СЛАЙДЕР СКОРОСТИ ФАРМА
local function createSlider(parent, text, min, max, default, callback)
    local frame = Instance.new("Frame", parent)
    frame.Size = UDim2.new(1, -10, 0, 48)
    frame.BackgroundColor3 = Color3.fromRGB(28, 20, 24)
    frame.BackgroundTransparency = 0.25
    frame.ZIndex = 7
    Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 8)
    local lbl = Instance.new("TextLabel", frame)
    lbl.Size = UDim2.new(1, -20, 0, 20)
    lbl.Position = UDim2.new(0, 10, 0, 4)
    lbl.BackgroundTransparency = 1
    lbl.Text = text .. ": " .. default
    lbl.TextColor3 = Color3.fromRGB(230, 230, 230)
    lbl.Font = Enum.Font.GothamBold
    lbl.TextSize = 12
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.ZIndex = 8
    local bar = Instance.new("Frame", frame)
    bar.Size = UDim2.new(1, -20, 0, 6)
    bar.Position = UDim2.new(0, 10, 0, 30)
    bar.BackgroundColor3 = Color3.fromRGB(60, 60, 60)
    bar.ZIndex = 8
    Instance.new("UICorner", bar).CornerRadius = UDim.new(1, 0)
    local fill = Instance.new("Frame", bar)
    fill.Size = UDim2.new((default - min)/(max - min), 0, 1, 0)
    fill.BackgroundColor3 = Color3.fromRGB(255, 50, 50)
    fill.ZIndex = 9
    Instance.new("UICorner", fill).CornerRadius = UDim.new(1, 0)
    local knob = Instance.new("Frame", bar)
    knob.Size = UDim2.new(0, 16, 0, 16)
    knob.Position = UDim2.new((default - min)/(max - min), -8, 0.5, -8)
    knob.BackgroundColor3 = Color3.new(1, 1, 1)
    knob.ZIndex = 10
    Instance.new("UICorner", knob).CornerRadius = UDim.new(1, 0)
    local dragging = false
    bar.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 then dragging = true; main.Active = false end
    end)
    UIS.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 then dragging = false; main.Active = true end
    end)
    UIS.InputChanged:Connect(function(input)
        if dragging and input.UserInputType == Enum.UserInputType.MouseMovement then
            local pct = math.clamp((UIS:GetMouseLocation().X - bar.AbsolutePosition.X) / bar.AbsoluteSize.X, 0, 1)
            fill.Size = UDim2.new(pct, 0, 1, 0)
            knob.Position = UDim2.new(pct, -8, 0.5, -8)
            local val = math.floor(min + (max - min) * pct)
            lbl.Text = text .. ": " .. val
            callback(val)
        end
    end)
end

-- Вкладки
createToggle(pageESP, t("playeresp"), CONFIG.ESP_Players, function(s) CONFIG.ESP_Players = s end)
createToggle(pageESP, t("coinesp"), CONFIG.ESP_Coins, function(s) CONFIG.ESP_Coins = s end)
createToggle(pageESP, t("gunesp"), CONFIG.ESP_Guns, function(s) CONFIG.ESP_Guns = s end)
createToggle(pageESP, t("exsuttags"), CONFIG.ExsutTags, function(s) CONFIG.ExsutTags = s end)

createToggle(pageLocal, t("speedhack"), CONFIG.SpeedHack, function(s) CONFIG.SpeedHack = s end)
createToggle(pageLocal, t("infjump"), CONFIG.InfiniteJump, function(s) CONFIG.InfiniteJump = s end)
createToggle(pageLocal, t("fly"), CONFIG.Fly, function(s) CONFIG.Fly = s end)
createToggle(pageLocal, t("noclip"), CONFIG.Noclip, function(s) CONFIG.Noclip = s end)
createToggle(pageLocal, t("bighitbox"), CONFIG.BigHitbox, function(s) CONFIG.BigHitbox = s end)

createToggle(pageAim, t("aimmurder"), CONFIG.AimbotMurderer, function(s) CONFIG.AimbotMurderer = s end)
createToggle(pageAim, t("aimsheriff"), CONFIG.AimbotSheriff, function(s) CONFIG.AimbotSheriff = s end)
createToggle(pageAim, t("autoshoot"), CONFIG.AutoShoot, function(s) CONFIG.AutoShoot = s end)
createToggle(pageAim, t("killaura"), CONFIG.KillAura, function(s) CONFIG.KillAura = s end)
createToggle(pageAim, t("gungrab"), CONFIG.GunGrabber, function(s) CONFIG.GunGrabber = s end)
createToggle(pageAim, t("autoequip"), CONFIG.AutoEquip, function(s) CONFIG.AutoEquip = s end)
createToggle(pageAim, t("proxknife"), CONFIG.ProximityKnife, function(s) CONFIG.ProximityKnife = s end)
createToggle(pageAim, t("fov"), CONFIG.FOVEnabled, function(s) CONFIG.FOVEnabled = s end)

createToggle(pageMisc, t("autorejoin"), CONFIG.AutoRejoin, function(s) CONFIG.AutoRejoin = s end)
createToggle(pageMisc, t("fpsboost"), CONFIG.FPSBoost, function(s) CONFIG.FPSBoost = s end)
createToggle(pageMisc, t("coinhud"), CONFIG.CoinHUD, function(s) CONFIG.CoinHUD = s end)
createToggle(pageMisc, t("antiafk"), CONFIG.AntiAFK, function(s) CONFIG.AntiAFK = s end)
createToggle(pageMisc, t("godmode"), CONFIG.GodMode, function(s) CONFIG.GodMode = s end)
createToggle(pageMisc, t("antiknock"), CONFIG.AutoKnockback, function(s) CONFIG.AutoKnockback = s end)
createToggle(pageMisc, t("sprint"), CONFIG.SprintWhenChased, function(s) CONFIG.SprintWhenChased = s end)
createToggle(pageMisc, t("autosave"), CONFIG.AutoSave, function(s) CONFIG.AutoSave = s end)

-- FARM
createLabel(pageFarm, "— АВТОФАРМ (EXSUT) —")
local farmBtn = createToggle(pageFarm, t("autofarm"), false, function(s)
    CONFIG.AutoFarm = s
    if s then startZynicFarm() else stopZynicFarm() end
end)
autoFarmToggleRef = farmBtn
createSlider(pageFarm, t("speed"), 10, 150, 25, function(val)
    CONFIG.Speed = val
    rt.walkspeed = val
end)

-- ПАНЕЛЬ ПРОФИТА (2 части)
createLabel(pageFarm, "📊 ПРОФИТ")
local profitFrame = Instance.new("Frame", pageFarm)
profitFrame.Size = UDim2.new(1, -10, 0, 170)
profitFrame.BackgroundColor3 = Color3.fromRGB(28, 20, 24)
profitFrame.BackgroundTransparency = 0.25
profitFrame.ZIndex = 7
Instance.new("UICorner", profitFrame).CornerRadius = UDim.new(0, 8)

local leftDiag = Instance.new("Frame", profitFrame)
leftDiag.Size = UDim2.new(0.5, -5, 1, -10)
leftDiag.Position = UDim2.new(0, 5, 0, 5)
leftDiag.BackgroundTransparency = 1
leftDiag.ZIndex = 8
leftDiag.Parent = profitFrame

local diagTitle = Instance.new("TextLabel", leftDiag)
diagTitle.Size = UDim2.new(1, 0, 0, 18)
diagTitle.BackgroundTransparency = 1
diagTitle.Text = "График по дням"
diagTitle.TextColor3 = Color3.fromRGB(255, 215, 0)
diagTitle.Font = Enum.Font.GothamBold
diagTitle.TextSize = 11
diagTitle.ZIndex = 9
diagTitle.Parent = leftDiag

local graphFrame = Instance.new("Frame", leftDiag)
graphFrame.Size = UDim2.new(1, 0, 1, -22)
graphFrame.Position = UDim2.new(0, 0, 0, 22)
graphFrame.BackgroundColor3 = Color3.fromRGB(15, 12, 18)
graphFrame.ZIndex = 9
graphFrame.Parent = leftDiag
Instance.new("UICorner", graphFrame).CornerRadius = UDim.new(0, 6)

local rightStats = Instance.new("Frame", profitFrame)
rightStats.Size = UDim2.new(0.5, -5, 1, -10)
rightStats.Position = UDim2.new(0.5, 0, 0, 5)
rightStats.BackgroundTransparency = 1
rightStats.ZIndex = 8
rightStats.Parent = profitFrame

local totalCoinsLbl = Instance.new("TextLabel", rightStats)
totalCoinsLbl.Size = UDim2.new(1, 0, 0, 22)
totalCoinsLbl.Position = UDim2.new(0, 0, 0, 0)
totalCoinsLbl.BackgroundTransparency = 1
totalCoinsLbl.Text = t("total") .. ": 0"
totalCoinsLbl.TextColor3 = Color3.fromRGB(255, 215, 0)
totalCoinsLbl.Font = Enum.Font.GothamBold
totalCoinsLbl.TextSize = 12
totalCoinsLbl.TextXAlignment = Enum.TextXAlignment.Left
totalCoinsLbl.ZIndex = 9
totalCoinsLbl.Parent = rightStats

local perDayLbl = Instance.new("TextLabel", rightStats)
perDayLbl.Size = UDim2.new(1, 0, 0, 22)
perDayLbl.Position = UDim2.new(0, 0, 0, 22)
perDayLbl.BackgroundTransparency = 1
perDayLbl.Text = t("perday") .. ": 0"
perDayLbl.TextColor3 = Color3.fromRGB(255, 255, 255)
perDayLbl.Font = Enum.Font.GothamBold
perDayLbl.TextSize = 12
perDayLbl.TextXAlignment = Enum.TextXAlignment.Left
perDayLbl.ZIndex = 9
perDayLbl.Parent = rightStats

local perRoundLbl = Instance.new("TextLabel", rightStats)
perRoundLbl.Size = UDim2.new(1, 0, 0, 22)
perRoundLbl.Position = UDim2.new(0, 0, 0, 44)
perRoundLbl.BackgroundTransparency = 1
perRoundLbl.Text = t("perround") .. ": 0"
perRoundLbl.TextColor3 = Color3.fromRGB(200, 200, 200)
perRoundLbl.Font = Enum.Font.GothamBold
perRoundLbl.TextSize = 12
perRoundLbl.TextXAlignment = Enum.TextXAlignment.Left
perRoundLbl.ZIndex = 9
perRoundLbl.Parent = rightStats

local roundsDayLbl = Instance.new("TextLabel", rightStats)
roundsDayLbl.Size = UDim2.new(1, 0, 0, 22)
roundsDayLbl.Position = UDim2.new(0, 0, 0, 66)
roundsDayLbl.BackgroundTransparency = 1
roundsDayLbl.Text = t("roundsday") .. ": 0"
roundsDayLbl.TextColor3 = Color3.fromRGB(200, 200, 200)
roundsDayLbl.Font = Enum.Font.GothamBold
roundsDayLbl.TextSize = 12
roundsDayLbl.TextXAlignment = Enum.TextXAlignment.Left
roundsDayLbl.ZIndex = 9
roundsDayLbl.Parent = rightStats

local function updateProfitPanel()
    local perRound = CONFIG.CoinsPerRound
    local roundsPerHour = 3600 / CONFIG.RoundDuration
    local perDay = perRound * roundsPerHour * 24
    local roundsDay = roundsPerHour * 24
    totalCoinsLbl.Text = t("total") .. ": " .. totalCoins
    perDayLbl.Text = t("perday") .. ": " .. math.floor(perDay)
    perRoundLbl.Text = t("perround") .. ": " .. perRound
    roundsDayLbl.Text = t("roundsday") .. ": " .. math.floor(roundsDay)
    for _, b in ipairs(graphBars) do b:Destroy() end
    graphBars = {}
    local days = {}
    for d, c in pairs(dailyCoins) do table.insert(days, {day = d, coins = c}) end
    table.sort(days, function(a, b) return a.day < b.day end)
    local maxCoins = 1
    for _, d in ipairs(days) do if d.coins > maxCoins then maxCoins = d.coins end end
    for i, d in ipairs(days) do
        if i > 10 then break end
        local h = (d.coins / maxCoins) * (graphFrame.AbsoluteSize.Y - 10)
        local bar = Instance.new("Frame", graphFrame)
        bar.Size = UDim2.new(0, 14, 0, h)
        bar.Position = UDim2.new(0, (i - 1) * 18 + 4, 1, -h - 2)
        bar.BackgroundColor3 = Color3.fromRGB(255, 50, 50)
        bar.ZIndex = 10
        Instance.new("UICorner", bar).CornerRadius = UDim.new(0, 3)
        table.insert(graphBars, bar)
    end
end

task.spawn(function()
    while true do
        task.wait(5)
        updateProfitPanel()
    end
end)

-- TELEPORT
createButton(pageTeleport, t("serverhop"), function()
    pcall(function() TeleportService:Teleport(game.PlaceId, LP) end)
end)
createButton(pageTeleport, t("rejoin"), function()
    pcall(function() TeleportService:Teleport(game.PlaceId, LP) end)
end)

-- SETTINGS
local langBtn = Instance.new("TextButton", pageSettings)
langBtn.Size = UDim2.new(1, -10, 0, 36)
langBtn.BackgroundColor3 = Color3.fromRGB(40, 28, 35)
langBtn.Text = "🌐 " .. t("lang") .. ": RU"
langBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
langBtn.Font = Enum.Font.GothamBold
langBtn.TextSize = 13
langBtn.ZIndex = 7
Instance.new("UICorner", langBtn).CornerRadius = UDim.new(0, 8)
langBtn.MouseButton1Click:Connect(function()
    LANG = (LANG == "ru") and "en" or "ru"
    langBtn.Text = "🌐 " .. t("lang") .. ": " .. LANG:upper()
    title.Text = t("title")
end)

createToggle(pageSettings, t("snowmap"), CONFIG.SnowOnMap, function(s) CONFIG.SnowOnMap = s end)
createToggle(pageSettings, t("snowpanel"), CONFIG.SnowOnPanel, function(s) CONFIG.SnowOnPanel = s end)

-- ПРОФИЛЬ
local profilePanel = Instance.new("Frame", main)
profilePanel.Size = UDim2.new(1, -20, 0, 70)
profilePanel.Position = UDim2.new(0.5, -290, 1, -76)
profilePanel.BackgroundColor3 = Color3.fromRGB(15, 10, 14)
profilePanel.BackgroundTransparency = 0.35
profilePanel.ZIndex = 6
Instance.new("UICorner", profilePanel).CornerRadius = UDim.new(0, 14)
Instance.new("UIStroke", profilePanel).Color = Color3.fromRGB(255, 50, 50)

local avatarImg = Instance.new("ImageLabel", profilePanel)
avatarImg.Size = UDim2.new(0, 48, 0, 48)
avatarImg.Position = UDim2.new(0, 12, 0.5, -24)
avatarImg.BackgroundColor3 = Color3.fromRGB(30, 20, 25)
avatarImg.ZIndex = 8
avatarImg.Parent = profilePanel
Instance.new("UICorner", avatarImg).CornerRadius = UDim.new(1, 0)

task.spawn(function()
    local ok, thumb = pcall(function()
        return Players:GetUserThumbnailAsync(LP.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size48x48)
    end)
    if ok and thumb then avatarImg.Image = thumb end
end)

local nameLbl = Instance.new("TextLabel", profilePanel)
nameLbl.Size = UDim2.new(0, 200, 0, 20)
nameLbl.Position = UDim2.new(0, 70, 0, 5)
nameLbl.BackgroundTransparency = 1
nameLbl.Text = LP.DisplayName .. " (@" .. LP.Name .. ")"
nameLbl.TextColor3 = Color3.fromRGB(255, 255, 255)
nameLbl.Font = Enum.Font.GothamBold
nameLbl.TextSize = 13
nameLbl.TextXAlignment = Enum.TextXAlignment.Left
nameLbl.ZIndex = 8
nameLbl.Parent = profilePanel

profileTimeLbl = Instance.new("TextLabel", profilePanel)
profileTimeLbl.Size = UDim2.new(0, 200, 0, 14)
profileTimeLbl.Position = UDim2.new(0, 70, 0, 24)
profileTimeLbl.BackgroundTransparency = 1
profileTimeLbl.Text = t("gametime") .. ": 00:00"
profileTimeLbl.TextColor3 = Color3.fromRGB(200, 200, 200)
profileTimeLbl.Font = Enum.Font.GothamBold
profileTimeLbl.TextSize = 10
profileTimeLbl.TextXAlignment = Enum.TextXAlignment.Left
profileTimeLbl.ZIndex = 8
profileTimeLbl.Parent = profilePanel

profileCoinsLbl = Instance.new("TextLabel", profilePanel)
profileCoinsLbl.Size = UDim2.new(0, 200, 0, 14)
profileCoinsLbl.Position = UDim2.new(0, 70, 0, 38)
profileCoinsLbl.BackgroundTransparency = 1
profileCoinsLbl.Text = t("total") .. ": 0"
profileCoinsLbl.TextColor3 = Color3.fromRGB(255, 215, 0)
profileCoinsLbl.Font = Enum.Font.GothamBold
profileCoinsLbl.TextSize = 10
profileCoinsLbl.TextXAlignment = Enum.TextXAlignment.Left
profileCoinsLbl.ZIndex = 8
profileCoinsLbl.Parent = profilePanel

profileDeathsLbl = Instance.new("TextLabel", profilePanel)
profileDeathsLbl.Size = UDim2.new(0, 200, 0, 14)
profileDeathsLbl.Position = UDim2.new(0, 70, 0, 52)
profileDeathsLbl.BackgroundTransparency = 1
profileDeathsLbl.Text = t("deaths") .. ": 0"
profileDeathsLbl.TextColor3 = Color3.fromRGB(255, 100, 100)
profileDeathsLbl.Font = Enum.Font.GothamBold
profileDeathsLbl.TextSize = 10
profileDeathsLbl.TextXAlignment = Enum.TextXAlignment.Left
profileDeathsLbl.ZIndex = 8
profileDeathsLbl.Parent = profilePanel

local tgLbl = Instance.new("TextLabel", profilePanel)
tgLbl.Size = UDim2.new(0, 120, 0, 20)
tgLbl.Position = UDim2.new(1, -130, 0.5, -10)
tgLbl.BackgroundTransparency = 1
tgLbl.Text = "📱 @ExsutClub"
tgLbl.TextColor3 = Color3.fromRGB(0, 170, 255)
tgLbl.Font = Enum.Font.GothamBold
tgLbl.TextSize = 11
tgLbl.TextXAlignment = Enum.TextXAlignment.Right
tgLbl.ZIndex = 8
tgLbl.Parent = profilePanel
tgLbl.MouseButton1Click:Connect(function()
    pcall(function() setclipboard("@ExsutClub") end)
end)

task.spawn(function()
    while true do
        task.wait(1)
        if profileTimeLbl then
            local elapsed = tick() - playTimeStart
            local h = math.floor(elapsed / 3600)
            local m = math.floor((elapsed % 3600) / 60)
            local s = math.floor(elapsed % 60)
            profileTimeLbl.Text = string.format("%s: %02d:%02d:%02d", t("gametime"), h, m, s)
        end
        if profileCoinsLbl then
            profileCoinsLbl.Text = t("total") .. ": " .. totalCoins
        end
        if profileDeathsLbl then
            profileDeathsLbl.Text = t("deaths") .. ": " .. deathsCount
        end
    end
end)

-- СТРАЖ ТЕЛЕПОРТА + АВТОСМЕРТЬ + АВТОПЕРЕКЛЮЧЕНИЕ
task.spawn(function()
    while true do
        task.wait(0.5)
        local char = LP.Character
        local hrp = char and char:FindFirstChild("HumanoidRootPart")
        if hrp then
            local now = tick()
            local jump = (hrp.Position - lastHrpPos).Magnitude
            if lastHrpPos ~= Vector3.new(0,0,0) and jump > 120 and now - lastTeleportReset > 1 then
                stopZynicFarm()
                lastTeleportReset = now
            end
            lastHrpPos = hrp.Position
        end
        if CONFIG.AutoDeath or CONFIG.AutoFarmAutoSwitch then
            local count = getBagCoinCount()
            local lobby = isInLobbyCache
            local char = LP.Character
            local hum = char and char:FindFirstChildOfClass("Humanoid")
            if lobby then
                if CONFIG.AutoFarm and CONFIG.AutoFarmAutoSwitch then
                    CONFIG.AutoFarm = false
                    farmDisabledByLobby = true
                    if autoFarmToggleRef then
                        autoFarmToggleRef.btn.BackgroundColor3 = Color3.fromRGB(50,45,50)
                        autoFarmToggleRef.circle.Position = UDim2.new(0,2,0.5,-8)
                    end
                    stopZynicFarm()
                end
                stopZynicFarm()
            else
                if count >= CONFIG.AutoDeathBagLimit and not waitingForBagReset then
                    if CONFIG.AutoDeath then
                        waitingForBagReset = true
                        if CONFIG.AutoFarmAutoSwitch then
                            CONFIG.AutoFarm = false
                            if autoFarmToggleRef then
                                autoFarmToggleRef.btn.BackgroundColor3 = Color3.fromRGB(50,45,50)
                                autoFarmToggleRef.circle.Position = UDim2.new(0,2,0.5,-8)
                            end
                        end
                        stopZynicFarm()
                        updateLeaderboardEntry(LP.Name, count)
                        if hum and hum.Health > 0 then hum.Health = 0 end
                        task.wait(3)
                        collected = {}
                    end
                elseif count == 0 and CONFIG.AutoFarmAutoSwitch then
                    if not CONFIG.AutoFarm and not farmDisabledByLobby then
                        CONFIG.AutoFarm = true
                        if autoFarmToggleRef then
                            autoFarmToggleRef.btn.BackgroundColor3 = Color3.fromRGB(255,50,50)
                            autoFarmToggleRef.circle.Position = UDim2.new(1,-18,0.5,-8)
                        end
                        startZynicFarm()
                    end
                    waitingForBagReset = false
                end
            end
        end
    end
end)

print("✅ ExsutClub V95 FULL загружен! Фикс фарма + скорость + профит + профиль.")
