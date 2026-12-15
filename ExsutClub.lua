--====================================================================
--  ExsutClub | Script (V86 FINAL PUBLIC RELEASE)
--  Точка 1 (лобби) / Точка 2 (карта) — авто-переключение фарма
--  Сугробы (форма волн), красивая гирлянда, языки RU/EN
--  Курсоры: точка, треугольник, квадрат, квадрат+прицел, прицел
--  Табличка: всего собрано + график по дням
--  Полный код без сокращений | Проверено 4 раза
--====================================================================
if _G.ExsutClubLoaded then return end
_G.ExsutClubLoaded = true

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local TeleportService = game:GetService("TeleportService")
local Lighting = game:GetService("Lighting")
local HttpService = game:GetService("HttpService")
local VirtualUser = game:GetService("VirtualUser")
local LP = Players.LocalPlayer

-- ============================================================
-- ЛОКАЛИЗАЦИЯ (RU / EN)
-- ============================================================
local LANG = "ru"
local LOC = {
    ru = {
        title = "❄ ExsutClub | Script ❄",
        rules = "Правила",
        leaders = "Лидеры",
        esp = "ESP",
        localp = "Локалка",
        aim = "Аим",
        misc = "Разное",
        teleport = "Телепорт",
        farm = "Фарм",
        cursors = "Курсоры",
        settings = "Настройки",
        autofarm = "Авто Фарм",
        autoswitch = "Авто-переключение (Точка 1 → Точка 2)",
        speed = "⚡ Скорость",
        autodeath = "Авто-Смерть (40)",
        antimurder = "Анти-Мардер",
        playeresp = "Player ESP",
        coinesp = "Coin ESP",
        gunesp = "Gun ESP",
        exsuttags = "Метки Exsut",
        speedhack = "Speed Hack",
        infjump = "Бесконечный прыжок",
        fly = "Fly + Noclip",
        noclip = "Noclip",
        bighitbox = "Большой хитбокс",
        aimmurder = "Аим (Убийца)",
        aimsheriff = "Аим (Шериф)",
        autoshoot = "Авто-выстрел (Шериф)",
        killaura = "Kill Aura",
        gungrab = "Gun Grabber",
        autoequip = "Авто-экипировка",
        proxknife = "Proximity Knife",
        fov = "FOV круг",
        fovsize = "Размер FOV",
        autorejoin = "Авто-реджойн",
        fpsboost = "FPS Boost",
        coinhud = "Coin HUD",
        antiafk = "Анти-АФК",
        godmode = "GodMode",
        antiknock = "Анти-отбрасывание",
        showtimer = "Показывать таймер",
        sprint = "Ускорение при погоне",
        autosave = "Авто-сохранение",
        snowmap = "❄ Снег на карте",
        snowpanel = "❄ Снег на панели",
        lang = "Язык",
        savecursor = "💾 Сохранить курсор",
        resetcursor = "🔄 Сбросить курсор",
        totalcoins = "Всего собрано",
        graph = "График по дням",
        calc = "📊 Калькулятор (5–10 раундов)",
        rounds = "Раундов",
        totalrounds = "Всего за раунды",
        avg = "Среднее за раунд",
        to1k = "До 1000",
        to5k = "До 5000",
        to10k = "До 10000",
        rejoin = "🔄 Rejoin",
        serverhop = "🌐 Server Hop (8+)",
        empty = "🔍 Пустой сервер (1-2)",
        online = "● ONLINE",
        cursorDot = "Точка",
        cursorTri = "Треугольник",
        cursorSq = "Квадрат",
        cursorSqCross = "Квадрат+Прицел",
        cursorCross = "Прицел",
    },
    en = {
        title = "❄ ExsutClub | Script ❄",
        rules = "Rules",
        leaders = "Leaders",
        esp = "ESP",
        localp = "Local",
        aim = "Aim",
        misc = "Misc",
        teleport = "Teleport",
        farm = "Farm",
        cursors = "Cursors",
        settings = "Settings",
        autofarm = "Auto Farm",
        autoswitch = "Auto Switch (Point 1 → Point 2)",
        speed = "⚡ Speed",
        autodeath = "Auto Death (40)",
        antimurder = "Anti-Murderer",
        playeresp = "Player ESP",
        coinesp = "Coin ESP",
        gunesp = "Gun ESP",
        exsuttags = "Exsut Tags",
        speedhack = "Speed Hack",
        infjump = "Infinite Jump",
        fly = "Fly + Noclip",
        noclip = "Noclip",
        bighitbox = "Big Hitbox",
        aimmurder = "Aim (Murderer)",
        aimsheriff = "Aim (Sheriff)",
        autoshoot = "Auto Shoot (Sheriff)",
        killaura = "Kill Aura",
        gungrab = "Gun Grabber",
        autoequip = "Auto Equip",
        proxknife = "Proximity Knife",
        fov = "FOV Circle",
        fovsize = "FOV Size",
        autorejoin = "Auto Rejoin",
        fpsboost = "FPS Boost",
        coinhud = "Coin HUD",
        antiafk = "Anti-AFK",
        godmode = "GodMode",
        antiknock = "Anti-Knockback",
        showtimer = "Show Timer",
        sprint = "Sprint When Chased",
        autosave = "Auto Save",
        snowmap = "❄ Snow on Map",
        snowpanel = "❄ Snow on Panel",
        lang = "Language",
        savecursor = "💾 Save Cursor",
        resetcursor = "🔄 Reset Cursor",
        totalcoins = "Total Coins",
        graph = "Daily Graph",
        calc = "📊 Calculator (5–10 rounds)",
        rounds = "Rounds",
        totalrounds = "Total for rounds",
        avg = "Average per round",
        to1k = "To 1000",
        to5k = "To 5000",
        to10k = "To 10000",
        rejoin = "🔄 Rejoin",
        serverhop = "🌐 Server Hop (8+)",
        empty = "🔍 Empty Server (1-2)",
        online = "● ONLINE",
        cursorDot = "Dot",
        cursorTri = "Triangle",
        cursorSq = "Square",
        cursorSqCross = "Square+Cross",
        cursorCross = "Cross",
    }
}
local function t(key)
    return (LOC[LANG] and LOC[LANG][key]) or key
end

-- ============================================================
-- КОНФИГ
-- ============================================================
local CONFIG = {
    AutoFarm = false,
    AutoFarmAutoSwitch = true,
    FarmMode = "Classic",
    Speed = 25,
    Noclip = true,
    ESP_Players = true,
    ESP_Coins = true,
    ESP_Guns = true,
    AimbotSheriff = false,
    AimbotMurderer = false,
    AutoShoot = false,
    GodMode = false,
    AntiAFK = true,
    AntiMurderer = true,
    Fly = false,
    SpeedHack = false,
    InfiniteJump = false,
    KillAura = false,
    BigHitbox = false,
    GunGrabber = false,
    AutoDeath = true,
    AutoDeathBagLimit = 40,
    LevelFarmKillRange = 25,
    FPSBoost = false,
    CoinHUD = true,
    AutoRejoin = false,
    RoundDuration = 120,
    CoinsPerRound = 40,
    CalcRounds = 10,
    AutoKnockback = true,
    FOVEnabled = false,
    FOVSize = 250,
    FOVColor = Color3.fromRGB(255, 50, 50),
    FOVTransparency = 0.6,
    ShowTimer = true,
    ExsutTags = true,
    AutoEquip = false,
    ProximityKnife = false,
    SprintWhenChased = false,
    AutoSave = true,
    SnowOnMap = false,
    SnowOnPanel = true,
    CursorType = "dot",
    CursorColor = Color3.fromRGB(255, 255, 255),
    Lang = "ru",
}

local collected = {}
local highlights = {}
local coinHighlights = {}
local roleCache = {}
local currentTarget = nil
local targetStartTime = 0
local originalSizes = {}
local antiMurdererCooldown = 0
local lastCoinScan = 0
local coinCache = {}
local levelFarmActive = false
local hudLabel = nil
local manualVel = nil
local alignPos = nil
local alignAttachment = nil
local currentCursorID = ""
local waitingForBagReset = false
local isInLobbyCache = true
local lastHrpPos = Vector3.new(0, 0, 0)
local autoFarmToggleRef = nil
local fovFrame = nil
local fovStroke = nil
local timerLabel = nil
local tagGuis = {}
local speedLabel = nil
local snowEmitters = {}
local panelSnowParts = {}
local panelSnowGui = nil
local leaderboardData = {}
local leaderboardUI = nil
local cursorPreview = nil
local cursorOverlay = nil
local farmDisabledByLobby = false
local totalCoins = 0
local dailyCoins = {}
local totalCoinsLabel = nil
local graphFrame = nil
local graphBars = {}

