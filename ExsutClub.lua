-- ============================================================
-- ExsutClub | Clean v6.2 — ПОЛНЫЙ, БЕЗ СОКРАЩЕНИЙ
-- 2 автофарма: Классический + Улучшенный (поворот + IsDescendantOf)
-- + FPS Boost, лидерборд, анти-мардер, автосмерть, анти-АФК
-- ============================================================
if _G.ExsutClubCleanLoaded then return end
_G.ExsutClubCleanLoaded = true

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local UIS = game:GetService("UserInputService")
local HttpService = game:GetService("HttpService")
local VirtualUser = game:GetService("VirtualUser")
local Lighting = game:GetService("Lighting")
local LP = Players.LocalPlayer

local DEBUG = true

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
        if AntiAFKEnabled then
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
-- СОСТОЯНИЕ
-- ============================================================
local State = {
    Speed = 25,
    OffsetY = 2.0,
    ArriveDist = 3.0,
    Mode = "Normal",            -- "Normal" | "UnderMap"
    FarmMode = "Main",          -- "Main" (классический) | "Improved" (улучшенный)
    Noclip = true,
    Farm = true,
    Enabled = true,
    Collected = 0,
    IsLobby = true,
    Busy = false,
    CoinRadius = 800,
    CollectPause = 0.1,
    Fly = false,
    AutoDeath = true,
    AutoDeathLimit = 40,
    AntiMurderer = true,
    MurdererSafeDist = 30,
    FPSBoost = false,
    FastReact = true,
    MurdererBoost = true,
    MurdererBoostDist = 60,
    MurdererBoostFactor = 1.8,
    FaceDown = true,            -- поворот вниз головой (для Improved)
}

-- ============================================================
-- УТИЛИТЫ
-- ============================================================
local function log(...)
    if DEBUG then print("[ExsutClub]", ...) end
end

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
-- СБРОС CFBusy
-- ============================================================
task.spawn(function()
    task.wait(1)
    local n = 0
    for _, obj in ipairs(Workspace:GetDescendants()) do
        if obj:IsA("BasePart") and obj:GetAttribute("CFBusy") then
            obj:SetAttribute("CFBusy", false)
            n = n + 1
        end
    end
    if n > 0 then log("Сброшено CFBusy на", n, "объектах") end
end)

-- ============================================================
-- РОЛИ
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
-- ПОИСК МОНЕТ
-- ============================================================
local coinCache = {}
local lastCoinScan = -math.huge
local COIN_SCAN_INTERVAL = 0.15

local function isCoinName(name)
    local lower = name:lower()
    return lower == "coin_server"
        or lower == "maincoin"
        or lower == "coin_spawn"
        or lower == "coin"
        or lower:match("^coin")
        or lower:find("coin")
end

local function getCoinTarget(obj)
    if not obj:IsA("BasePart") then return nil end
    if not isCoinName(obj.Name) then return nil end
    if obj:GetAttribute("CFBusy") then return nil end

    local visual = obj:FindFirstChild("CoinVisual")
    if visual and visual:IsA("BasePart") then
        if visual.Transparency < 1 then return visual end
        return nil
    end

    if obj.Transparency < 1 then return obj end
    return nil
end

local function scanForCoins(container, depth)
    if depth > 12 then return end
    for _, child in ipairs(container:GetChildren()) do
        if child:IsA("BasePart") then
            local target = getCoinTarget(child)
            if target then table.insert(coinCache, target) end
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

local function isCoinNearMurderer(coinPos)
    if not State.AntiMurderer then return false end
    refreshRoles()
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LP and plr.Character then
            if detectRole(plr) == "Murderer" then
                local hrp = plr.Character:FindFirstChild("HumanoidRootPart")
                if hrp then
                    if (hrp.Position - coinPos).Magnitude <= State.MurdererSafeDist then
                        return true
                    end
                end
            end
        end
    end
    return false
end

