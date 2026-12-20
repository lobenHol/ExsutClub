-- ============================================================
-- ExsutClub | Clean v6.2 — ПОЛНЫЙ, БЕЗ СОКРАЩЕНИЙ
-- Исправлено: телепорт 772, UnderMap (голова), анти-флинг,
-- поиск серверов 0/1/2/3, оптимизация для слабых устройств
-- ============================================================
if _G.ExsutClubCleanLoaded then return end
_G.ExsutClubCleanLoaded = true

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local UIS = game:GetService("UserInputService")
local HttpService = game:GetService("HttpService")
local VirtualUser = game:GetService("VirtualUser")
local TeleportService = game:GetService("TeleportService")
local LP = Players.LocalPlayer

local DEBUG = false

local function log(...)
    if DEBUG then print("[ExsutClub]", ...) end
end

local function logAlways(...)
    print("[ExsutClub]", ...)
end

-- ============================================================
-- СОСТОЯНИЕ (объявлено ДО анти-АФК, чтобы анти-АФК видел State.Busy)
-- ============================================================
local State = {
    Speed = 60,
    OffsetY = 2.0,
    ArriveDist = 1.5,
    Mode = "Normal",         -- "Normal" | "UnderMap"
    Noclip = true,
    Farm = true,
    Enabled = true,
    Collected = 0,
    IsLobby = true,
    Busy = false,
    CoinRadius = 200,
    CollectPause = 0.2,
    Fly = false,
    AutoDeath = true,
    AutoDeathLimit = 40,
    AntiMurderer = true,
    MurdererSafeDist = 30,
    AntiFling = true,        -- анти-флинг
}

-- ============================================================
-- АНТИ-AFK
-- ============================================================
local AntiAFKEnabled = true

LP.Idled:Connect(function()
    if not AntiAFKEnabled then return end
    pcall(function()
        VirtualUser:CaptureController()
        VirtualUser:ClickButton2(Vector2.new())
    end)
end)

task.spawn(function()
    while true do
        task.wait(15)
        if AntiAFKEnabled then
            pcall(function()
                VirtualUser:CaptureController()
                VirtualUser:ClickButton2(Vector2.new())
            end)
            local char = LP.Character
            if char then
                local hum = char:FindFirstChildOfClass("Humanoid")
                if hum then hum.Jump = true end
            end
        end
    end
end)

task.spawn(function()
    while true do
        task.wait(8)
        if AntiAFKEnabled and not State.Busy then
            local char = LP.Character
            if char then
                local root = char:FindFirstChild("HumanoidRootPart")
                local hum = char:FindFirstChildOfClass("Humanoid")
                if root and hum and hum.Health > 0 then
                    root.CFrame = root.CFrame * CFrame.new(0, 0.01, 0)
                end
            end
        end
    end
end)

-- ============================================================
-- УТИЛИТЫ UI
-- ============================================================
local function getGuiParent()
    if gethui then
        local ok, h = pcall(gethui)
        if ok and h then return h end
    end
    local ok, cg = pcall(function() return game:GetService("CoreGui") end)
    if ok and cg then return cg end
    return LP:WaitForChild("PlayerGui")
end

-- ============================================================
-- АНТИ-ФЛИНГ (гасит скорость/отбрасывание, не мешает AlignPosition)
-- ============================================================
RunService.Heartbeat:Connect(function()
    if not State.AntiFling then return end
    if not State.Enabled then return end
    if State.Busy then return end  -- во время полёта не трогаем
    local char = LP.Character
    if not char then return end
    local root = char:FindFirstChild("HumanoidRootPart")
    if not root then return end
    local vel = root.AssemblyLinearVelocity
    if vel.Magnitude > State.Speed * 1.5 then
        root.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
    end
end)

-- ============================================================
-- РОЛИ (кэш 2 сек)
-- ============================================================
local roleCache = {}
local lastRoleScan = -math.huge
local ROLE_SCAN_INTERVAL = 2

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

local function refreshRoles()
    local now = tick()
    if now - lastRoleScan < ROLE_SCAN_INTERVAL then return end
    lastRoleScan = now
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LP and plr.Character then
            roleCache[plr] = nil
            detectRole(plr)
        end
    end