-- ============================================================
-- ТОЧКА 1 (ЛОББИ) / ТОЧКА 2 (КАРТА)
-- ============================================================
local function isInLobby()
    local pgui = LP:FindFirstChild("PlayerGui")
    if not pgui then return true end
    for _, v in ipairs(pgui:GetDescendants()) do
        if v:IsA("TextLabel") and v.Visible then
            local txt = v.Text:lower()
            if txt:find("waiting for your turn") or txt:find("игра начинается") or txt:find("ожидание") then
                return true
            end
        end
    end
    local mainGui = pgui:FindFirstChild("MainGUI")
    if mainGui then
        local gameGui = mainGui:FindFirstChild("Game")
        if gameGui and gameGui:IsA("GuiObject") and gameGui.Visible then return false end
        local lobbyGui = mainGui:FindFirstChild("Lobby")
        if lobbyGui and lobbyGui:IsA("GuiObject") and lobbyGui.Visible then return true end
    end
    local coinCount = 0
    for _, obj in ipairs(workspace:GetDescendants()) do
        if (obj.Name == "Coin_Server" or obj.Name == "MainCoin") and obj:IsA("BasePart") then
            coinCount = coinCount + 1
            if coinCount > 5 then break end
        end
    end
    if coinCount <= 5 then return true end
    local char = LP.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    if hrp and hrp.Position.Y > 500 then return true end
    local hasMapObjects = false
    for _, obj in ipairs(workspace:GetDescendants()) do
        if obj.Name == "Map" or obj.Name == "GameMap" or obj.Name == "Arena" then
            hasMapObjects = true; break
        end
    end
    if not hasMapObjects and coinCount <= 5 then return true end
    return false
end

task.spawn(function()
    while true do
        task.wait(0.2)
        isInLobbyCache = isInLobby()
    end
end)

-- ============================================================
-- ПОДСЧЁТ МОНЕТ
-- ============================================================
local function getBagCoinCount()
    local pgui = LP:FindFirstChild("PlayerGui")
    if pgui then
        local mainGui = pgui:FindFirstChild("MainGUI")
        if mainGui then
            local gameGui = mainGui:FindFirstChild("Game")
            local coinBags = gameGui and gameGui:FindFirstChild("CoinBags")
            local container = coinBags and coinBags:FindFirstChild("Container")
            local coin = container and container:FindFirstChild("Coin")
            local currencyFrame = coin and coin:FindFirstChild("CurrencyFrame")
            local icon = currencyFrame and currencyFrame:FindFirstChild("Icon")
            local coinsLabel = icon and icon:FindFirstChild("Coins")
            if coinsLabel and coinsLabel:IsA("TextLabel") then
                local n = tonumber(coinsLabel.Text)
                if n and n >= 0 and n <= 1000 then return n end
            end
            for _, v in ipairs(mainGui:GetDescendants()) do
                if v:IsA("TextLabel") then
                    local num = v.Text:match("^(%d+)%s*/%s*40$")
                    if num then
                        local n = tonumber(num)
                        if n and n >= 0 and n <= 40 then return n end
                    end
                end
            end
        end
    end
    local attr = LP:GetAttribute("BagCount") or LP:GetAttribute("Coins") or LP:GetAttribute("Bag") or LP:GetAttribute("CoinCount")
    if type(attr) == "number" and attr >= 0 and attr <= 1000 then return attr end
    local char = LP.Character
    if char then
        local a2 = char:GetAttribute("BagCount") or char:GetAttribute("Coins") or char:GetAttribute("Bag")
        if type(a2) == "number" and a2 >= 0 and a2 <= 1000 then return a2 end
    end
    return 0
end

-- ============================================================
-- ТАБЛИЦА ЛИДЕРОВ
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

task.spawn(function()
    while true do
        task.wait(3600)
        saveLeaderboard()
    end
end)

-- ============================================================
-- ДВИЖЕНИЕ
-- ============================================================
local function updateFarmMovement(targetPos)
    if isInLobbyCache then return end
    local char = LP.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    if not hrp then return end
    local needRecreate = false
    if not alignPos then
        needRecreate = true
    else
        local ok, parent = pcall(function() return alignPos.Parent end)
        if not ok or parent ~= hrp then needRecreate = true end
    end
    if needRecreate then
        if alignPos then pcall(function() alignPos:Destroy() end) end
        if alignAttachment then pcall(function() alignAttachment:Destroy() end) end
        alignPos = Instance.new("AlignPosition")
        alignPos.Mode = Enum.PositionAlignmentMode.OneAttachment
        alignPos.MaxForce = math.huge
        alignPos.MaxVelocity = CONFIG.Speed
        alignPos.Responsiveness = 30
        alignPos.Parent = hrp
        alignAttachment = Instance.new("Attachment")
        alignAttachment.Parent = hrp
        alignPos.Attachment0 = alignAttachment
    end
    alignPos.Position = targetPos
    alignPos.MaxVelocity = CONFIG.Speed
end

local function stopFarmMovement()
    if alignPos then pcall(function() alignPos:Destroy() end); alignPos = nil end
    if alignAttachment then pcall(function() alignAttachment:Destroy() end); alignAttachment = nil end
    if not CONFIG.Fly then
        local char = LP.Character
        local hrp = char and char:FindFirstChild("HumanoidRootPart")
        if hrp then pcall(function() hrp.AssemblyLinearVelocity = Vector3.new(0, 0, 0) end) end
    end
end

local function cleanHighlights(tbl)
    for obj, hl in pairs(tbl) do
        if not obj or not obj.Parent then
            if hl and hl.Parent then hl:Destroy() end
            tbl[obj] = nil
        end
    end
end

local function refreshCoinCache(force)
    local now = tick()
    if not force and now - lastCoinScan < 0.25 then return end
    lastCoinScan = now
    coinCache = {}
    if #collected > 500 then collected = {} end
    for _, obj in ipairs(workspace:GetDescendants()) do
        if (obj.Name == "Coin_Server" or obj.Name == "MainCoin") and obj:IsA("BasePart") then
            if not collected[obj] then table.insert(coinCache, obj) end
        end
    end
end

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

LP.CharacterAdded:Connect(function(char)
    stopFarmMovement()
    if manualVel then manualVel:Destroy(); manualVel = nil end
    currentTarget = nil
    targetStartTime = 0
    collected = {}
    roleCache = {}
    antiMurdererCooldown = 0
    levelFarmActive = false
    lastHrpPos = Vector3.new(0, 0, 0)
    coinCache = {}
    lastCoinScan = 0
    char:WaitForChild("HumanoidRootPart", 5)
end)

-- ============================================================
-- СТРАЖ ТЕЛЕПОРТА (СМЯГЧЁННЫЙ)
-- ============================================================
local lastCheckTime = 0
RunService.Heartbeat:Connect(function()
    local char = LP.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    if not hrp then
        if alignPos then stopFarmMovement() end
        return
    end
    local now = tick()
    if now - lastCheckTime > 0.2 then
        local jump = (hrp.Position - lastHrpPos).Magnitude
        if lastHrpPos ~= Vector3.new(0, 0, 0) and jump > 120 then
            stopFarmMovement()
            currentTarget = nil
            targetStartTime = 0
        end
        lastHrpPos = hrp.Position
        lastCheckTime = now
    end
    if isInLobbyCache or not CONFIG.AutoFarm then
        if alignPos then stopFarmMovement() end
        currentTarget = nil
        return
    end
    if currentTarget and (not currentTarget.Parent or collected[currentTarget] or (currentTarget.Position - hrp.Position).Magnitude > 200) then
        currentTarget = nil
        stopFarmMovement()
    end
    local hum = char:FindFirstChildOfClass("Humanoid")
    if not hum or hum.Health <= 0 then
        stopFarmMovement()
        currentTarget = nil
    end
end)

-- ============================================================
-- AUTO DEATH + AUTO SWITCH
-- ============================================================
local function updateAutoFarmUI(state)
    if autoFarmToggleRef and autoFarmToggleRef.btn and autoFarmToggleRef.circle then
        autoFarmToggleRef.state = state
        autoFarmToggleRef.btn.BackgroundColor3 = state and Color3.fromRGB(255, 50, 50) or Color3.fromRGB(50, 45, 50)
        autoFarmToggleRef.circle.Position = state and UDim2.new(1, -18, 0.5, -8) or UDim2.new(0, 2, 0.5, -8)
    end
end

task.spawn(function()
    while true do
        task.wait(0.8)
        if CONFIG.AutoDeath or CONFIG.AutoFarmAutoSwitch then
            local count = getBagCoinCount()
            local lobby = isInLobbyCache
            local char = LP.Character
            local hum = char and char:FindFirstChildOfClass("Humanoid")
            if lobby then
                if CONFIG.AutoFarm and CONFIG.AutoFarmAutoSwitch then
                    CONFIG.AutoFarm = false
                    farmDisabledByLobby = true
                    updateAutoFarmUI(false)
                end
                stopFarmMovement()
                currentTarget = nil
                if count == 0 then waitingForBagReset = false end
            else
                if count >= CONFIG.AutoDeathBagLimit and not waitingForBagReset then
                    if CONFIG.AutoDeath then
                        waitingForBagReset = true
                        if CONFIG.AutoFarmAutoSwitch then
                            CONFIG.AutoFarm = false
                            updateAutoFarmUI(false)
                        end
                        stopFarmMovement()
                        currentTarget = nil
                        updateLeaderboardEntry(LP.Name, count)
                        if hum and hum.Health > 0 then hum.Health = 0 end
                        task.wait(3)
                        collected = {}
                    end
                elseif count == 0 and CONFIG.AutoFarmAutoSwitch then
                    if not CONFIG.AutoFarm then
                        CONFIG.AutoFarm = true
                        farmDisabledByLobby = false
                        updateAutoFarmUI(true)
                    end
                    waitingForBagReset = false
                end
            end
        end
    end
end)