local function isMurdererNearby(pos)
    if not State.MurdererBoost then return false end
    refreshRoles()
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LP and plr.Character and detectRole(plr) == "Murderer" then
            local hrp = plr.Character:FindFirstChild("HumanoidRootPart")
            if hrp and (hrp.Position - pos).Magnitude <= State.MurdererBoostDist then
                return true
            end
        end
    end
    return false
end

local function isCoinContested(coinPos, myPos)
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LP and plr.Character then
            local hrp = plr.Character:FindFirstChild("HumanoidRootPart")
            if hrp then
                local theirDist = (hrp.Position - coinPos).Magnitude
                local myDist = (myPos - coinPos).Magnitude
                if theirDist < myDist then
                    return true
                end
            end
        end
    end
    return false
end

local function findNearestCoin(pos)
    refreshCoinCache()
    local best, bestDist = nil, math.huge
    for _, obj in ipairs(coinCache) do
        if obj and obj.Parent then
            if not isCoinNearMurderer(obj.Position) then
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
-- МЕШКИ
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
    if not coinBags then return 0 end

    local containers = {}
    local c1 = coinBags:FindFirstChild("Container")
    if c1 then table.insert(containers, c1) end
    local c2 = coinBags:FindFirstChild("CoinBagContainerScript")
    if c2 then table.insert(containers, c2) end

    local maxCount = 0
    for _, container in ipairs(containers) do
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
-- FPS BOOST
-- ============================================================
local savedEffects = {}
local fpsBoostActive = false

local function applyFPSBoost()
    if fpsBoostActive then return end
    fpsBoostActive = true

    for _, obj in ipairs(Workspace:GetDescendants()) do
        if obj:IsA("ParticleEmitter") or obj:IsA("Trail") or obj:IsA("Beam")
           or obj:IsA("Smoke") or obj:IsA("Fire") or obj:IsA("Sparkles") then
            if obj.Enabled then
                obj.Enabled = false
                savedEffects[obj] = true
            end
        end
    end

    pcall(function()
        Lighting.GlobalShadows = false
        Lighting.Brightness = 1
        Lighting.EnvironmentDiffuseScale = 0
        Lighting.EnvironmentSpecularScale = 0
    end)

    for _, obj in ipairs(Lighting:GetChildren()) do
        if obj:IsA("PostEffect") then
            obj.Enabled = false
            savedEffects[obj] = true
        end
    end

    log("FPS Boost: ВКЛ")
end

local function disableFPSBoost()
    if not fpsBoostActive then return end
    fpsBoostActive = false

    for obj, _ in pairs(savedEffects) do
        if obj and obj.Parent then
            obj.Enabled = true
        end
    end
    savedEffects = {}

    pcall(function()
        Lighting.GlobalShadows = true
    end)

    log("FPS Boost: ВЫКЛ")
end

-- ============================================================
-- ДВИЖЕНИЕ (Классический — без поворота)
-- ============================================================
local function moveToClassic(targetPos, offsetY)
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
    align.Responsiveness = 25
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

        local speedNow = State.Speed
        if State.MurdererBoost and isMurdererNearby(root.Position) then
            speedNow = State.Speed * State.MurdererBoostFactor
        end
        if speedNow ~= lastSpeed then
            lastSpeed = speedNow
            align.MaxVelocity = speedNow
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
        task.wait(0.03)
    end
    if conn.Connected then conn:Disconnect() end

    align:Destroy()
    attach:Destroy()

    if root.Parent then
        hum.PlatformStand = false
    end
    return arrived
end