end

LP.CharacterAdded:Connect(function()
    roleCache = {}
end)

-- ============================================================
-- МОНЕТЫ (кэш 1 сек, рекурсия с ограничением глубины)
-- ============================================================
local coinCache = {}
local lastCoinScan = -math.huge
local COIN_SCAN_INTERVAL = 1.0

local function isCoin(obj)
    if not obj:IsA("BasePart") then return false end
    local n = obj.Name
    if n == "Coin_Server" or n == "MainCoin" then return true end
    local lower = n:lower()
    if lower == "coin" or lower:match("^coin") then return true end
    if obj:GetAttribute("Coin") then return true end
    return false
end

local function scanForCoins(container, depth)
    if depth > 6 then return end
    for _, child in ipairs(container:GetChildren()) do
        if child:IsA("BasePart") then
            if isCoin(child) and child:GetAttribute("CFBusy") ~= true and child.Transparency < 1 then
                table.insert(coinCache, child)
            end
        elseif child:IsA("Model") or child:IsA("Folder") then
            scanForCoins(child, depth + 1)
        end
    end
end

local function refreshCoinCache()
    local now = tick()
    if now - lastCoinScan < COIN_SCAN_INTERVAL then return end
    lastCoinScan = now
    coinCache = {}
    scanForCoins(Workspace, 0)
end

local function hasNearbyCoin(pos, radius)
    refreshCoinCache()
    for _, obj in ipairs(coinCache) do
        if obj and obj.Parent and (obj.Position - pos).Magnitude <= radius then
            return true
        end
    end
    return false
end

local function countNearbyCoins(pos, radius)
    refreshCoinCache()
    local count = 0
    for _, obj in ipairs(coinCache) do
        if obj and obj.Parent and (obj.Position - pos).Magnitude <= radius then
            count = count + 1
        end
    end
    return count
end

local function getMurdererPositions()
    local list = {}
    if not State.AntiMurderer then return list end
    refreshRoles()
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LP and plr.Character and detectRole(plr) == "Murderer" then
            local hrp = plr.Character:FindFirstChild("HumanoidRootPart")
            if hrp then
                table.insert(list, hrp.Position)
            end
        end
    end
    return list
end

local function findNearestCoin(pos)
    refreshCoinCache()
    local murdererPositions = getMurdererPositions()
    local best, bestDist = nil, math.huge
    for _, obj in ipairs(coinCache) do
        if obj and obj.Parent then
            local safe = true
            if #murdererPositions > 0 then
                for _, mpos in ipairs(murdererPositions) do
                    if (mpos - obj.Position).Magnitude <= State.MurdererSafeDist then
                        safe = false
                        break
                    end
                end
            end
            if safe then
                local d = (obj.Position - pos).Magnitude
                if d < bestDist then
                    bestDist = d
                    best = obj
                end
            end
        end
    end
    return best
end

-- ============================================================
-- МЕШКИ (кэш 1 сек)
-- ============================================================
local BAG_NAMES = { "Coin", "Egg", "BeachBall", "Candy", "SnowToken" }
local BAG_SET = {}
for _, n in ipairs(BAG_NAMES) do BAG_SET[n] = true end

local function getBagCoinCount()
    local pgui = LP:FindFirstChild("PlayerGui")
    if not pgui then return 0 end
    local mainGui = pgui:FindFirstChild("MainGUI")
    if not mainGui then return 0 end
    local gameGui = mainGui:FindFirstChild("Game")
    local coinBags = gameGui and gameGui:FindFirstChild("CoinBags")
    local container = coinBags and coinBags:FindFirstChild("Container")
    if not container then return 0 end

    local maxCount = 0
    for _, bag in ipairs(container:GetChildren()) do
        if BAG_SET[bag.Name] then
            local currencyFrame = bag:FindFirstChild("CurrencyFrame")
            local icon = currencyFrame and currencyFrame:FindFirstChild("Icon")
            local coinsLabel = icon and icon:FindFirstChild("Coins")
            if coinsLabel and coinsLabel:IsA("TextLabel") then
                local n = tonumber(coinsLabel.Text)
                if n and n > maxCount then maxCount = n end
            end
        end
    end
    return maxCount
end