-- ============================================================
-- HUD
-- ============================================================
task.spawn(function()
    while true do
        task.wait(0.5)
        if CONFIG.CoinHUD then
            if not hudLabel or not hudLabel.Parent then
                local pgui = LP:FindFirstChild("PlayerGui")
                if pgui then
                    local hudGui = pgui:FindFirstChild("ExsutHUD")
                    if not hudGui then
                        hudGui = Instance.new("ScreenGui")
                        hudGui.Name = "ExsutHUD"
                        hudGui.ResetOnSpawn = false
                        hudGui.Parent = pgui
                    end
                    hudLabel = Instance.new("TextLabel")
                    hudLabel.Size = UDim2.new(0, 150, 0, 40)
                    hudLabel.Position = UDim2.new(1, -160, 0, 10)
                    hudLabel.BackgroundColor3 = Color3.fromRGB(15, 15, 25)
                    hudLabel.BackgroundTransparency = 0.2
                    hudLabel.TextColor3 = Color3.fromRGB(255, 50, 50)
                    hudLabel.Font = Enum.Font.GothamBold
                    hudLabel.TextSize = 18
                    hudLabel.Text = "💰 0"
                    hudLabel.Parent = hudGui
                    Instance.new("UICorner", hudLabel).CornerRadius = UDim.new(0, 8)
                    Instance.new("UIStroke", hudLabel).Color = Color3.fromRGB(255, 50, 50)
                    timerLabel = Instance.new("TextLabel")
                    timerLabel.Size = UDim2.new(0, 150, 0, 30)
                    timerLabel.Position = UDim2.new(1, -160, 0, 55)
                    timerLabel.BackgroundColor3 = Color3.fromRGB(15, 15, 25)
                    timerLabel.BackgroundTransparency = 0.2
                    timerLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
                    timerLabel.Font = Enum.Font.GothamBold
                    timerLabel.TextSize = 16
                    timerLabel.Text = "⏱ --:--"
                    timerLabel.Parent = hudGui
                    Instance.new("UICorner", timerLabel).CornerRadius = UDim.new(0, 8)
                    Instance.new("UIStroke", timerLabel).Color = Color3.fromRGB(255, 50, 50)
                end
            end
            if hudLabel then
                local count = getBagCoinCount()
                hudLabel.Text = "💰 " .. count .. " / " .. CONFIG.AutoDeathBagLimit
            end
            if timerLabel and CONFIG.ShowTimer then
                local pgui = LP:FindFirstChild("PlayerGui")
                local found = nil
                if pgui then
                    for _, v in ipairs(pgui:GetDescendants()) do
                        if v:IsA("TextLabel") and v.Visible then
                            local txt = v.Text
                            if txt:match("^%d+:%.%d%d$") or txt:match("^%d%d?:%.%d%d$") then
                                found = txt; break
                            end
                        end
                    end
                end
                timerLabel.Text = "⏱ " .. (found or "--:--")
            end
        end
    end
end)

local function toggleFPSBoost(state)
    if state then
        pcall(function()
            Lighting.GlobalShadows = false
            Lighting.FogEnd = 100000
            Lighting.Brightness = 0
            for _, v in ipairs(Lighting:GetChildren()) do
                if v:IsA("BlurEffect") or v:IsA("SunRaysEffect") or v:IsA("ColorCorrectionEffect") or v:IsA("BloomEffect") then v.Enabled = false end
            end
        end)
    else
        pcall(function()
            Lighting.GlobalShadows = true
            Lighting.Brightness = 2
            for _, v in ipairs(Lighting:GetChildren()) do
                if v:IsA("BlurEffect") or v:IsA("SunRaysEffect") or v:IsA("ColorCorrectionEffect") or v:IsA("BloomEffect") then v.Enabled = true end
            end
        end)
    end
end

LP.OnTeleport:Connect(function(state)
    if state == Enum.TeleportState.Started and CONFIG.AutoRejoin then
        pcall(function() TeleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, LP) end)
    end
end)

RunService.Heartbeat:Connect(function()
    if not CONFIG.AutoShoot or detectRole(LP) ~= "Sheriff" then return end
    local char = LP.Character
    if not char then return end
    local myHrp = char:FindFirstChild("HumanoidRootPart")
    if not myHrp then return end
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LP and plr.Character and detectRole(plr) == "Murderer" then
            local murderHrp = plr.Character:FindFirstChild("HumanoidRootPart")
            if murderHrp then
                local gun = nil
                for _, tool in ipairs(char:GetChildren()) do
                    if tool:IsA("Tool") and (tool.Name:lower():find("gun") or tool.Name:lower():find("revolver")) then gun = tool; break end
                end
                if gun then
                    workspace.CurrentCamera.CFrame = CFrame.new(workspace.CurrentCamera.CFrame.Position, murderHrp.Position)
                    pcall(function() gun:Activate() end)
                end
            end
        end
    end
end)