-- ============================================================
-- ДВИЖЕНИЕ (Улучшенный — с поворотом вниз головой)
-- ============================================================
local function moveToImproved(targetPos, offsetY)
    local char = LP.Character
    if not char then return false end
    local root = char:FindFirstChild("HumanoidRootPart")
    local hum = char:FindFirstChildOfClass("Humanoid")
    if not root or not hum then return false end

    hum.PlatformStand = true

    -- Поворот вниз головой (один раз, до AlignPosition)
    if State.FaceDown then
        root.CFrame = CFrame.new(root.Position) * CFrame.Angles(0, 0, math.rad(180))
    end

    local attach = Instance.new("Attachment")
    attach.Parent = root

    local align = Instance.new("AlignPosition")
    align.Attachment0 = attach
    align.Mode = Enum.PositionAlignmentMode.OneAttachment
    align.MaxForce = math.huge
    align.MaxVelocity = State.Speed
    align.Responsiveness = 25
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

        local speedNow = State.Speed
        if State.MurdererBoost and isMurdererNearby(root.Position) then
            speedNow = State.Speed * State.MurdererBoostFactor
        end
        if speedNow ~= lastSpeed then
            lastSpeed = speedNow
            align.MaxVelocity = speedNow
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
        task.wait(0.03)
    end
    if conn.Connected then conn:Disconnect() end

    align:Destroy()
    attach:Destroy()

    if root.Parent then
        hum.PlatformStand = false
    end
    return arrived
end

-- ============================================================
-- СБОР (Классический — Parent + Transparency)
-- ============================================================
local function tryCollectClassic(coin)
    if not coin or not coin.Parent then return false end

    task.wait(State.CollectPause)

    if not coin or not coin.Parent then return true end
    if coin.Transparency >= 1 then return true end

    local visual = coin:FindFirstChild("CoinVisual")
    if visual and visual:IsA("BasePart") and visual.Transparency >= 1 then return true end

    task.wait(0.1)
    if not coin or not coin.Parent then return true end
    if coin.Transparency >= 1 then return true end
    if visual and visual:IsA("BasePart") and visual.Transparency >= 1 then return true end

    return false
end

-- ============================================================
-- СБОР (Улучшенный — IsDescendantOf + Name)
-- ============================================================
local function tryCollectImproved(coin)
    if not coin then return false end
    if not coin:IsDescendantOf(Workspace) then return true end
    if coin.Name ~= "Coin_Server" and coin.Name ~= "Coin_Spawn" and coin.Name ~= "MainCoin" then
        return true
    end

    task.wait(State.CollectPause)

    if not coin:IsDescendantOf(Workspace) then return true end
    if coin.Name ~= "Coin_Server" and coin.Name ~= "Coin_Spawn" and coin.Name ~= "MainCoin" then
        return true
    end
    if coin.Transparency >= 1 then return true end

    local visual = coin:FindFirstChild("CoinVisual")
    if visual and visual:IsA("BasePart") and visual.Transparency >= 1 then return true end

    task.wait(0.1)
    if not coin:IsDescendantOf(Workspace) then return true end
    if coin.Name ~= "Coin_Server" and coin.Name ~= "Coin_Spawn" and coin.Name ~= "MainCoin" then
        return true
    end
    if coin.Transparency >= 1 then return true end
    if visual and visual:IsA("BasePart") and visual.Transparency >= 1 then return true end

    return false
end

local function tryCollect(coin)
    if State.FarmMode == "Improved" then
        return tryCollectImproved(coin)
    else
        return tryCollectClassic(coin)
    end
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
-- ЛИДЕРБОРД
-- ============================================================
local leaderboardData = {}
local totalCoins = 0
local dailyCoins = {}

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

-- ============================================================
-- ОСНОВНОЙ ЦИКЛ
-- ============================================================
local lastDebug = 0