local lastBagCheck = 0
local cachedBagCount = 0
local function getBagCoinCountCached()
    local now = tick()
    if now - lastBagCheck < 1.0 then return cachedBagCount end
    lastBagCheck = now
    cachedBagCount = getBagCoinCount()
    return cachedBagCount
end

local function isBagFull()
    return getBagCoinCountCached() >= State.AutoDeathLimit
end

-- ============================================================
-- ДВИЖЕНИЕ (Normal)
-- ============================================================
local function moveTo(targetPos, offsetY)
    local char = LP.Character
    if not char then return false end
    local root = char:FindFirstChild("HumanoidRootPart")
    local hum = char:FindFirstChildOfClass("Humanoid")
    if not root or not hum then return false end

    hum.PlatformStand = true

    local attach = Instance.new("Attachment")
    attach.Parent = root

    local align = Instance.new("AlignPosition")
    align.Attachment0 = attach
    align.Mode = Enum.PositionAlignmentMode.OneAttachment
    align.MaxForce = math.huge
    align.MaxVelocity = State.Speed
    align.Responsiveness = 10
    align.Position = targetPos - Vector3.new(0, offsetY, 0)
    align.Parent = root

    local arrived = false
    local start = os.clock()
    local lastSpeed = State.Speed

    local conn
    conn = RunService.Heartbeat:Connect(function()
        if not State.Enabled or not State.Farm then
            conn:Disconnect()
            return
        end
        if not root or not root.Parent then
            conn:Disconnect()
            return
        end

        if State.Speed ~= lastSpeed then
            lastSpeed = State.Speed
            align.MaxVelocity = lastSpeed
        end

        local cur = root.Position
        local goal = targetPos - Vector3.new(0, offsetY, 0)
        if (goal - cur).Magnitude <= State.ArriveDist then
            arrived = true
            align.Enabled = false
            conn:Disconnect()
            return
        end

        if (align.Position - goal).Magnitude > 1 then
            align.Position = goal
        end
    end)

    while conn.Connected and os.clock() - start < 12 do
        task.wait(0.05)
    end
    if conn.Connected then conn:Disconnect() end

    align:Destroy()
    attach:Destroy()

    if hum then
        hum.PlatformStand = false
    end
    return arrived
end

-- ============================================================
-- ДВИЖЕНИЕ (UnderMap — ИСПРАВЛЕНО: голова касается монеты СВЕРХУ)
-- Цель ставим так, чтобы голова была в монете: root.Position = coin - (0, 2.5, 0)
-- ============================================================
local function moveUnderMap(targetPos)
    local char = LP.Character
    if not char then return false end
    local root = char:FindFirstChild("HumanoidRootPart")
    local hum = char:FindFirstChildOfClass("Humanoid")
    if not root or not hum then return false end

    hum.PlatformStand = true

    -- Root внизу, голова выше на ~2.5 -> ставим root на coin - 2.5, чтобы голова касалась монеты
    local goal = targetPos - Vector3.new(0, 2.5, 0)

    local attach = Instance.new("Attachment")
    attach.Parent = root

    local align = Instance.new("AlignPosition")
    align.Attachment0 = attach
    align.Mode = Enum.PositionAlignmentMode.OneAttachment
    align.MaxForce = math.huge
    align.MaxVelocity = State.Speed
    align.Responsiveness = 10
    align.Position = goal
    align.Parent = root

    local arrived = false
    local start = os.clock()
    local lastSpeed = State.Speed

    local conn
    conn = RunService.Heartbeat:Connect(function()
        if not State.Enabled or not State.Farm then
            conn:Disconnect()
            return
        end
        if not root or not root.Parent then
            conn:Disconnect()
            return
        end

        if State.Speed ~= lastSpeed then
            lastSpeed = State.Speed
            align.MaxVelocity = lastSpeed
        end

        local cur = root.Position
        if (goal - cur).Magnitude <= State.ArriveDist then
            arrived = true
            align.Enabled = false
            conn:Disconnect()
            return
        end

        if (align.Position - goal).Magnitude > 1 then
            align.Position = goal
        end
    end)

    while conn.Connected and os.clock() - start < 12 do
        task.wait(0.05)
    end
    if conn.Connected then conn:Disconnect() end

    align:Destroy()
    attach:Destroy()

    if hum then
        hum.PlatformStand = false
    end
    return arrived