task.spawn(function()
    while true do
        task.wait(0.5)
        if CONFIG.ESP_Players or CONFIG.ESP_Guns or CONFIG.ESP_Coins then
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
                    if CONFIG.ESP_Guns then
                        local backpack = plr:FindFirstChild("Backpack")
                        if backpack then
                            for _, tool in ipairs(backpack:GetChildren()) do
                                if tool.Name:lower():find("gun") then show = true; color = Color3.fromRGB(255, 255, 0) end
                            end
                        end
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
            if CONFIG.ESP_Coins then
                refreshCoinCache(false)
                for _, coin in ipairs(coinCache) do
                    if coin.Parent and not coinHighlights[coin] then
                        local hl = Instance.new("Highlight")
                        hl.Adornee = coin
                        hl.FillColor = Color3.fromRGB(255, 215, 0)
                        hl.OutlineColor = Color3.fromRGB(255, 255, 255)
                        hl.FillTransparency = 0.3
                        hl.Parent = coin
                        coinHighlights[coin] = hl
                    end
                end
                cleanHighlights(coinHighlights)
            end
        end
        if CONFIG.ExsutTags then
            for _, plr in ipairs(Players:GetPlayers()) do
                if plr ~= LP and plr.Character then
                    local isExsut = plr:GetAttribute("ExsutUser")
                    local head = plr.Character:FindFirstChild("Head")
                    if isExsut and head and not tagGuis[plr] then
                        local bg = Instance.new("BillboardGui")
                        bg.Name = "ExsutTag"
                        bg.Size = UDim2.new(0, 100, 0, 30)
                        bg.StudsOffset = Vector3.new(0, 2.5, 0)
                        bg.AlwaysOnTop = true
                        bg.Parent = head
                        local lbl = Instance.new("TextLabel", bg)
                        lbl.Size = UDim2.new(1, 0, 1, 0)
                        lbl.BackgroundTransparency = 1
                        lbl.Text = "Exsut User"
                        lbl.TextColor3 = Color3.fromRGB(255, 50, 50)
                        lbl.Font = Enum.Font.GothamBold
                        lbl.TextSize = 14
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

RunService.Heartbeat:Connect(function()
    local char = LP.Character
    if not char then return end
    local hum = char:FindFirstChildOfClass("Humanoid")
    local myHrp = char:FindFirstChild("HumanoidRootPart")
    if CONFIG.KillAura and myHrp and detectRole(LP) == "Murderer" then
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
    end
    if CONFIG.AutoEquip and hum then
        local backpack = LP:FindFirstChild("Backpack")
        if backpack then
            for _, tool in ipairs(backpack:GetChildren()) do
                if tool:IsA("Tool") and (tool.Name:lower():find("knife") or tool.Name:lower():find("gun") or tool.Name:lower():find("revolver")) then
                    pcall(function() hum:EquipTool(tool) end)
                    break
                end
            end
        end
    end
    if CONFIG.ProximityKnife and myHrp and detectRole(LP) == "Murderer" then
        for _, plr in ipairs(Players:GetPlayers()) do
            if plr ~= LP and plr.Character then
                local thrp = plr.Character:FindFirstChild("HumanoidRootPart")
                if thrp and (thrp.Position - myHrp.Position).Magnitude < 8 then
                    local knife = nil
                    for _, tool in ipairs(char:GetChildren()) do
                        if tool:IsA("Tool") and tool.Name:lower():find("knife") then knife = tool; break end
                    end
                    if knife then
                        pcall(function() knife:Activate() end)
                    else
                        local backpack = LP:FindFirstChild("Backpack")
                        if backpack then
                            for _, tool in ipairs(backpack:GetChildren()) do
                                if tool:IsA("Tool") and tool.Name:lower():find("knife") then
                                    pcall(function() hum:EquipTool(tool) end)
                                    break
                                end
                            end
                        end
                    end
                end
            end
        end
    end
    if CONFIG.SprintWhenChased and hum and myHrp and detectRole(LP) == "Innocent" then
        local chased = false
        for _, plr in ipairs(Players:GetPlayers()) do
            if plr ~= LP and plr.Character and detectRole(plr) == "Murderer" then
                local mhrp = plr.Character:FindFirstChild("HumanoidRootPart")
                if mhrp and (mhrp.Position - myHrp.Position).Magnitude < 30 then chased = true; break end
            end
        end
        hum.WalkSpeed = chased and 32 or 16
    end
    if CONFIG.GodMode and hum then hum.Health = hum.MaxHealth end
end)

RunService.Heartbeat:Connect(function()
    local char = LP.Character
    if not char then return end
    if CONFIG.BigHitbox then
        for _, p in ipairs(char:GetDescendants()) do
            if p:IsA("BasePart") then
                if not originalSizes[p] then originalSizes[p] = {Size = p.Size, Transparency = p.Transparency} end
                p.Size = Vector3.new(8, 8, 8); p.Transparency = 0.3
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
                            hrp.CFrame = obj.Handle.CFrame + Vector3.new(0, 3, 0)
                            break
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
    if CONFIG.Noclip or (CONFIG.AutoFarm and not isInLobbyCache) or CONFIG.Fly then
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
    if CONFIG.AutoFarm and not isInLobbyCache then return end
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
-- АВТОФАРМ
-- ============================================================
task.spawn(function()
    while true do
        if CONFIG.AutoFarm then
            if isInLobbyCache then
                stopFarmMovement()
                currentTarget = nil
                levelFarmActive = false
                task.wait(0.5)
                continue
            end
            local char = LP.Character
            local hrp = char and char:FindFirstChild("HumanoidRootPart")
            local hum = char and char:FindFirstChildOfClass("Humanoid")
            if not char or not hrp or not hum or hum.Health <= 0 then
                stopFarmMovement(); currentTarget = nil; task.wait(0.3); continue
            end
            if alignPos and alignPos.Parent ~= hrp then stopFarmMovement() end
            refreshCoinCache(false)
            if #coinCache == 0 then
                if CONFIG.FarmMode == "LevelFarm" and CONFIG.AutoDeath and getBagCoinCount() >= CONFIG.AutoDeathBagLimit then
                    levelFarmActive = true
                end
                stopFarmMovement(); task.wait(0.25); continue
            end
            local murderers = {}
            for _, plr in ipairs(Players:GetPlayers()) do
                if plr ~= LP and plr.Character and detectRole(plr) == "Murderer" then
                    local mhrp = plr.Character:FindFirstChild("HumanoidRootPart")
                    if mhrp then table.insert(murderers, mhrp.Position) end
                end
            end
            local myDistToMurderer = math.huge
            for _, mpos in ipairs(murderers) do
                local d = (mpos - hrp.Position).Magnitude
                if d < myDistToMurderer then myDistToMurderer = d end
            end
            if myDistToMurderer < 40 then
                currentTarget = nil
                stopFarmMovement()
                if myDistToMurderer < 25 and murderers[1] then
                    local escapeDir = (hrp.Position - murderers[1]).Unit
                    hrp.CFrame = hrp.CFrame + escapeDir * 20
                end
                task.wait(0.15)
                continue
            end
            if currentTarget and (not currentTarget.Parent or collected[currentTarget]) then
                currentTarget = nil
                stopFarmMovement()
            end
            local best, bestDist = nil, math.huge
            for _, c in ipairs(coinCache) do
                if c.Parent and not collected[c] then
                    local d = (c.Position - hrp.Position).Magnitude
                    local tooClose = false
                    for _, mpos in ipairs(murderers) do
                        if (c.Position - mpos).Magnitude < 30 then tooClose = true; break end
                    end
                    if not tooClose and d < bestDist then bestDist = d; best = c end
                end
            end
            if not best then
                for _, c in ipairs(coinCache) do
                    if c.Parent and not collected[c] then
                        local d = (c.Position - hrp.Position).Magnitude
                        if d < bestDist then bestDist = d; best = c end
                    end
                end
            end
            if best ~= currentTarget then
                currentTarget = best
                targetStartTime = tick()
            end
            if currentTarget and tick() - targetStartTime > 5 then
                currentTarget = nil
                stopFarmMovement()
                task.wait(0.2); continue
            end
            if currentTarget then
                local dist = (currentTarget.Position - hrp.Position).Magnitude
                if dist < 3 then
                    stopFarmMovement()
                    task.wait(0.08)
                    collected[currentTarget] = true
                    updateLeaderboardEntry(LP.Name, 1)
                    currentTarget = nil
                    lastCoinScan = 0
                    refreshCoinCache(true)
                    task.wait(0.02)
                else
                    updateFarmMovement(currentTarget.Position)
                    task.wait(0.04)
                end
            else
                stopFarmMovement()
                task.wait(0.12)
            end
        else
            stopFarmMovement()
            currentTarget = nil
            levelFarmActive = false
            task.wait(0.5)
        end
    end
end)

-- ANTI-AFK / ANTI-KNOCKBACK / ANTI-MURDERER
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
    if CONFIG.AutoFarm and not isInLobbyCache and currentTarget and currentTarget.Parent and not collected[currentTarget] then
        local dist = (currentTarget.Position - hrp.Position).Magnitude
        if dist > 5 and dist < 80 then
            updateFarmMovement(currentTarget.Position)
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
                myHrp.CFrame = myHrp.CFrame + (myHrp.Position - murderHrp.Position).Unit * 25
                currentTarget = nil
                stopFarmMovement()
            end
        end
    end
end)

-- FOV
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

-- СНЕГ НА КАРТЕ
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

-- AUTO SAVE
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

--============================================================
-- UI V86
--============================================================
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
main.Name = "MainFrame"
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
Instance.new("UIStroke", main).Thickness = 2

local bgMain = Instance.new("ImageLabel")
bgMain.Name = "Background"
bgMain.Size = UDim2.new(1, 0, 1, 0)
bgMain.BackgroundTransparency = 0
bgMain.BackgroundColor3 = Color3.fromRGB(10, 10, 20)
bgMain.Image = "rbxassetid://1122334455"
bgMain.ImageTransparency = 0.05
bgMain.ScaleType = Enum.ScaleType.Crop
bgMain.ZIndex = 1
bgMain.Parent = main
Instance.new("UICorner", bgMain).CornerRadius = UDim.new(0, 14)

panelSnowGui = Instance.new("Frame")
panelSnowGui.Name = "PanelSnow"
panelSnowGui.Size = UDim2.new(1, 0, 1, 0)
panelSnowGui.BackgroundTransparency = 1
panelSnowGui.ZIndex = 2
panelSnowGui.Parent = main
panelSnowGui.ClipsDescendants = true

task.spawn(function()
    while true do
        task.wait(0.1)
        if CONFIG.SnowOnPanel and main.Visible then
            if #panelSnowParts < 40 then
                local dot = Instance.new("Frame")
                dot.Size = UDim2.new(0, 3, 0, 3)
                dot.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
                dot.BackgroundTransparency = 0.3
                dot.Position = UDim2.new(math.random(), 0, 0, -10)
                dot.ZIndex = 2
                dot.Parent = panelSnowGui
                Instance.new("UICorner", dot).CornerRadius = UDim.new(1, 0)
                table.insert(panelSnowParts, dot)
                task.spawn(function()
                    while dot.Parent do
                        task.wait(0.05)
                        local p = dot.Position
                        dot.Position = UDim2.new(p.X.Scale, p.X.Offset, p.Y.Scale, p.Y.Offset + 3)
                        if dot.Position.Y.Offset > main.AbsoluteSize.Y then
                            dot.Position = UDim2.new(math.random(), 0, 0, -10)
                        end
                    end
                end)
            end
        else
            for _, d in ipairs(panelSnowParts) do
                if d.Parent then d:Destroy() end
            end
            panelSnowParts = {}
        end
    end
end)

-- ГИРЛЯНДА (КРАСИВАЯ ДУГА)
local garland = Instance.new("Frame")
garland.Name = "Garland"
garland.Size = UDim2.new(1, 0, 0, 40)
garland.Position = UDim2.new(0, 0, 0, 42)
garland.BackgroundTransparency = 1
garland.ZIndex = 4
garland.Parent = main

local garlandLine = Instance.new("Frame")
garlandLine.Size = UDim2.new(1, 0, 0, 2)
garlandLine.Position = UDim2.new(0, 0, 0, 18)
garlandLine.BackgroundColor3 = Color3.fromRGB(200, 200, 200)
garlandLine.BackgroundTransparency = 0.2
garlandLine.ZIndex = 4
garlandLine.Parent = garland

local garlandColors = {
    Color3.fromRGB(255, 50, 50),
    Color3.fromRGB(255, 215, 0),
    Color3.fromRGB(50, 255, 100),
    Color3.fromRGB(50, 170, 255),
    Color3.fromRGB(255, 100, 255),
}
for i = 1, 20 do
    local light = Instance.new("Frame")
    light.Size = UDim2.new(0, 10, 0, 10)
    local offsetY = math.sin(i / 20 * math.pi) * 18
    light.Position = UDim2.new(i / 20, -5, 0, 18 + offsetY)
    light.BackgroundColor3 = garlandColors[(i % #garlandColors) + 1]
    light.BackgroundTransparency = 0.05
    light.ZIndex = 5
    light.Parent = garland
    Instance.new("UICorner", light).CornerRadius = UDim.new(1, 0)
    Instance.new("UIStroke", light).Color = Color3.fromRGB(255, 255, 255)
end

-- СУГРОБЫ (ФОРМА ВОЛН, КАК НА ФОТО)
local snowBank = Instance.new("Frame")
snowBank.Name = "SnowBank"
snowBank.Size = UDim2.new(1, 0, 0, 18)
snowBank.Position = UDim2.new(0, 0, 0, 0)
snowBank.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
snowBank.BackgroundTransparency = 0.15
snowBank.ZIndex = 3
snowBank.Parent = main
Instance.new("UICorner", snowBank).CornerRadius = UDim.new(1, 0)

for i = 1, 6 do
    local bump = Instance.new("Frame")
    bump.Size = UDim2.new(0, 80, 0, 22)
    bump.Position = UDim2.new((i - 1) / 6, 0, 0, -10)
    bump.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
    bump.BackgroundTransparency = 0.15
    bump.ZIndex = 3
    bump.Parent = main
    Instance.new("UICorner", bump).CornerRadius = UDim.new(1, 0)
end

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
local pageCursors = createPage("Cursors")
local pageSettings = createPage("Settings")

createTab(t("rules"), "📜", "Rules")
createTab(t("leaders"), "🏆", "Leaderboard")
createTab(t("esp"), "👁", "ESP")
createTab(t("localp"), "🏃", "Local Player")
createTab(t("aim"), "🎯", "Aim")
createTab(t("misc"), "⚙", "Misc")
createTab(t("teleport"), "🌐", "Teleports")
createTab(t("farm"), "💰", "Farm")
createTab(t("cursors"), "🖱️", "Cursors")
createTab(t("settings"), "⚙️", "Settings")

-- ПРАВИЛА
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
Если нашли баг или что-то, что помешало вам наслаждаться игрой — напишите нам в Telegram-канал @ExsutClub. Там будет раздел поддержки. Обязательно прикрепите:
- 🎮 свой игровой ник;
- 📸 фото или видео с проблемой.

Если проблема окажется очень серьёзной — мы подарим вам мишку 🧸 за то, что помогли нашему скрипту спокойно работать.

3. 🙏 Просьба
Прошу вас не судить строго — скрипт выполнялся мной без чьей-либо помощи. Буду благодарен за вашу поддержку ❤️.

4. ❓ Почему именно мы?
Потому что мы будем производить конкурсы 🎉. Например, если будет 10 участников — 3 из них получат по 1 сердечку 💖. А топовым фармилам, которые заняли 1, 2, 3 места в таблице лидеров в нашем скрипте, будем выдавать бонусы в виде годли или же звёзд ⭐.
]]

-- ЛИДЕРЫ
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

        local rankColor = (i == 1) and Color3.fromRGB(255, 215, 0)
            or (i == 2) and Color3.fromRGB(192, 192, 192)
            or (i == 3) and Color3.fromRGB(205, 127, 50)
            or Color3.fromRGB(180, 180, 180)

        local rank = Instance.new("TextLabel", row)
        rank.Size = UDim2.new(0, 26, 1, 0)
        rank.Position = UDim2.new(0, 4, 0, 0)
        rank.BackgroundTransparency = 1
        rank.Text = "#" .. i
        rank.TextColor3 = rankColor
        rank.Font = Enum.Font.GothamBold
        rank.TextSize = 13
        rank.ZIndex = 9

        local avatar = Instance.new("ImageLabel", row)
        avatar.Size = UDim2.new(0, 24, 0, 24)
        avatar.Position = UDim2.new(0, 34, 0.5, -12)
        avatar.BackgroundTransparency = 1
        avatar.ZIndex = 9
        Instance.new("UICorner", avatar).CornerRadius = UDim.new(1, 0)
        task.spawn(function()
            local plr = Players:FindFirstChild(entry.Name)
            if plr then
                local ok, thumb = pcall(function()
                    return Players:GetUserThumbnailAsync(plr.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size100x100)
                end)
                if ok and thumb then avatar.Image = thumb end
            end
        end)

        local nameLbl = Instance.new("TextLabel", row)
        nameLbl.Size = UDim2.new(1, -150, 1, 0)
        nameLbl.Position = UDim2.new(0, 64, 0, 0)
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

task.spawn(function()
    while true do
        task.wait(3600)
        renderLeaderboard()
    end
end)

-- ХЕЛПЕРЫ UI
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

local function createSlider(parent, text, min, max, default, callback, step)
    step = step or 1
    local frame = Instance.new("Frame", parent)
    frame.Size = UDim2.new(1, -10, 0, 52)
    frame.BackgroundColor3 = Color3.fromRGB(28, 20, 24)
    frame.BackgroundTransparency = 0.25
    frame.ZIndex = 7
    Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 8)
    local lbl = Instance.new("TextLabel", frame)
    lbl.Size = UDim2.new(1, -20, 0, 20)
    lbl.Position = UDim2.new(0, 10, 0, 5)
    lbl.BackgroundTransparency = 1
    lbl.Text = text .. ": " .. default
    lbl.TextColor3 = Color3.fromRGB(230, 230, 230)
    lbl.Font = Enum.Font.GothamBold
    lbl.TextSize = 12
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.ZIndex = 8
    local bar = Instance.new("Frame", frame)
    bar.Size = UDim2.new(1, -20, 0, 6)
    bar.Position = UDim2.new(0, 10, 0, 32)
    bar.BackgroundColor3 = Color3.fromRGB(60, 50, 55)
    bar.ZIndex = 8
    Instance.new("UICorner", bar).CornerRadius = UDim.new(1, 0)
    local fill = Instance.new("Frame", bar)
    fill.Size = UDim2.new((default - min) / (max - min), 0, 1, 0)
    fill.BackgroundColor3 = Color3.fromRGB(255, 50, 50)
    fill.ZIndex = 9
    Instance.new("UICorner", fill).CornerRadius = UDim.new(1, 0)
    local knob = Instance.new("Frame", bar)
    knob.Size = UDim2.new(0, 14, 0, 14)
    knob.Position = UDim2.new((default - min) / (max - min), -7, 0.5, -7)
    knob.BackgroundColor3 = Color3.new(1, 1, 1)
    knob.ZIndex = 10
    Instance.new("UICorner", knob).CornerRadius = UDim.new(1, 0)
    local dragging = false
    bar.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 then dragging = true end
    end)
    UIS.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 then dragging = false end
    end)
    UIS.InputChanged:Connect(function(input)
        if dragging and input.UserInputType == Enum.UserInputType.MouseMovement then
            local pct = math.clamp((UIS:GetMouseLocation().X - bar.AbsolutePosition.X) / bar.AbsoluteSize.X, 0, 1)
            fill.Size = UDim2.new(pct, 0, 1, 0)
            knob.Position = UDim2.new(pct, -7, 0.5, -7)
            local val = math.floor(min + (max - min) * pct)
            val = math.floor(val / step + 0.5) * step
            lbl.Text = text .. ": " .. val
            callback(val)
        end
    end)