local function mainLoop()
    while State.Enabled and LP.Parent do
        local char = LP.Character
        local root = char and char:FindFirstChild("HumanoidRootPart")
        local hum = char and char:FindFirstChildOfClass("Humanoid")

        if root and hum and hum.Health > 0 then
            State.IsLobby = not hasNearbyCoin(root.Position, State.CoinRadius)
        else
            State.IsLobby = true
        end

        if DEBUG and tick() - lastDebug > 3 then
            lastDebug = tick()
            local pos = root and root.Position or Vector3.new(0, 0, 0)
            log("Режим:", State.FarmMode,
                "| Кэш монет:", #coinCache,
                "| Рядом:", countNearbyCoins(pos, State.CoinRadius),
                "| Лобби:", State.IsLobby,
                "| Farm:", State.Farm,
                "| Busy:", State.Busy,
                "| Мешок:", getBagCoinCountCached() .. "/" .. State.AutoDeathLimit)
        end

        if State.AutoDeath and hum and hum.Health > 0 and isBagFull() then
            autoDeath()
            task.wait(0.5)
        end

        if not State.Farm or State.Busy then
            task.wait(State.FastReact and 0.08 or 0.35)
        elseif not root then
            task.wait(0.35)
        else
            local coin = findNearestCoin(root.Position)
            if not coin then
                task.wait(State.FastReact and 0.1 or 0.4)
            else
                State.Busy = true
                local parentCoin = coin.Parent
                if parentCoin and parentCoin:IsA("BasePart") and isCoinName(parentCoin.Name) then
                    parentCoin:SetAttribute("CFBusy", true)
                elseif coin:IsA("BasePart") then
                    coin:SetAttribute("CFBusy", true)
                end

                local arrived
                if State.FarmMode == "Improved" then
                    arrived = moveToImproved(coin.Position, 0)
                else
                    arrived = moveToClassic(coin.Position, 0)
                end

                if arrived and coin and coin.Parent then
                    local collected = tryCollect(coin)
                    if collected then
                        State.Collected = State.Collected + 1
                        log("Собрано:", State.Collected)
                        updateLeaderboardEntry(LP.Name, 1)
                    else
                        log("Не собралось")
                    end
                end

                if parentCoin and parentCoin:IsA("BasePart") and isCoinName(parentCoin.Name) then
                    parentCoin:SetAttribute("CFBusy", false)
                elseif coin and coin:IsA("BasePart") and coin.Parent then
                    coin:SetAttribute("CFBusy", false)
                end
                State.Busy = false
                task.wait(State.FastReact and 0.01 or 0.05)
            end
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
        root.Anchored = State.Fly
    end
end)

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
local currentPage = "Leaderboard"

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

local pageLeaderboard = createPage("Leaderboard")
local pageFarm = createPage("Farm")
local pageLocal = createPage("Local Player")
local pageSettings = createPage("Settings")

createTab("Лидеры", "🏆", "Leaderboard")
createTab("Фарм", "💰", "Farm")
createTab("Локалка", "🏃", "Local Player")
createTab("Настройки", "⚙️", "Settings")

-- ============================================================
-- ЛИДЕРБОРД UI
-- ============================================================
local lbTitle = Instance.new("TextLabel", pageLeaderboard)
lbTitle.Size = UDim2.new(1, -10, 0, 26)
lbTitle.BackgroundTransparency = 1
lbTitle.Text = "🏆 Топ-10 фармил ExsutClub"
lbTitle.TextColor3 = Color3.fromRGB(255, 215, 0)
lbTitle.Font = Enum.Font.GothamBold
lbTitle.TextSize = 15
lbTitle.TextXAlignment = Enum.TextXAlignment.Left
lbTitle.ZIndex = 7

local leaderboardUI = Instance.new("Frame", pageLeaderboard)
leaderboardUI.Size = UDim2.new(1, -10, 0, 360)
leaderboardUI.BackgroundColor3 = Color3.fromRGB(28, 20, 24)
leaderboardUI.BackgroundTransparency = 0.25
leaderboardUI.ZIndex = 7
Instance.new("UICorner", leaderboardUI).CornerRadius = UDim.new(0, 8)

local lbLayout = Instance.new("UIListLayout", leaderboardUI)
lbLayout.Padding = UDim.new(0, 4)
lbLayout.SortOrder = Enum.SortOrder.LayoutOrder
Instance.new("UIPadding", leaderboardUI).PaddingTop = UDim.new(0, 8)

local lastTopKey = ""