end

-- ============================================================
-- СБОР (усиленный: проверяем CoinVisual и повторно)
-- ============================================================
local function tryCollect(coin)
    if not coin or not coin.Parent then return false end

    task.wait(State.CollectPause)

    if not coin or not coin.Parent then return true end
    if coin.Transparency >= 1 then return true end

    -- проверяем CoinVisual (MeshPart), он может исчезнуть раньше
    local visual = coin:FindFirstChild("CoinVisual")
    if visual and visual:IsA("BasePart") and visual.Transparency >= 1 then return true end

    task.wait(0.1)
    if not coin or not coin.Parent then return true end
    if coin.Transparency >= 1 then return true end
    if visual and visual:IsA("BasePart") and visual.Transparency >= 1 then return true end

    return false
end

-- ============================================================
-- АВТОСМЕРТЬ
-- ============================================================
local deathCooldown = 0
local function autoDeath()
    if not State.AutoDeath then return end
    local now = tick()
    if now - deathCooldown < 2 then return end
    deathCooldown = now
    local char = LP.Character
    if not char then return end
    local hum = char:FindFirstChildOfClass("Humanoid")
    if hum and hum.Health > 0 then
        hum.Health = 0
        log("Автосмерть: мешок заполнен (" .. State.AutoDeathLimit .. ")")
    end
end

-- ============================================================
-- ОСНОВНОЙ ЦИКЛ
-- ============================================================
local function mainLoop()
    while State.Enabled and LP.Parent do
        local ok, err = pcall(function()
            local char = LP.Character
            local root = char and char:FindFirstChild("HumanoidRootPart")
            local hum = char and char:FindFirstChildOfClass("Humanoid")

            if root and hum and hum.Health > 0 then
                State.IsLobby = not hasNearbyCoin(root.Position, State.CoinRadius)
            else
                State.IsLobby = true
            end

            if State.AutoDeath and hum and hum.Health > 0 and isBagFull() then
                autoDeath()
                task.wait(0.5)
            end

            if not State.Farm or State.IsLobby or State.Busy then
                task.wait(0.35)
            elseif not root then
                task.wait(0.35)
            else
                local coin = findNearestCoin(root.Position)
                if not coin then
                    task.wait(0.4)
                else
                    State.Busy = true
                    if coin and coin.Parent then
                        coin:SetAttribute("CFBusy", true)
                    end

                    local arrived
                    if State.Mode == "UnderMap" then
                        arrived = moveUnderMap(coin.Position)
                    else
                        arrived = moveTo(coin.Position, 0)
                    end

                    if arrived and coin and coin.Parent then
                        local collected = tryCollect(coin)
                        if collected then
                            State.Collected = State.Collected + 1
                            log("Собрано:", State.Collected)
                        else
                            -- повторная попытка для UnderMap: дожать головой
                            if State.Mode == "UnderMap" then
                                task.wait(0.1)
                                if coin and coin.Parent then
                                    collected = tryCollect(coin)
                                end
                            end
                            if not collected then
                                log("Не собралось")
                            end
                        end
                    end

                    if coin and coin.Parent then
                        coin:SetAttribute("CFBusy", false)
                    end
                    State.Busy = false
                    task.wait(0.05)
                end
            end
        end)
        if not ok then
            log("mainLoop error:", err)
            State.Busy = false
            task.wait(0.5)
        end
    end
    State.Busy = false
end

-- ============================================================
-- НОКЛИП + ФЛАЙ
-- ============================================================
local cachedParts = {}
local lastPartScan = -math.huge
local PART_SCAN_INTERVAL = 1

local function refreshParts()
    local now = tick()
    if now - lastPartScan < PART_SCAN_INTERVAL then return end
    lastPartScan = now
    cachedParts = {}
    local char = LP.Character
    if not char then return end
    for _, p in ipairs(char:GetDescendants()) do
        if p:IsA("BasePart") then
            table.insert(cachedParts, p)
        end
    end
end

LP.CharacterAdded:Connect(function()
    cachedParts = {}
    lastPartScan = -math.huge
end)