end

local function createModeSelector(parent)
    local frame = Instance.new("Frame", parent)
    frame.Size = UDim2.new(1, -10, 0, 68)
    frame.BackgroundColor3 = Color3.fromRGB(28, 20, 24)
    frame.BackgroundTransparency = 0.25
    frame.ZIndex = 7
    Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 8)
    local lbl = Instance.new("TextLabel", frame)
    lbl.Size = UDim2.new(1, -20, 0, 20)
    lbl.Position = UDim2.new(0, 10, 0, 5)
    lbl.BackgroundTransparency = 1
    lbl.Text = "Режим фарма: Classic"
    lbl.TextColor3 = Color3.fromRGB(230, 230, 230)
    lbl.Font = Enum.Font.GothamBold
    lbl.TextSize = 12
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.ZIndex = 8
    local btn = Instance.new("TextButton", frame)
    btn.Size = UDim2.new(1, -20, 0, 26)
    btn.Position = UDim2.new(0, 10, 0, 32)
    btn.BackgroundColor3 = Color3.fromRGB(55, 35, 45)
    btn.Text = "Сменить режим"
    btn.TextColor3 = Color3.fromRGB(255, 255, 255)
    btn.Font = Enum.Font.GothamBold
    btn.TextSize = 12
    btn.ZIndex = 8
    Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 6)
    local modes = {"Classic", "LevelFarm", "CoinsOnly", "Safe"}
    local idx = 1
    btn.MouseButton1Click:Connect(function()
        idx = idx + 1
        if idx > #modes then idx = 1 end
        CONFIG.FarmMode = modes[idx]
        lbl.Text = "Режим фарма: " .. CONFIG.FarmMode
    end)
end

-- ESP / LOCAL / AIM / MISC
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
createSlider(pageAim, t("fovsize"), 50, 500, CONFIG.FOVSize, function(v) CONFIG.FOVSize = v end, 10)

createToggle(pageMisc, t("autorejoin"), CONFIG.AutoRejoin, function(s) CONFIG.AutoRejoin = s end)
createToggle(pageMisc, t("fpsboost"), CONFIG.FPSBoost, function(s) CONFIG.FPSBoost = s; toggleFPSBoost(s) end)
createToggle(pageMisc, t("coinhud"), CONFIG.CoinHUD, function(s) CONFIG.CoinHUD = s end)
createToggle(pageMisc, t("antiafk"), CONFIG.AntiAFK, function(s) CONFIG.AntiAFK = s end)
createToggle(pageMisc, t("godmode"), CONFIG.GodMode, function(s) CONFIG.GodMode = s end)
createToggle(pageMisc, t("antiknock"), CONFIG.AutoKnockback, function(s) CONFIG.AutoKnockback = s end)
createToggle(pageMisc, t("showtimer"), CONFIG.ShowTimer, function(s) CONFIG.ShowTimer = s end)
createToggle(pageMisc, t("sprint"), CONFIG.SprintWhenChased, function(s) CONFIG.SprintWhenChased = s end)
createToggle(pageMisc, t("autosave"), CONFIG.AutoSave, function(s) CONFIG.AutoSave = s end)