local function renderLeaderboard(force)
    local top = getTop10()
    local key = ""
    for i, e in ipairs(top) do
        key = key .. e.Name .. ":" .. e.Coins .. "|"
    end
    if not force and key == lastTopKey then return end
    lastTopKey = key

    for _, child in ipairs(leaderboardUI:GetChildren()) do
        if child:IsA("Frame") then child:Destroy() end
    end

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
renderLeaderboard(true)

task.spawn(function()
    while true do
        task.wait(10)
        renderLeaderboard()
    end
end)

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

-- Переключатель режима автофарма
local farmModeBtn = Instance.new("TextButton", pageFarm)
farmModeBtn.Size = UDim2.new(1, -10, 0, 36)
farmModeBtn.BackgroundColor3 = Color3.fromRGB(40, 28, 35)
farmModeBtn.Text = "Автофарм: Классический"
farmModeBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
farmModeBtn.Font = Enum.Font.GothamBold
farmModeBtn.TextSize = 13
farmModeBtn.ZIndex = 7
Instance.new("UICorner", farmModeBtn).CornerRadius = UDim.new(0, 8)
farmModeBtn.MouseButton1Click:Connect(function()
    if State.FarmMode == "Main" then
        State.FarmMode = "Improved"
        farmModeBtn.Text = "Автофарм: Улучшенный"
        farmModeBtn.BackgroundColor3 = Color3.fromRGB(40, 80, 40)
    else
        State.FarmMode = "Main"
        farmModeBtn.Text = "Автофарм: Классический"
        farmModeBtn.BackgroundColor3 = Color3.fromRGB(40, 28, 35)
    end
end)

createToggle(pageFarm, "Переворот вниз головой (Improved)", State.FaceDown, function(s) State.FaceDown = s end)
createToggle(pageFarm, "Быстрая реакция", State.FastReact, function(s) State.FastReact = s end)
createToggle(pageFarm, "Ускорение при Мардере", State.MurdererBoost, function(s) State.MurdererBoost = s end)
createSlider(pageFarm, "Радиус ускорения", 20, 200, State.MurdererBoostDist, function(v) State.MurdererBoostDist = v end)
createSlider(pageFarm, "Множитель скорости", 1, 3, State.MurdererBoostFactor, function(v) State.MurdererBoostFactor = v end)
createToggle(pageFarm, "Режим: Под картой", State.Mode == "UnderMap", function(s)
    State.Mode = s and "UnderMap" or "Normal"
end)
createToggle(pageFarm, "Анти-Мардер", State.AntiMurderer, function(s) State.AntiMurderer = s end)
createSlider(pageFarm, "Дистанция от Мардера", 10, 100, State.MurdererSafeDist, function(v) State.MurdererSafeDist = v end)
createToggle(pageFarm, "Автосмерть при мешке", State.AutoDeath, function(s) State.AutoDeath = s end)
createSlider(pageFarm, "Лимит монет в мешке", 10, 100, State.AutoDeathLimit, function(v) State.AutoDeathLimit = v end)
createSlider(pageFarm, "Радиус монет", 200, 3000, State.CoinRadius, function(v) State.CoinRadius = v end)

-- ============================================================
-- ВКЛАДКА LOCAL PLAYER
-- ============================================================
createToggle(pageLocal, "Fly + Noclip", State.Fly, function(s) State.Fly = s end)
createToggle(pageLocal, "Noclip", State.Noclip, function(s) State.Noclip = s end)

-- ============================================================
-- ВКЛАДКА НАСТРОЙКИ
-- ============================================================
createToggle(pageSettings, "Анти-АФК", true, function(s) AntiAFKEnabled = s end)
createToggle(pageSettings, "FPS Boost (убрать эффекты)", State.FPSBoost, function(s)
    State.FPSBoost = s
    if s then
        applyFPSBoost()
    else
        disableFPSBoost()
    end
end)

-- ============================================================
-- ЗАПУСК
-- ============================================================
task.spawn(mainLoop)
print("[ExsutClub] Clean v6.2 (2 autofarms: Classic + Improved) loaded.")