RunService.Stepped:Connect(function()
    if not State.Enabled then return end
    local char = LP.Character
    if not char then return end

    refreshParts()

    local shouldNoclip = State.Noclip or (State.Farm and not State.IsLobby)
    if shouldNoclip then
        for _, p in ipairs(cachedParts) do
            if p and p.Parent then
                p.CanCollide = false
            end
        end
    end

    local root = char:FindFirstChild("HumanoidRootPart")
    if root then
        if State.Fly and not State.Busy and not State.Farm then
            root.Anchored = true
        else
            if root.Anchored then root.Anchored = false end
        end
    end
end)

-- ============================================================
-- ПОИСК СЕРВЕРА (ИСПРАВЛЕНО: 772, 0 игроков, retry)
-- ============================================================
local function fetchServers()
    local placeId = game.PlaceId
    -- Public список
    local url = string.format(
        "https://games.roblox.com/v1/games/%d/servers/Public?limit=100&sortOrder=Asc",
        placeId
    )
    local ok, raw = pcall(function() return game:HttpGet(url) end)
    if not ok or not raw then return {} end
    local ok2, data = pcall(function() return HttpService:JSONDecode(raw) end)
    if not ok2 or type(data) ~= "table" or not data.data then return {} end

    local list = {}
    for _, srv in ipairs(data.data) do
        if srv.id and srv.id ~= game.JobId then
            local playing = srv.playing or 0
            local maxPlayers = srv.maxPlayers or 0
            if maxPlayers == 0 or playing < maxPlayers then
                table.insert(list, {id = srv.id, playing = playing, maxPlayers = maxPlayers})
            end
        end
    end
    return list
end