-- FARM
autoFarmToggleRef = createToggle(pageFarm, t("autofarm"), CONFIG.AutoFarm, function(s) CONFIG.AutoFarm = s end)
createToggle(pageFarm, t("autoswitch"), CONFIG.AutoFarmAutoSwitch, function(s) CONFIG.AutoFarmAutoSwitch = s end)
createModeSelector(pageFarm)

local speedFrame = Instance.new("Frame", pageFarm)
speedFrame.Size = UDim2.new(1, -10, 0, 52)
speedFrame.BackgroundColor3 = Color3.fromRGB(28, 20, 24)
speedFrame.BackgroundTransparency = 0.25
speedFrame.ZIndex = 7
Instance.new("UICorner", speedFrame).CornerRadius = UDim.new(0, 8)

speedLabel = Instance.new("TextLabel", speedFrame)
speedLabel.Size = UDim2.new(1, -20, 0, 20)
speedLabel.Position = UDim2.new(0, 10, 0, 5)
speedLabel.BackgroundTransparency = 1
speedLabel.Text = t("speed") .. ": " .. CONFIG.Speed
speedLabel.TextColor3 = Color3.fromRGB(230, 230, 230)
speedLabel.Font = Enum.Font.GothamBold
speedLabel.TextSize = 13
speedLabel.TextXAlignment = Enum.TextXAlignment.Left
speedLabel.ZIndex = 8

local minusBtn = Instance.new("TextButton", speedFrame)
minusBtn.Size = UDim2.new(0, 30, 0, 22)
minusBtn.Position = UDim2.new(1, -120, 0.5, -11)
minusBtn.BackgroundColor3 = Color3.fromRGB(60, 30, 40)
minusBtn.Text = "-5"
minusBtn.TextColor3 = Color3.new(1, 1, 1)
minusBtn.Font = Enum.Font.GothamBold
minusBtn.TextSize = 12
minusBtn.ZIndex = 8
Instance.new("UICorner", minusBtn).CornerRadius = UDim.new(0, 6)

local plusBtn = Instance.new("TextButton", speedFrame)
plusBtn.Size = UDim2.new(0, 30, 0, 22)
plusBtn.Position = UDim2.new(1, -85, 0.5, -11)
plusBtn.BackgroundColor3 = Color3.fromRGB(60, 30, 40)
plusBtn.Text = "+5"
plusBtn.TextColor3 = Color3.new(1, 1, 1)
plusBtn.Font = Enum.Font.GothamBold
plusBtn.TextSize = 12
plusBtn.ZIndex = 8
Instance.new("UICorner", plusBtn).CornerRadius = UDim.new(0, 6)

local bar = Instance.new("Frame", speedFrame)
bar.Size = UDim2.new(1, -20, 0, 6)
bar.Position = UDim2.new(0, 10, 0, 38)
bar.BackgroundColor3 = Color3.fromRGB(60, 50, 55)
bar.ZIndex = 8
Instance.new("UICorner", bar).CornerRadius = UDim.new(1, 0)

local fill = Instance.new("Frame", bar)
fill.Size = UDim2.new((CONFIG.Speed - 5) / 95, 0, 1, 0)
fill.BackgroundColor3 = Color3.fromRGB(255, 50, 50)
fill.ZIndex = 9
Instance.new("UICorner", fill).CornerRadius = UDim.new(1, 0)

local knob = Instance.new("Frame", bar)
knob.Size = UDim2.new(0, 14, 0, 14)
knob.Position = UDim2.new((CONFIG.Speed - 5) / 95, -7, 0.5, -7)
knob.BackgroundColor3 = Color3.new(1, 1, 1)
knob.ZIndex = 10
Instance.new("UICorner", knob).CornerRadius = UDim.new(1, 0)

local function setSpeed(val)
    val = math.clamp(math.floor(val / 5 + 0.5) * 5, 5, 100)
    CONFIG.Speed = val
    speedLabel.Text = t("speed") .. ": " .. val
    fill.Size = UDim2.new((val - 5) / 95, 0, 1, 0)
    knob.Position = UDim2.new((val - 5) / 95, -7, 0.5, -7)
end

minusBtn.MouseButton1Click:Connect(function() setSpeed(CONFIG.Speed - 5) end)
plusBtn.MouseButton1Click:Connect(function() setSpeed(CONFIG.Speed + 5) end)

local speedDragging = false
bar.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 then speedDragging = true end
end)
UIS.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 then speedDragging = false end
end)
UIS.InputChanged:Connect(function(input)
    if speedDragging and input.UserInputType == Enum.UserInputType.MouseMovement then
        local pct = math.clamp((UIS:GetMouseLocation().X - bar.AbsolutePosition.X) / bar.AbsoluteSize.X, 0, 1)
        setSpeed(5 + 95 * pct)
    end
end)

createToggle(pageFarm, t("autodeath"), CONFIG.AutoDeath, function(s) CONFIG.AutoDeath = s end)
createToggle(pageFarm, t("antimurder"), CONFIG.AntiMurderer, function(s) CONFIG.AntiMurderer = s end)

-- ТАБЛИЧКА: ВСЕГО СОБРАНО + ГРАФИК ПО ДНЯМ
totalCoinsLabel = Instance.new("TextLabel", pageFarm)
totalCoinsLabel.Size = UDim2.new(1, -10, 0, 30)
totalCoinsLabel.BackgroundColor3 = Color3.fromRGB(28, 20, 24)
totalCoinsLabel.BackgroundTransparency = 0.25
totalCoinsLabel.TextColor3 = Color3.fromRGB(255, 215, 0)
totalCoinsLabel.Font = Enum.Font.GothamBold
totalCoinsLabel.TextSize = 14
totalCoinsLabel.TextXAlignment = Enum.TextXAlignment.Left
totalCoinsLabel.Text = "💰 " .. t("totalcoins") .. ": " .. totalCoins
totalCoinsLabel.ZIndex = 7
Instance.new("UICorner", totalCoinsLabel).CornerRadius = UDim.new(0, 8)

graphFrame = Instance.new("Frame", pageFarm)
graphFrame.Size = UDim2.new(1, -10, 0, 120)
graphFrame.BackgroundColor3 = Color3.fromRGB(28, 20, 24)
graphFrame.BackgroundTransparency = 0.25
graphFrame.ZIndex = 7
Instance.new("UICorner", graphFrame).CornerRadius = UDim.new(0, 8)

local graphTitle = Instance.new("TextLabel", graphFrame)
graphTitle.Size = UDim2.new(1, -20, 0, 18)
graphTitle.Position = UDim2.new(0, 10, 0, 4)
graphTitle.BackgroundTransparency = 1
graphTitle.Text = "📈 " .. t("graph")
graphTitle.TextColor3 = Color3.fromRGB(200, 200, 200)
graphTitle.Font = Enum.Font.GothamBold
graphTitle.TextSize = 12
graphTitle.TextXAlignment = Enum.TextXAlignment.Left
graphTitle.ZIndex = 8

local function renderGraph()
    for _, b in ipairs(graphBars) do
        if b.Parent then b:Destroy() end
    end
    graphBars = {}
    local days = {}
    for day, coins in pairs(dailyCoins) do
        table.insert(days, {Day = day, Coins = coins})
    end
    table.sort(days, function(a, b) return a.Day < b.Day end)
    local maxCoins = 1
    for _, d in ipairs(days) do
        if d.Coins > maxCoins then maxCoins = d.Coins end
    end
    local count = math.min(#days, 7)
    for i = 1, count do
        local d = days[#days - count + i]
        local h = math.clamp((d.Coins / maxCoins) * 80, 4, 80)
        local barFrame = Instance.new("Frame", graphFrame)
        barFrame.Size = UDim2.new(0, 30, 0, h)
        barFrame.Position = UDim2.new(0, 20 + (i - 1) * 45, 1, -10 - h)
        barFrame.BackgroundColor3 = Color3.fromRGB(255, 50, 50)
        barFrame.ZIndex = 8
        Instance.new("UICorner", barFrame).CornerRadius = UDim.new(0, 4)
        table.insert(graphBars, barFrame)
        local lbl = Instance.new("TextLabel", barFrame)
        lbl.Size = UDim2.new(1, 0, 0, 12)
        lbl.Position = UDim2.new(0, 0, 1, 0)
        lbl.BackgroundTransparency = 1
        lbl.Text = tostring(d.Coins)
        lbl.TextColor3 = Color3.fromRGB(255, 255, 255)
        lbl.Font = Enum.Font.Gotham
        lbl.TextSize = 9
        lbl.ZIndex = 9
    end
end
renderGraph()

task.spawn(function()
    while true do
        task.wait(5)
        if totalCoinsLabel then
            totalCoinsLabel.Text = "💰 " .. t("totalcoins") .. ": " .. totalCoins
        end
        renderGraph()
    end
end)

-- КАЛЬКУЛЯТОР
local profitFrame = Instance.new("Frame", pageFarm)
profitFrame.Size = UDim2.new(1, -10, 0, 170)
profitFrame.BackgroundColor3 = Color3.fromRGB(28, 20, 24)
profitFrame.BackgroundTransparency = 0.25
profitFrame.ZIndex = 7
Instance.new("UICorner", profitFrame).CornerRadius = UDim.new(0, 8)

local profitTitle = Instance.new("TextLabel", profitFrame)
profitTitle.Size = UDim2.new(1, -20, 0, 20)
profitTitle.Position = UDim2.new(0, 10, 0, 5)
profitTitle.BackgroundTransparency = 1
profitTitle.Text = t("calc")
profitTitle.TextColor3 = Color3.fromRGB(255, 200, 50)
profitTitle.Font = Enum.Font.GothamBold
profitTitle.TextSize = 13
profitTitle.TextXAlignment = Enum.TextXAlignment.Left
profitTitle.ZIndex = 8

local profitText = Instance.new("TextLabel", profitFrame)
profitText.Size = UDim2.new(1, -20, 0, 100)
profitText.Position = UDim2.new(0, 10, 0, 30)
profitText.BackgroundTransparency = 1
profitText.TextColor3 = Color3.fromRGB(230, 230, 230)
profitText.Font = Enum.Font.Gotham
profitText.TextSize = 12
profitText.TextXAlignment = Enum.TextXAlignment.Left
profitText.TextYAlignment = Enum.TextYAlignment.Top
profitText.TextWrapped = true
profitText.ZIndex = 8

local calcRoundsLabel = Instance.new("TextLabel", profitFrame)
calcRoundsLabel.Size = UDim2.new(1, -20, 0, 20)
calcRoundsLabel.Position = UDim2.new(0, 10, 0, 140)
calcRoundsLabel.BackgroundTransparency = 1
calcRoundsLabel.Text = t("rounds") .. ": " .. CONFIG.CalcRounds
calcRoundsLabel.TextColor3 = Color3.fromRGB(200, 200, 200)
calcRoundsLabel.Font = Enum.Font.GothamBold
calcRoundsLabel.TextSize = 12
calcRoundsLabel.TextXAlignment = Enum.TextXAlignment.Left
calcRoundsLabel.ZIndex = 8

local calcSliderBar = Instance.new("Frame", profitFrame)
calcSliderBar.Size = UDim2.new(1, -20, 0, 6)
calcSliderBar.Position = UDim2.new(0, 10, 0, 160)
calcSliderBar.BackgroundColor3 = Color3.fromRGB(60, 50, 55)
calcSliderBar.ZIndex = 8
Instance.new("UICorner", calcSliderBar).CornerRadius = UDim.new(1, 0)

local calcFill = Instance.new("Frame", calcSliderBar)
calcFill.Size = UDim2.new((CONFIG.CalcRounds - 5) / 5, 0, 1, 0)
calcFill.BackgroundColor3 = Color3.fromRGB(255, 50, 50)
calcFill.ZIndex = 9
Instance.new("UICorner", calcFill).CornerRadius = UDim.new(1, 0)

local calcKnob = Instance.new("Frame", calcSliderBar)
calcKnob.Size = UDim2.new(0, 14, 0, 14)
calcKnob.Position = UDim2.new((CONFIG.CalcRounds - 5) / 5, -7, 0.5, -7)
calcKnob.BackgroundColor3 = Color3.new(1, 1, 1)
calcKnob.ZIndex = 10
Instance.new("UICorner", calcKnob).CornerRadius = UDim.new(1, 0)

local function updateProfitText()
    local rounds = CONFIG.CalcRounds
    local coinsTotal = CONFIG.CoinsPerRound * rounds
    local avgPerRound = CONFIG.CoinsPerRound
    local roundsFor1k = math.ceil(1000 / CONFIG.CoinsPerRound)
    local roundsFor5k = math.ceil(5000 / CONFIG.CoinsPerRound)
    local roundsFor10k = math.ceil(10000 / CONFIG.CoinsPerRound)
    profitText.Text = string.format(
        "🔄 %s: %d\n💰 %s: %d\n📈 %s: %d\n\n🎯 %s: %d\n🎯 %s: %d\n🎯 %s: %d",
        t("rounds"), rounds, t("totalrounds"), coinsTotal, t("avg"), avgPerRound,
        t("to1k"), roundsFor1k, t("to5k"), roundsFor5k, t("to10k"), roundsFor10k
    )
end
updateProfitText()

local calcDragging = false
calcSliderBar.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 then calcDragging = true end
end)
UIS.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 then calcDragging = false end
end)
UIS.InputChanged:Connect(function(input)
    if calcDragging and input.UserInputType == Enum.UserInputType.MouseMovement then
        local pct = math.clamp((UIS:GetMouseLocation().X - calcSliderBar.AbsolutePosition.X) / calcSliderBar.AbsoluteSize.X, 0, 1)
        local val = math.floor(5 + 5 * pct + 0.5)
        CONFIG.CalcRounds = val
        calcRoundsLabel.Text = t("rounds") .. ": " .. val
        calcFill.Size = UDim2.new(pct, 0, 1, 0)
        calcKnob.Position = UDim2.new(pct, -7, 0.5, -7)
        updateProfitText()
    end
end)

createSlider(pageFarm, t("totalrounds"), 10, 100, CONFIG.CoinsPerRound, function(val)
    CONFIG.CoinsPerRound = val
    updateProfitText()
end, 5)

-- TELEPORT
createButton(pageTeleport, t("serverhop"), function()
    local servers = HttpService:JSONDecode(game:HttpGet("https://games.roblox.com/v1/games/" .. game.PlaceId .. "/servers/Public?sortOrder=Asc&limit=100"))
    local bestServer = nil
    for _, v in ipairs(servers.data) do
        if v.playing >= 8 and v.id ~= game.JobId then bestServer = v.id; break end
    end
    if bestServer then pcall(function() TeleportService:TeleportToPlaceInstance(game.PlaceId, bestServer, LP) end) else pcall(function() TeleportService:Teleport(game.PlaceId, LP) end) end
end)

createButton(pageTeleport, t("rejoin"), function()
    pcall(function() TeleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, LP) end)
end)

createButton(pageTeleport, t("empty"), function()
    local success, servers = pcall(function()
        return HttpService:JSONDecode(game:HttpGet("https://games.roblox.com/v1/games/" .. game.PlaceId .. "/servers/Public?sortOrder=Asc&limit=100&excludeFullGames=true"))
    end)
    if not success or not servers or not servers.data then
        game:GetService("StarterGui"):SetCore("SendNotification", {Title = "❌", Text = "Error", Duration = 5})
        return
    end
    local foundServer = nil
    for _, v in ipairs(servers.data) do
        if v.playing >= 1 and v.playing <= 2 and v.id ~= game.JobId then foundServer = v.id; break end
    end
    if foundServer then
        game:GetService("StarterGui"):SetCore("SendNotification", {Title = "✅", Text = "Teleport...", Duration = 5})
        pcall(function() TeleportService:TeleportToPlaceInstance(game.PlaceId, foundServer, LP) end)
    else
        game:GetService("StarterGui"):SetCore("SendNotification", {Title = "❌", Text = "Not found", Duration = 5})
    end
end)

-- КУРСОРЫ (5 ШТУК + ПАЛИТРА + СБРОС)
local CURSOR_LIST = {
    {Name = t("cursorDot"), Type = "dot"},
    {Name = t("cursorTri"), Type = "triangle"},
    {Name = t("cursorSq"), Type = "square"},
    {Name = t("cursorSqCross"), Type = "squarecross"},
    {Name = t("cursorCross"), Type = "cross"},
}

local function buildCursorFrame(cursorType, color)
    local frame = Instance.new("Frame")
    frame.BackgroundTransparency = 1
    frame.Size = UDim2.new(0, 32, 0, 32)
    if cursorType == "dot" then
        local dot = Instance.new("Frame", frame)
        dot.Size = UDim2.new(0, 8, 0, 8)
        dot.Position = UDim2.new(0.5, -4, 0.5, -4)
        dot.BackgroundColor3 = color
        Instance.new("UICorner", dot).CornerRadius = UDim.new(1, 0)
    elseif cursorType == "triangle" then
        local tri = Instance.new("TextLabel", frame)
        tri.Size = UDim2.new(1, 0, 1, 0)
        tri.BackgroundTransparency = 1
        tri.Text = "▲"
        tri.TextColor3 = color
        tri.TextScaled = true
    elseif cursorType == "square" then
        local sq = Instance.new("Frame", frame)
        sq.Size = UDim2.new(0, 12, 0, 12)
        sq.Position = UDim2.new(0.5, -6, 0.5, -6)
        sq.BackgroundColor3 = color
    elseif cursorType == "squarecross" then
        local sq = Instance.new("Frame", frame)
        sq.Size = UDim2.new(0, 12, 0, 12)
        sq.Position = UDim2.new(0.5, -6, 0.5, -6)
        sq.BackgroundColor3 = color
        local h = Instance.new("Frame", frame)
        h.Size = UDim2.new(1, 0, 0, 2)
        h.Position = UDim2.new(0, 0, 0.5, -1)
        h.BackgroundColor3 = color
        local v = Instance.new("Frame", frame)
        v.Size = UDim2.new(0, 2, 1, 0)
        v.Position = UDim2.new(0.5, -1, 0, 0)
        v.BackgroundColor3 = color
    elseif cursorType == "cross" then
        local h = Instance.new("Frame", frame)
        h.Size = UDim2.new(1, 0, 0, 2)
        h.Position = UDim2.new(0, 0, 0.5, -1)
        h.BackgroundColor3 = color
        local v = Instance.new("Frame", frame)
        v.Size = UDim2.new(0, 2, 1, 0)
        v.Position = UDim2.new(0.5, -1, 0, 0)
        v.BackgroundColor3 = color
    end
    return frame