local function findServerByPlayers(maxPlayers)
    local list = fetchServers()
    if #list == 0 then
        logAlways("Список серверов пуст")
        return nil
    end

    -- 1) точное совпадение playing == maxPlayers (0/1/2/3)
    local exact = {}
    for _, srv in ipairs(list) do
        if srv.playing == maxPlayers then
            table.insert(exact, srv)
        end
    end
    if #exact > 0 then
        local chosen = exact[math.random(1, #exact)]
        logAlways("Найден сервер (exact " .. maxPlayers .. "): " .. tostring(chosen.id) .. " | " .. chosen.playing .. "/" .. chosen.maxPlayers)
        return chosen.id
    end

    -- 2) если точного нет — ближайший по количеству
    local best, bestDiff = nil, math.huge
    for _, srv in ipairs(list) do
        local diff = math.abs(srv.playing - maxPlayers)
        if diff < bestDiff then
            bestDiff = diff
            best = srv
        end
    end
    if best then
        logAlways("Найден сервер (ближайший " .. maxPlayers .. "): " .. tostring(best.id) .. " | " .. best.playing .. "/" .. best.maxPlayers)
        return best.id
    end
    return nil
end

local function teleportByPlayers(maxPlayers)
    for attempt = 1, 6 do
        local jobId = findServerByPlayers(maxPlayers)
        if not jobId then
            return false
        end

        local options = Instance.new("TeleportOptions")
        options.ServerInstanceId = jobId

        local ok, err = pcall(function()
            TeleportService:TeleportAsync(game.PlaceId, {LP}, options)
        end)

        if ok then
            logAlways("Телепорт на сервер " .. tostring(jobId) .. " (попытка " .. attempt .. ")")
            return true
        end

        logAlways("Ошибка телепорта (попытка " .. attempt .. "): " .. tostring(err))
        task.wait(1)
    end
    return false
end

-- ============================================================
-- МЕНЮ
-- ============================================================
local gui = Instance.new("ScreenGui")
gui.Name = "ExsutClubCleanUI"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.Parent = getGuiParent()

local openBtn = Instance.new("TextButton")
openBtn.Size = UDim2.new(0, 170, 0, 42)
openBtn.Position = UDim2.new(0, 15, 0.5, -21)
openBtn.BackgroundColor3 = Color3.fromRGB(25, 15, 20)
openBtn.BackgroundTransparency = 0.15
openBtn.Text = "ExsutClub | Clean"
openBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
openBtn.Font = Enum.Font.GothamBlack
openBtn.TextSize = 14
openBtn.Visible = true
openBtn.Active = true
openBtn.Parent = gui
Instance.new("UICorner", openBtn).CornerRadius = UDim.new(0, 8)
Instance.new("UIStroke", openBtn).Color = Color3.fromRGB(255, 50, 50)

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

local topBar = Instance.new("Frame")
topBar.Size = UDim2.new(1, 0, 0, 42)
topBar.BackgroundColor3 = Color3.fromRGB(20, 18, 28)
topBar.BackgroundTransparency = 0.35
topBar.ZIndex = 5
topBar.Parent = main
Instance.new("UICorner", topBar).CornerRadius = UDim.new(0, 14)

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, -80, 1, 0)
title.Position = UDim2.new(0, 15, 0, 0)
title.BackgroundTransparency = 1
title.Text = "❄ ExsutClub | Clean"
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
local currentPage = "Farm"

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
    btn:SetAttribute("PageName", pageName)
    Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 8)
    Instance.new("UIPadding", btn).PaddingLeft = UDim.new(0, 10)
    btn.MouseButton1Click:Connect(function()
        currentPage = pageName
        for _, v in ipairs(sidebar:GetChildren()) do
            if v:IsA("TextButton") then
                if v:GetAttribute("PageName") == pageName then
                    v.BackgroundColor3 = Color3.fromRGB(60, 25, 35)
                else
                    v.BackgroundColor3 = Color3.fromRGB(30, 20, 26)
                end
            end
        end
        for pName, pFrame in pairs(pages) do
            pFrame.Visible = (pName == pageName)
        end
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

local pageFarm = createPage("Farm")
local pageLocal = createPage("Local Player")
local pageServers = createPage("Servers")
local pageSettings = createPage("Settings")

createTab("Фарм", "💰", "Farm")
createTab("Локалка", "🏃", "Local Player")
createTab("Сервера", "🌐", "Servers")
createTab("Настройки", "⚙️", "Settings")

-- ============================================================
-- UI ХЕЛПЕРЫ
-- ============================================================
local function createLabel(parent, text)
    local lbl = Instance.new("TextLabel", parent)
    lbl.Size = UDim2.new(1, -10, 0, 26)
    lbl.BackgroundTransparency = 1
    lbl.Text = text
    lbl.TextColor3 = Color3.fromRGB(255, 215, 0)
    lbl.Font = Enum.Font.GothamBold
    lbl.TextSize = 14
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.ZIndex = 7
    return lbl
end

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

local function createSlider(parent, text, min, max, default, callback)
    local frame = Instance.new("Frame", parent)
    frame.Size = UDim2.new(1, -10, 0, 52)
    frame.BackgroundColor3 = Color3.fromRGB(28, 20, 24)
    frame.BackgroundTransparency = 0.25
    frame.ZIndex = 7
    Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 8)

    local lbl = Instance.new("TextLabel", frame)
    lbl.Size = UDim2.new(1, -70, 0, 20)
    lbl.Position = UDim2.new(0, 12, 0, 4)
    lbl.BackgroundTransparency = 1
    lbl.Text = text .. ": " .. default
    lbl.TextColor3 = Color3.fromRGB(230, 230, 230)
    lbl.Font = Enum.Font.Gotham
    lbl.TextSize = 13
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.ZIndex = 8

    local bg = Instance.new("Frame", frame)
    bg.Size = UDim2.new(1, -24, 0, 8)
    bg.Position = UDim2.new(0, 12, 0, 32)
    bg.BackgroundColor3 = Color3.fromRGB(60, 50, 55)
    bg.ZIndex = 8
    Instance.new("UICorner", bg).CornerRadius = UDim.new(1, 0)

    local fill = Instance.new("Frame", bg)
    fill.Size = UDim2.new((default - min) / (max - min), 0, 1, 0)
    fill.BackgroundColor3 = Color3.fromRGB(255, 50, 50)
    fill.ZIndex = 9
    Instance.new("UICorner", fill).CornerRadius = UDim.new(1, 0)

    local knob = Instance.new("TextButton", bg)
    knob.Size = UDim2.new(0, 16, 0, 16)
    knob.Position = UDim2.new((default - min) / (max - min), -8, 0.5, -8)
    knob.BackgroundColor3 = Color3.new(1, 1, 1)
    knob.Text = ""
    knob.ZIndex = 10
    Instance.new("UICorner", knob).CornerRadius = UDim.new(1, 0)

    local dragging = false
    local function updateFromX(x)
        local rel = math.clamp((x - bg.AbsolutePosition.X) / bg.AbsoluteSize.X, 0, 1)
        local val = math.floor(min + (max - min) * rel + 0.5)
        fill.Size = UDim2.new(rel, 0, 1, 0)
        knob.Position = UDim2.new(rel, -8, 0.5, -8)
        lbl.Text = text .. ": " .. val
        callback(val)
    end

    knob.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
        end
    end)
    UIS.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = false
        end
    end)
    UIS.InputChanged:Connect(function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
            updateFromX(input.Position.X)
        end
    end)
    bg.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            updateFromX(input.Position.X)
        end
    end)
end

-- ============================================================
-- ВКЛАДКА FARM
-- ============================================================
createLabel(pageFarm, "— АВТОФАРМ —")
createToggle(pageFarm, "Авто Фарм", State.Farm, function(s) State.Farm = s end)
createSlider(pageFarm, "Скорость полёта", 1, 100, State.Speed, function(v) State.Speed = v end)
createToggle(pageFarm, "Режим: Под картой", State.Mode == "UnderMap", function(s)
    State.Mode = s and "UnderMap" or "Normal"
end)
createToggle(pageFarm, "Анти-Мардер", State.AntiMurderer, function(s) State.AntiMurderer = s end)
createSlider(pageFarm, "Дистанция от Мардера", 10, 100, State.MurdererSafeDist, function(v) State.MurdererSafeDist = v end)
createToggle(pageFarm, "Автосмерть при мешке", State.AutoDeath, function(s) State.AutoDeath = s end)
createSlider(pageFarm, "Лимит монет в мешке", 10, 100, State.AutoDeathLimit, function(v) State.AutoDeathLimit = v end)

-- ============================================================
-- ВКЛАДКА LOCAL PLAYER
-- ============================================================
createToggle(pageLocal, "Fly + Noclip", State.Fly, function(s) State.Fly = s end)
createToggle(pageLocal, "Noclip", State.Noclip, function(s) State.Noclip = s end)

-- ============================================================
-- ВКЛАДКА СЕРВЕРА
-- ============================================================
createLabel(pageServers, "— ПОИСК СЕРВЕРА —")

local function createServerButton(parent, text, maxPlayers)
    local btn = Instance.new("TextButton", parent)
    btn.Size = UDim2.new(1, -10, 0, 36)
    btn.BackgroundColor3 = Color3.fromRGB(40, 28, 35)
    btn.Text = text
    btn.TextColor3 = Color3.fromRGB(255, 255, 255)
    btn.Font = Enum.Font.GothamBold
    btn.TextSize = 13
    btn.ZIndex = 7
    Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 8)
    btn.MouseButton1Click:Connect(function()
        btn.Text = "🔍 Ищем..."
        btn.Active = false
        task.spawn(function()
            local ok = teleportByPlayers(maxPlayers)
            btn.Text = ok and "✅ Телепорт..." or "❌ Не найдено"
            task.wait(3)
            btn.Text = text
            btn.Active = true
        end)
    end)
    return btn
end

createServerButton(pageServers, "🔍 Сервер с 0 игроков", 0)
createServerButton(pageServers, "🔍 Сервер с 1 игроком", 1)
createServerButton(pageServers, "🔍 Сервер с 2 игроками", 2)
createServerButton(pageServers, "🔍 Сервер с 3 игроками", 3)

-- ============================================================
-- ВКЛАДКА НАСТРОЙКИ
-- ============================================================
createToggle(pageSettings, "Анти-АФК", true, function(s) AntiAFKEnabled = s end)
createToggle(pageSettings, "Анти-Флинг", State.AntiFling, function(s) State.AntiFling = s end)

-- ============================================================
-- ЗАПУСК
-- ============================================================
task.spawn(mainLoop)
print("[ExsutClub] Clean v6.2 loaded. Pages: Farm, Local Player, Servers, Settings.")