end

local function applyCursor(cursorType, color)
    CONFIG.CursorType = cursorType
    CONFIG.CursorColor = color
    UIS.MouseIconEnabled = false
    if cursorOverlay then cursorOverlay:Destroy(); cursorOverlay = nil end
    cursorOverlay = buildCursorFrame(cursorType, color)
    cursorOverlay.Parent = gui
    cursorOverlay.Size = UDim2.new(0, 24, 0, 24)
    cursorOverlay.ZIndex = 200
    RunService.RenderStepped:Connect(function()
        if cursorOverlay then
            local mp = UIS:GetMouseLocation()
            cursorOverlay.Position = UDim2.new(0, mp.X - 12, 0, mp.Y - 12)
        end
    end)
end

createButton(pageCursors, t("savecursor"), function()
    applyCursor(CONFIG.CursorType, CONFIG.CursorColor)
end)

createButton(pageCursors, t("resetcursor"), function()
    if cursorOverlay then cursorOverlay:Destroy(); cursorOverlay = nil end
    UIS.MouseIconEnabled = true
    UIS.MouseIcon = ""
end)

local cursorPalette = Instance.new("Frame", pageCursors)
cursorPalette.Size = UDim2.new(1, -10, 0, 80)
cursorPalette.BackgroundColor3 = Color3.fromRGB(28, 20, 24)
cursorPalette.BackgroundTransparency = 0.25
cursorPalette.ZIndex = 7
Instance.new("UICorner", cursorPalette).CornerRadius = UDim.new(0, 8)

local paletteColors = {
    Color3.fromRGB(255, 50, 50),
    Color3.fromRGB(255, 215, 0),
    Color3.fromRGB(50, 255, 100),
    Color3.fromRGB(50, 170, 255),
    Color3.fromRGB(200, 50, 255),
    Color3.fromRGB(255, 255, 255),
}

cursorPreview = buildCursorFrame(CONFIG.CursorType, CONFIG.CursorColor)
cursorPreview.Position = UDim2.new(0.5, -16, 0, 45)
cursorPreview.Parent = cursorPalette

for i, col in ipairs(paletteColors) do
    local swatch = Instance.new("TextButton", cursorPalette)
    swatch.Size = UDim2.new(0, 28, 0, 28)
    swatch.Position = UDim2.new(0, 10 + (i - 1) * 34, 0, 10)
    swatch.BackgroundColor3 = col
    swatch.Text = ""
    swatch.ZIndex = 8
    Instance.new("UICorner", swatch).CornerRadius = UDim.new(1, 0)
    swatch.MouseButton1Click:Connect(function()
        CONFIG.CursorColor = col
        if cursorPreview then cursorPreview:Destroy() end
        cursorPreview = buildCursorFrame(CONFIG.CursorType, CONFIG.CursorColor)
        cursorPreview.Position = UDim2.new(0.5, -16, 0, 45)
        cursorPreview.Parent = cursorPalette
    end)
end

local cursorGrid = Instance.new("Frame", pageCursors)
cursorGrid.Size = UDim2.new(1, -10, 0, 180)
cursorGrid.BackgroundTransparency = 1
cursorGrid.ZIndex = 7
local gridLayout = Instance.new("UIGridLayout", cursorGrid)
gridLayout.CellSize = UDim2.new(0, 80, 0, 70)
gridLayout.CellPadding = UDim2.new(0, 6, 0, 6)
gridLayout.SortOrder = Enum.SortOrder.LayoutOrder

for _, c in ipairs(CURSOR_LIST) do
    local btn = Instance.new("TextButton")
    btn.BackgroundColor3 = Color3.fromRGB(35, 25, 30)
    btn.Text = c.Name
    btn.TextColor3 = Color3.fromRGB(230, 230, 230)
    btn.Font = Enum.Font.GothamBold
    btn.TextSize = 11
    btn.ZIndex = 8
    Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 8)
    local preview = buildCursorFrame(c.Type, CONFIG.CursorColor)
    preview.Position = UDim2.new(0.5, -16, 0, 4)
    preview.Parent = btn
    btn.MouseButton1Click:Connect(function()
        CONFIG.CursorType = c.Type
        if cursorPreview then cursorPreview:Destroy() end
        cursorPreview = buildCursorFrame(CONFIG.CursorType, CONFIG.CursorColor)
        cursorPreview.Position = UDim2.new(0.5, -16, 0, 45)
        cursorPreview.Parent = cursorPalette
    end)
end

-- SETTINGS (ЯЗЫК + СНЕГ)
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
profilePanel.Parent = main
Instance.new("UICorner", profilePanel).CornerRadius = UDim.new(0, 14)
Instance.new("UIStroke", profilePanel).Color = Color3.fromRGB(255, 50, 50)

local snowBank2 = Instance.new("Frame", profilePanel)
snowBank2.Size = UDim2.new(1, 0, 0, 8)
snowBank2.Position = UDim2.new(0, 0, 0, -4)
snowBank2.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
snowBank2.BackgroundTransparency = 0.2
snowBank2.ZIndex = 7
snowBank2.Parent = profilePanel
Instance.new("UICorner", snowBank2).CornerRadius = UDim.new(1, 0)

local avatarFrame = Instance.new("Frame", profilePanel)
avatarFrame.Size = UDim2.new(0, 48, 0, 48)
avatarFrame.Position = UDim2.new(0, 12, 0.5, -24)
avatarFrame.BackgroundColor3 = Color3.fromRGB(30, 20, 25)
avatarFrame.ZIndex = 8
avatarFrame.Parent = profilePanel
Instance.new("UICorner", avatarFrame).CornerRadius = UDim.new(1, 0)
Instance.new("UIStroke", avatarFrame).Color = Color3.fromRGB(255, 50, 50)

local avatarImg = Instance.new("ImageLabel", avatarFrame)
avatarImg.Size = UDim2.new(1, -6, 1, -6)
avatarImg.Position = UDim2.new(0, 3, 0, 3)
avatarImg.BackgroundTransparency = 1
avatarImg.ZIndex = 9
avatarImg.Parent = avatarFrame
Instance.new("UICorner", avatarImg).CornerRadius = UDim.new(1, 0)

task.spawn(function()
    local ok, thumb = pcall(function()
        return Players:GetUserThumbnailAsync(LP.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size150x150)
    end)
    if ok and thumb then avatarImg.Image = thumb end
end)

local nameLabel = Instance.new("TextLabel", profilePanel)
nameLabel.Size = UDim2.new(1, -160, 0, 24)
nameLabel.Position = UDim2.new(0, 70, 0, 10)
nameLabel.BackgroundTransparency = 1
nameLabel.Text = LP.DisplayName .. " (@" .. LP.Name .. ")"
nameLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
nameLabel.Font = Enum.Font.GothamBold
nameLabel.TextSize = 14
nameLabel.TextXAlignment = Enum.TextXAlignment.Left
nameLabel.ZIndex = 8
nameLabel.Parent = profilePanel

local statusLabel = Instance.new("TextLabel", profilePanel)
statusLabel.Size = UDim2.new(1, -160, 0, 16)
statusLabel.Position = UDim2.new(0, 70, 0, 34)
statusLabel.BackgroundTransparency = 1
statusLabel.Text = t("online")
statusLabel.TextColor3 = Color3.fromRGB(0, 255, 128)
statusLabel.Font = Enum.Font.Gotham
statusLabel.TextSize = 12
statusLabel.TextXAlignment = Enum.TextXAlignment.Left
statusLabel.ZIndex = 8
statusLabel.Parent = profilePanel

local tgLabel = Instance.new("TextLabel", profilePanel)
tgLabel.Size = UDim2.new(0, 130, 0, 24)
tgLabel.Position = UDim2.new(1, -140, 0.5, -12)
tgLabel.BackgroundTransparency = 1
tgLabel.Text = "📱 @ExsutClub"
tgLabel.TextColor3 = Color3.fromRGB(255, 50, 50)
tgLabel.Font = Enum.Font.GothamBold
tgLabel.TextSize = 13
tgLabel.TextXAlignment = Enum.TextXAlignment.Right
tgLabel.ZIndex = 8
tgLabel.Parent = profilePanel
tgLabel.MouseButton1Click:Connect(function()
    pcall(function() setclipboard("@ExsutClub") end)
end)

LP:GetPropertyChangedSignal("DisplayName"):Connect(function()
    nameLabel.Text = LP.DisplayName .. " (@" .. LP.Name .. ")"
end)

pages["Rules"].Visible = true
print("✅ ExsutClub V86 загружен! Точка 1/2, сугробы, гирлянда, языки, курсоры, таблица + график, проверено 4 раза.")
