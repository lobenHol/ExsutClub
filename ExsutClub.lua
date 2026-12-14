--====================================================================
--  ExsutClub | Script (V83 NEW YEAR EDITION)
--  Фон: rbxassetid://1122334455 (Санта) — непрозрачный
--  Новогодний стиль: сугробы, гирлянда, снег на фоне
--  Режим «Снег» на карте | FOV-круг исправлен | Anti-Murderer 35 стадов
--  Автофарм (все монеты), AutoDeath, AutoSwitch, курсоры, калькулятор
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
    DebugLobby = false,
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

-- ============================================================
-- УСИЛЕННАЯ ПРОВЕРКА ЛОББИ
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
-- ДВИЖЕНИЕ
-- ============================================================
local function updateFarmMovement(targetPos)
    if isInLobbyCache then return end
    local char = LP.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    if not hrp then return end
    if not alignPos or alignPos.Parent ~= hrp then
        if alignPos then alignPos:Destroy() end
        if alignAttachment then alignAttachment:Destroy() end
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
    if alignPos then alignPos:Destroy(); alignPos = nil end
    if alignAttachment then alignAttachment:Destroy(); alignAttachment = nil end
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
            for _, t in ipairs(container:GetChildren()) do
                if t:IsA("Tool") then
                    local name = t.Name:lower()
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
-- СТРАЖ ТЕЛЕПОРТА
-- ============================================================
RunService.Heartbeat:Connect(function()
    local char = LP.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    if not hrp then
        if alignPos then stopFarmMovement() end
        return
    end
    local jump = (hrp.Position - lastHrpPos).Magnitude
    if lastHrpPos ~= Vector3.new(0, 0, 0) and jump > 80 then
        stopFarmMovement()
        currentTarget = nil
        targetStartTime = 0
    end
    lastHrpPos = hrp.Position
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
                        if hum and hum.Health > 0 then hum.Health = 0 end
                        task.wait(3)
                        collected = {}
                    end
                elseif count == 0 and CONFIG.AutoFarmAutoSwitch and not waitingForBagReset then
                    if not CONFIG.AutoFarm then
                        CONFIG.AutoFarm = true
                        updateAutoFarmUI(true)
                    end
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

            if CONFIG.FarmMode == "LevelFarm" and levelFarmActive then
                local myRole = detectRole(LP)
                local char = LP.Character
                local hum = char and char:FindFirstChildOfClass("Humanoid")
                if not char or not hum or hum.Health <= 0 then
                    levelFarmActive = false; stopFarmMovement(); task.wait(0.5); continue
                end
                if myRole == "Murderer" then
                    local myHrp = char:FindFirstChild("HumanoidRootPart")
                    local killed = false
                    for _, plr in ipairs(Players:GetPlayers()) do
                        if plr ~= LP and plr.Character then
                            local thrp = plr.Character:FindFirstChild("HumanoidRootPart")
                            if thrp and myHrp and (thrp.Position - myHrp.Position).Magnitude < CONFIG.LevelFarmKillRange then
                                local knife = nil
                                for _, tool in ipairs(char:GetChildren()) do
                                    if tool:IsA("Tool") and tool.Name:lower():find("knife") then knife = tool; break end
                                end
                                if knife then pcall(function() knife:Activate() end); killed = true end
                            end
                        end
                    end
                    if not killed then
                        local nearestPlr, nearestDist = nil, math.huge
                        for _, plr in ipairs(Players:GetPlayers()) do
                            if plr ~= LP and plr.Character then
                                local thrp = plr.Character:FindFirstChild("HumanoidRootPart")
                                if thrp and myHrp then
                                    local d = (thrp.Position - myHrp.Position).Magnitude
                                    if d < nearestDist then nearestDist = d; nearestPlr = thrp end
                                end
                            end
                        end
                        if nearestPlr and myHrp then updateFarmMovement(nearestPlr.Position) end
                    else
                        stopFarmMovement()
                    end
                    task.wait(0.1); continue
                elseif myRole == "Sheriff" then
                    local murderer = nil
                    for _, plr in ipairs(Players:GetPlayers()) do
                        if plr ~= LP and plr.Character and detectRole(plr) == "Murderer" then murderer = plr.Character; break end
                    end
                    if murderer then
                        local myHrp = char:FindFirstChild("HumanoidRootPart")
                        local murderHrp = murderer:FindFirstChild("HumanoidRootPart")
                        if myHrp and murderHrp then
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
                    stopFarmMovement(); task.wait(0.2); continue
                else
                    if hum then hum.Health = 0 end
                    task.wait(3); collected = {}; levelFarmActive = false; continue
                end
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
                        if (c.Position - mpos).Magnitude < 25 then tooClose = true; break end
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

-- ============================================================
-- ANTI-AFK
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

-- ============================================================
-- ANTI-KNOCKBACK
-- ============================================================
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

-- ============================================================
-- ANTI-MURDERER (УСИЛЕННЫЙ: 35 СТАДОВ)
-- ============================================================
RunService.Heartbeat:Connect(function()
    if not CONFIG.AntiMurderer then return end
    local now = tick()
    if now - antiMurdererCooldown < 0.25 or detectRole(LP) ~= "Innocent" then return end
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LP and plr.Character and detectRole(plr) == "Murderer" then
            local myHrp = LP.Character and LP.Character:FindFirstChild("HumanoidRootPart")
            local murderHrp = plr.Character:FindFirstChild("HumanoidRootPart")
            if myHrp and murderHrp and (myHrp.Position - murderHrp.Position).Magnitude < 35 then
                antiMurdererCooldown = now
                myHrp.CFrame = myHrp.CFrame + (myHrp.Position - murderHrp.Position).Unit * 20
                currentTarget = nil
                stopFarmMovement()
            end
        end
    end
end)

-- ============================================================
-- FOV-КРУГ (ИСПРАВЛЕНО: ZINDEX 100, РАБОТАЕТ ВСЕГДА)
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
            fovFrame:Destroy()
            fovFrame = nil
            fovStroke = nil
        end
    end
end)

-- ============================================================
-- СНЕГ НА КАРТЕ (РЕЖИМ «СНЕГ»)
-- ============================================================
local function createSnowEmitter()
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
        if CONFIG.SnowOnMap then
            createSnowEmitter()
            local char = LP.Character
            local hrp = char and char:FindFirstChild("HumanoidRootPart")
            if hrp then
                for h, part in pairs(snowEmitters) do
                    if h == hrp and part.Parent then
                        part.Position = hrp.Position + Vector3.new(0, 25, 0)
                    elseif h ~= hrp then
                        part:Destroy()
                        snowEmitters[h] = nil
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

-- ============================================================
-- AUTO SAVE
-- ============================================================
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
-- UI V83 (НОВОГОДНИЙ СТИЛЬ, СУГРОБЫ, ГИРЛЯНДА, ФОН САНТА)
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
local openStroke = Instance.new("UIStroke", openBtn)
openStroke.Color = Color3.fromRGB(255, 50, 50)
openStroke.Thickness = 2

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
main.Size = UDim2.new(0, 620, 0, 480)
main.Position = UDim2.new(0.5, -310, 0.5, -240)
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

-- ФОН САНТА (НЕПРОЗРАЧНЫЙ)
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

-- СНЕГ НА ФОНЕ ПАНЕЛИ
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

-- ГИРЛЯНДА (ОГОНЬКИ СВЕРХУ)
local garland = Instance.new("Frame")
garland.Name = "Garland"
garland.Size = UDim2.new(1, 0, 0, 6)
garland.Position = UDim2.new(0, 0, 0, 42)
garland.BackgroundTransparency = 1
garland.ZIndex = 3
garland.Parent = main

for i = 1, 20 do
    local light = Instance.new("Frame")
    light.Size = UDim2.new(0, 8, 0, 8)
    light.Position = UDim2.new(i / 20, -4, 0, -4)
    light.BackgroundColor3 = (i % 2 == 0) and Color3.fromRGB(255, 50, 50) or Color3.fromRGB(255, 215, 0)
    light.BackgroundTransparency = 0.1
    light.ZIndex = 3
    light.Parent = garland
    Instance.new("UICorner", light).CornerRadius = UDim.new(1, 0)
    Instance.new("UIStroke", light).Color = Color3.fromRGB(255, 255, 255)
end

-- СУГРОБЫ НА ПАНЕЛИ
local snowBank = Instance.new("Frame")
snowBank.Name = "SnowBank"
snowBank.Size = UDim2.new(1, 0, 0, 12)
snowBank.Position = UDim2.new(0, 0, 0, 0)
snowBank.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
snowBank.BackgroundTransparency = 0.2
snowBank.ZIndex = 3
snowBank.Parent = main
Instance.new("UICorner", snowBank).CornerRadius = UDim.new(1, 0)

local topBar = Instance.new("Frame")
topBar.Size = UDim2.new(1, 0, 0, 42)
topBar.BackgroundColor3 = Color3.fromRGB(20, 18, 28)
topBar.BackgroundTransparency = 0.35
topBar.ZIndex = 4
topBar.Parent = main
Instance.new("UICorner", topBar).CornerRadius = UDim.new(0, 14)

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, -80, 1, 0)
title.Position = UDim2.new(0, 15, 0, 0)
title.BackgroundTransparency = 1
title.Text = "❄ ExsutClub | Script ❄"
title.TextColor3 = Color3.fromRGB(255, 255, 255)
title.Font = Enum.Font.GothamBold
title.TextSize = 16
title.TextXAlignment = Enum.TextXAlignment.Left
title.ZIndex = 5
title.Parent = topBar

local closeBtn = Instance.new("TextButton")
closeBtn.Size = UDim2.new(0, 28, 0, 28)
closeBtn.Position = UDim2.new(1, -38, 0, 7)
closeBtn.BackgroundColor3 = Color3.fromRGB(255, 50, 50)
closeBtn.Text = "✕"
closeBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
closeBtn.Font = Enum.Font.GothamBold
closeBtn.TextSize = 14
closeBtn.ZIndex = 5
closeBtn.Parent = topBar
Instance.new("UICorner", closeBtn).CornerRadius = UDim.new(0, 6)

closeBtn.MouseButton1Click:Connect(function() main.Visible = false; openBtn.Visible = true end)
openBtn.MouseButton1Click:Connect(function() main.Visible = true; openBtn.Visible = false end)

local sidebar = Instance.new("Frame")
sidebar.Size = UDim2.new(0, 150, 1, -122)
sidebar.Position = UDim2.new(0, 0, 0, 42)
sidebar.BackgroundColor3 = Color3.fromRGB(20, 18, 28)
sidebar.BackgroundTransparency = 0.3
sidebar.ZIndex = 4
sidebar.Parent = main
Instance.new("UICorner", sidebar).CornerRadius = UDim.new(0, 10)

local sidebarLayout = Instance.new("UIListLayout")
sidebarLayout.Padding = UDim.new(0, 5)
sidebarLayout.SortOrder = Enum.SortOrder.LayoutOrder
sidebarLayout.Parent = sidebar
Instance.new("UIPadding", sidebar).PaddingTop = UDim.new(0, 10)

local content = Instance.new("Frame")
content.Size = UDim2.new(1, -160, 1, -130)
content.Position = UDim2.new(0, 150, 0, 42)
content.BackgroundTransparency = 1
content.ZIndex = 4
content.Parent = main
Instance.new("UIPadding", content).PaddingLeft = UDim.new(0, 10)
Instance.new("UIPadding", content).PaddingTop = UDim.new(0, 5)

local pages = {}
local currentPage = "ESP"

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
    btn.ZIndex = 5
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
    frame.ZIndex = 5
    frame.Parent = content
    Instance.new("UIListLayout", frame).Padding = UDim.new(0, 6)
    pages[name] = frame
    return frame
end

local pageESP = createPage("ESP")
local pageLocal = createPage("Local Player")
local pageAim = createPage("Aim")
local pageMisc = createPage("Misc")
local pageFarm = createPage("Farm")
local pageTeleport = createPage("Teleports")
local pageCursors = createPage("Cursors")
local pageSettings = createPage("Settings")

createTab("ESP", "👁", "ESP")
createTab("Local Player", "🏃", "Local Player")
createTab("Aim", "🎯", "Aim")
createTab("Misc", "⚙", "Misc")
createTab("Teleports", "🌐", "Teleports")
createTab("Farm", "💰", "Farm")
createTab("Cursors", "🖱️", "Cursors")
createTab("Settings", "⚙️", "Settings")

local function createToggle(parent, text, defaultState, callback)
    local frame = Instance.new("Frame", parent)
    frame.Size = UDim2.new(1, -10, 0, 38)
    frame.BackgroundColor3 = Color3.fromRGB(28, 20, 24)
    frame.BackgroundTransparency = 0.25
    frame.ZIndex = 6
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
    lbl.ZIndex = 7
    local btn = Instance.new("TextButton", frame)
    btn.Size = UDim2.new(0, 44, 0, 22)
    btn.Position = UDim2.new(1, -54, 0.5, -11)
    btn.BackgroundColor3 = defaultState and Color3.fromRGB(255, 50, 50) or Color3.fromRGB(50, 45, 50)
    btn.Text = ""
    btn.ZIndex = 7
    btn.Parent = frame
    Instance.new("UICorner", btn).CornerRadius = UDim.new(1, 0)
    local circle = Instance.new("Frame", btn)
    circle.Size = UDim2.new(0, 16, 0, 16)
    circle.Position = defaultState and UDim2.new(1, -18, 0.5, -8) or UDim2.new(0, 2, 0.5, -8)
    circle.BackgroundColor3 = Color3.new(1, 1, 1)
    circle.ZIndex = 8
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
    btn.ZIndex = 6
    Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 8)
    btn.MouseButton1Click:Connect(callback)
end

local function createSlider(parent, text, min, max, default, callback, step)
    step = step or 1
    local frame = Instance.new("Frame", parent)
    frame.Size = UDim2.new(1, -10, 0, 52)
    frame.BackgroundColor3 = Color3.fromRGB(28, 20, 24)
    frame.BackgroundTransparency = 0.25
    frame.ZIndex = 6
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
    lbl.ZIndex = 7
    local bar = Instance.new("Frame", frame)
    bar.Size = UDim2.new(1, -20, 0, 6)
    bar.Position = UDim2.new(0, 10, 0, 32)
    bar.BackgroundColor3 = Color3.fromRGB(60, 50, 55)
    bar.ZIndex = 7
    Instance.new("UICorner", bar).CornerRadius = UDim.new(1, 0)
    local fill = Instance.new("Frame", bar)
    fill.Size = UDim2.new((default - min) / (max - min), 0, 1, 0)
    fill.BackgroundColor3 = Color3.fromRGB(255, 50, 50)
    fill.ZIndex = 8
    Instance.new("UICorner", fill).CornerRadius = UDim.new(1, 0)
    local knob = Instance.new("Frame", bar)
    knob.Size = UDim2.new(0, 14, 0, 14)
    knob.Position = UDim2.new((default - min) / (max - min), -7, 0.5, -7)
    knob.BackgroundColor3 = Color3.new(1, 1, 1)
    knob.ZIndex = 9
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
    frame.ZIndex = 6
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
    lbl.ZIndex = 7
    local btn = Instance.new("TextButton", frame)
    btn.Size = UDim2.new(1, -20, 0, 26)
    btn.Position = UDim2.new(0, 10, 0, 32)
    btn.BackgroundColor3 = Color3.fromRGB(55, 35, 45)
    btn.Text = "Сменить режим"
    btn.TextColor3 = Color3.fromRGB(255, 255, 255)
    btn.Font = Enum.Font.GothamBold
    btn.TextSize = 12
    btn.ZIndex = 7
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

-- Настройки вкладок
createToggle(pageESP, "Player ESP", CONFIG.ESP_Players, function(s) CONFIG.ESP_Players = s end)
createToggle(pageESP, "Coin ESP", CONFIG.ESP_Coins, function(s) CONFIG.ESP_Coins = s end)
createToggle(pageESP, "Gun ESP", CONFIG.ESP_Guns, function(s) CONFIG.ESP_Guns = s end)
createToggle(pageESP, "Exsut Tags", CONFIG.ExsutTags, function(s) CONFIG.ExsutTags = s end)

createToggle(pageLocal, "Speed Hack", CONFIG.SpeedHack, function(s) CONFIG.SpeedHack = s end)
createToggle(pageLocal, "Infinite Jump", CONFIG.InfiniteJump, function(s) CONFIG.InfiniteJump = s end)
createToggle(pageLocal, "Fly + Noclip", CONFIG.Fly, function(s) CONFIG.Fly = s end)
createToggle(pageLocal, "Noclip", CONFIG.Noclip, function(s) CONFIG.Noclip = s end)
createToggle(pageLocal, "Big Hitbox", CONFIG.BigHitbox, function(s) CONFIG.BigHitbox = s end)

createToggle(pageAim, "Aimbot Murderer", CONFIG.AimbotMurderer, function(s) CONFIG.AimbotMurderer = s end)
createToggle(pageAim, "Aimbot Sheriff", CONFIG.AimbotSheriff, function(s) CONFIG.AimbotSheriff = s end)
createToggle(pageAim, "Auto Shoot (Sheriff)", CONFIG.AutoShoot, function(s) CONFIG.AutoShoot = s end)
createToggle(pageAim, "Kill Aura", CONFIG.KillAura, function(s) CONFIG.KillAura = s end)
createToggle(pageAim, "Gun Grabber", CONFIG.GunGrabber, function(s) CONFIG.GunGrabber = s end)
createToggle(pageAim, "Auto Equip Gun/Knife", CONFIG.AutoEquip, function(s) CONFIG.AutoEquip = s end)
createToggle(pageAim, "Proximity Knife", CONFIG.ProximityKnife, function(s) CONFIG.ProximityKnife = s end)
createToggle(pageAim, "FOV Circle", CONFIG.FOVEnabled, function(s) CONFIG.FOVEnabled = s end)
createSlider(pageAim, "FOV Size", 50, 500, CONFIG.FOVSize, function(v) CONFIG.FOVSize = v end, 10)

createToggle(pageMisc, "Auto Rejoin", CONFIG.AutoRejoin, function(s) CONFIG.AutoRejoin = s end)
createToggle(pageMisc, "FPS Boost", CONFIG.FPSBoost, function(s) CONFIG.FPSBoost = s; toggleFPSBoost(s) end)
createToggle(pageMisc, "Coin HUD", CONFIG.CoinHUD, function(s) CONFIG.CoinHUD = s end)
createToggle(pageMisc, "Anti-AFK", CONFIG.AntiAFK, function(s) CONFIG.AntiAFK = s end)
createToggle(pageMisc, "GodMode", CONFIG.GodMode, function(s) CONFIG.GodMode = s end)
createToggle(pageMisc, "Anti-Knockback", CONFIG.AutoKnockback, function(s) CONFIG.AutoKnockback = s end)
createToggle(pageMisc, "Show Timer", CONFIG.ShowTimer, function(s) CONFIG.ShowTimer = s end)
createToggle(pageMisc, "Sprint When Chased", CONFIG.SprintWhenChased, function(s) CONFIG.SprintWhenChased = s end)
createToggle(pageMisc, "Auto Save", CONFIG.AutoSave, function(s) CONFIG.AutoSave = s end)

autoFarmToggleRef = createToggle(pageFarm, "Auto Farm", CONFIG.AutoFarm, function(s) CONFIG.AutoFarm = s end)
createToggle(pageFarm, "Auto Switch (Bag 40 -> 0)", CONFIG.AutoFarmAutoSwitch, function(s) CONFIG.AutoFarmAutoSwitch = s end)
createModeSelector(pageFarm)

-- Удобная настройка скорости
local speedFrame = Instance.new("Frame", pageFarm)
speedFrame.Size = UDim2.new(1, -10, 0, 52)
speedFrame.BackgroundColor3 = Color3.fromRGB(28, 20, 24)
speedFrame.BackgroundTransparency = 0.25
speedFrame.ZIndex = 6
Instance.new("UICorner", speedFrame).CornerRadius = UDim.new(0, 8)

speedLabel = Instance.new("TextLabel", speedFrame)
speedLabel.Size = UDim2.new(1, -20, 0, 20)
speedLabel.Position = UDim2.new(0, 10, 0, 5)
speedLabel.BackgroundTransparency = 1
speedLabel.Text = "⚡ Скорость: " .. CONFIG.Speed
speedLabel.TextColor3 = Color3.fromRGB(230, 230, 230)
speedLabel.Font = Enum.Font.GothamBold
speedLabel.TextSize = 13
speedLabel.TextXAlignment = Enum.TextXAlignment.Left
speedLabel.ZIndex = 7

local minusBtn = Instance.new("TextButton", speedFrame)
minusBtn.Size = UDim2.new(0, 30, 0, 22)
minusBtn.Position = UDim2.new(1, -120, 0.5, -11)
minusBtn.BackgroundColor3 = Color3.fromRGB(60, 30, 40)
minusBtn.Text = "-5"
minusBtn.TextColor3 = Color3.new(1, 1, 1)
minusBtn.Font = Enum.Font.GothamBold
minusBtn.TextSize = 12
minusBtn.ZIndex = 7
Instance.new("UICorner", minusBtn).CornerRadius = UDim.new(0, 6)

local plusBtn = Instance.new("TextButton", speedFrame)
plusBtn.Size = UDim2.new(0, 30, 0, 22)
plusBtn.Position = UDim2.new(1, -85, 0.5, -11)
plusBtn.BackgroundColor3 = Color3.fromRGB(60, 30, 40)
plusBtn.Text = "+5"
plusBtn.TextColor3 = Color3.new(1, 1, 1)
plusBtn.Font = Enum.Font.GothamBold
plusBtn.TextSize = 12
plusBtn.ZIndex = 7
Instance.new("UICorner", plusBtn).CornerRadius = UDim.new(0, 6)

local bar = Instance.new("Frame", speedFrame)
bar.Size = UDim2.new(1, -20, 0, 6)
bar.Position = UDim2.new(0, 10, 0, 38)
bar.BackgroundColor3 = Color3.fromRGB(60, 50, 55)
bar.ZIndex = 7
Instance.new("UICorner", bar).CornerRadius = UDim.new(1, 0)

local fill = Instance.new("Frame", bar)
fill.Size = UDim2.new((CONFIG.Speed - 5) / 95, 0, 1, 0)
fill.BackgroundColor3 = Color3.fromRGB(255, 50, 50)
fill.ZIndex = 8
Instance.new("UICorner", fill).CornerRadius = UDim.new(1, 0)

local knob = Instance.new("Frame", bar)
knob.Size = UDim2.new(0, 14, 0, 14)
knob.Position = UDim2.new((CONFIG.Speed - 5) / 95, -7, 0.5, -7)
knob.BackgroundColor3 = Color3.new(1, 1, 1)
knob.ZIndex = 9
Instance.new("UICorner", knob).CornerRadius = UDim.new(1, 0)

local function setSpeed(val)
    val = math.clamp(math.floor(val / 5 + 0.5) * 5, 5, 100)
    CONFIG.Speed = val
    speedLabel.Text = "⚡ Скорость: " .. val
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

createToggle(pageFarm, "Auto Death (40)", CONFIG.AutoDeath, function(s) CONFIG.AutoDeath = s end)
createToggle(pageFarm, "Anti-Murderer", CONFIG.AntiMurderer, function(s) CONFIG.AntiMurderer = s end)

-- Калькулятор
local profitFrame = Instance.new("Frame", pageFarm)
profitFrame.Size = UDim2.new(1, -10, 0, 170)
profitFrame.BackgroundColor3 = Color3.fromRGB(28, 20, 24)
profitFrame.BackgroundTransparency = 0.25
profitFrame.ZIndex = 6
Instance.new("UICorner", profitFrame).CornerRadius = UDim.new(0, 8)

local profitTitle = Instance.new("TextLabel", profitFrame)
profitTitle.Size = UDim2.new(1, -20, 0, 20)
profitTitle.Position = UDim2.new(0, 10, 0, 5)
profitTitle.BackgroundTransparency = 1
profitTitle.Text = "📊 Калькулятор фарма (5–10 раундов)"
profitTitle.TextColor3 = Color3.fromRGB(255, 200, 50)
profitTitle.Font = Enum.Font.GothamBold
profitTitle.TextSize = 13
profitTitle.TextXAlignment = Enum.TextXAlignment.Left
profitTitle.ZIndex = 7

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
profitText.ZIndex = 7

local calcRoundsLabel = Instance.new("TextLabel", profitFrame)
calcRoundsLabel.Size = UDim2.new(1, -20, 0, 20)
calcRoundsLabel.Position = UDim2.new(0, 10, 0, 140)
calcRoundsLabel.BackgroundTransparency = 1
calcRoundsLabel.Text = "Раундов для расчёта: " .. CONFIG.CalcRounds
calcRoundsLabel.TextColor3 = Color3.fromRGB(200, 200, 200)
calcRoundsLabel.Font = Enum.Font.GothamBold
calcRoundsLabel.TextSize = 12
calcRoundsLabel.TextXAlignment = Enum.TextXAlignment.Left
calcRoundsLabel.ZIndex = 7

local calcSliderBar = Instance.new("Frame", profitFrame)
calcSliderBar.Size = UDim2.new(1, -20, 0, 6)
calcSliderBar.Position = UDim2.new(0, 10, 0, 160)
calcSliderBar.BackgroundColor3 = Color3.fromRGB(60, 50, 55)
calcSliderBar.ZIndex = 7
Instance.new("UICorner", calcSliderBar).CornerRadius = UDim.new(1, 0)

local calcFill = Instance.new("Frame", calcSliderBar)
calcFill.Size = UDim2.new((CONFIG.CalcRounds - 5) / 5, 0, 1, 0)
calcFill.BackgroundColor3 = Color3.fromRGB(255, 50, 50)
calcFill.ZIndex = 8
Instance.new("UICorner", calcFill).CornerRadius = UDim.new(1, 0)

local calcKnob = Instance.new("Frame", calcSliderBar)
calcKnob.Size = UDim2.new(0, 14, 0, 14)
calcKnob.Position = UDim2.new((CONFIG.CalcRounds - 5) / 5, -7, 0.5, -7)
calcKnob.BackgroundColor3 = Color3.new(1, 1, 1)
calcKnob.ZIndex = 9
Instance.new("UICorner", calcKnob).CornerRadius = UDim.new(1, 0)

local function updateProfitText()
    local rounds = CONFIG.CalcRounds
    local coinsTotal = CONFIG.CoinsPerRound * rounds
    local avgPerRound = CONFIG.CoinsPerRound
    local roundsFor1k = math.ceil(1000 / CONFIG.CoinsPerRound)
    local roundsFor5k = math.ceil(5000 / CONFIG.CoinsPerRound)
    local roundsFor10k = math.ceil(10000 / CONFIG.CoinsPerRound)
    profitText.Text = string.format(
        "🔄 Раундов: %d\n💰 Всего монет: %d\n📈 Среднее за раунд: %d\n\n🎯 До 1000: %d раундов\n🎯 До 5000: %d раундов\n🎯 До 10000: %d раундов",
        rounds, coinsTotal, avgPerRound, roundsFor1k, roundsFor5k, roundsFor10k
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
        calcRoundsLabel.Text = "Раундов для расчёта: " .. val
        calcFill.Size = UDim2.new(pct, 0, 1, 0)
        calcKnob.Position = UDim2.new(pct, -7, 0.5, -7)
        updateProfitText()
    end
end)

createSlider(pageFarm, "💰 Монет за раунд (лимит мешка)", 10, 100, CONFIG.CoinsPerRound, function(val)
    CONFIG.CoinsPerRound = val
    updateProfitText()
end, 5)

createButton(pageTeleport, "🌐 Server Hop (8+ players)", function()
    local servers = HttpService:JSONDecode(game:HttpGet("https://games.roblox.com/v1/games/" .. game.PlaceId .. "/servers/Public?sortOrder=Asc&limit=100"))
    local bestServer = nil
    for _, v in ipairs(servers.data) do
        if v.playing >= 8 and v.id ~= game.JobId then bestServer = v.id; break end
    end
    if bestServer then pcall(function() TeleportService:TeleportToPlaceInstance(game.PlaceId, bestServer, LP) end) else pcall(function() TeleportService:Teleport(game.PlaceId, LP) end) end
end)

createButton(pageTeleport, "🔄 Rejoin (текущий)", function()
    pcall(function() TeleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, LP) end)
end)

createButton(pageTeleport, "🔍 Найти пустой сервер (1-2 игрока)", function()
    local success, servers = pcall(function()
        return HttpService:JSONDecode(game:HttpGet("https://games.roblox.com/v1/games/" .. game.PlaceId .. "/servers/Public?sortOrder=Asc&limit=100&excludeFullGames=true"))
    end)
    if not success or not servers or not servers.data then
        game:GetService("StarterGui"):SetCore("SendNotification", {Title = "❌ Ошибка", Text = "Не удалось получить список серверов", Duration = 5})
        return
    end
    local foundServer = nil
    for _, v in ipairs(servers.data) do
        if v.playing >= 1 and v.playing <= 2 and v.id ~= game.JobId then foundServer = v.id; break end
    end
    if foundServer then
        game:GetService("StarterGui"):SetCore("SendNotification", {Title = "✅ Сервер найден", Text = "Переход на сервер...", Duration = 5})
        pcall(function() TeleportService:TeleportToPlaceInstance(game.PlaceId, foundServer, LP) end)
    else
        game:GetService("StarterGui"):SetCore("SendNotification", {Title = "❌ Не найдено", Text = "Серверов с 1-2 игроками не найдено.", Duration = 5})
    end
end)

-- Курсоры
local CURSOR_LIST = {
    {Name = "Red Dot", ID = "rbxassetid://412284862"},
    {Name = "Pentagram", ID = "rbxassetid://51838212"},
    {Name = "Small Scope", ID = "rbxassetid://1827745860"},
    {Name = "Big Scope", ID = "rbxassetid://2555584348"},
    {Name = "Diamond", ID = "rbxassetid://61210994"},
    {Name = "Sun-like", ID = "rbxassetid://2747009680"},
    {Name = "Landscape", ID = "rbxassetid://42341278"},
    {Name = "Red Round", ID = "rbxassetid://1012273002"},
    {Name = "Turtle", ID = "rbxassetid://7590894535"},
    {Name = "Medium Round", ID = "rbxassetid://1478500977"},
    {Name = "Shoot Guy", ID = "rbxassetid://8680062686"},
    {Name = "Funny Frog", ID = "rbxassetid://10763952275"},
    {Name = "Hello Kitty", ID = "rbxassetid://10973237327"},
    {Name = "Pink Bear", ID = "rbxassetid://11150110589"},
    {Name = "Hello Kitty 2", ID = "rbxassetid://11710308636"},
    {Name = "Hello Kitty 3", ID = "rbxassetid://11716290197"},
    {Name = "Star", ID = "rbxassetid://11716557686"},
    {Name = "Star 2", ID = "rbxassetid://11716560177"},
    {Name = "Donut", ID = "rbxassetid://11717093063"},
    {Name = "Hello Kitty 4", ID = "rbxassetid://11717813996"},
    {Name = "Heart", ID = "rbxassetid://11722368307"},
    {Name = "Heart 2", ID = "rbxassetid://11722865980"},
    {Name = "Eye", ID = "rbxassetid://12534101433"},
    {Name = "Sonic", ID = "rbxassetid://12233185690"},
    {Name = "Eye 2", ID = "rbxassetid://12232793816"},
    {Name = "Snowflake", ID = "rbxassetid://11780968239"},
    {Name = "Koopa", ID = "rbxassetid://4876554"},
    {Name = "Sketch", ID = "rbxassetid://1143727"},
    {Name = "Slipknot", ID = "rbxassetid://9967264"},
    {Name = "White Square", ID = "rbxassetid://9967234"},
    {Name = "Star Wars", ID = "rbxassetid://5462831"},
    {Name = "Hairdryer", ID = "rbxassetid://12356743"},
    {Name = "Triskelion", ID = "rbxassetid://7643532"},
    {Name = "Hand", ID = "rbxassetid://63627885"},
}

local function applyCursor(id)
    currentCursorID = id or ""
    if currentCursorID == "" then
        UIS.MouseIconEnabled = true
        UIS.MouseIcon = ""
    else
        UIS.MouseIcon = currentCursorID
        UIS.MouseIconEnabled = true
    end
end

createButton(pageCursors, "Сбросить курсор (стандартный)", function()
    applyCursor("")
end)

local cursorGrid = Instance.new("Frame", pageCursors)
cursorGrid.Size = UDim2.new(1, -10, 0, 520)
cursorGrid.BackgroundTransparency = 1
cursorGrid.ZIndex = 6
local gridLayout = Instance.new("UIGridLayout", cursorGrid)
gridLayout.CellSize = UDim2.new(0, 78, 0, 86)
gridLayout.CellPadding = UDim2.new(0, 8, 0, 8)
gridLayout.SortOrder = Enum.SortOrder.LayoutOrder

for _, c in ipairs(CURSOR_LIST) do
    local btn = Instance.new("TextButton")
    btn.BackgroundColor3 = Color3.fromRGB(35, 25, 30)
    btn.Text = ""
    btn.ZIndex = 7
    Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 8)
    local img = Instance.new("ImageLabel", btn)
    img.Size = UDim2.new(0, 52, 0, 52)
    img.Position = UDim2.new(0.5, -26, 0, 5)
    img.BackgroundTransparency = 1
    img.Image = c.ID
    img.ScaleType = Enum.ScaleType.Fit
    img.ZIndex = 8
    local lbl = Instance.new("TextLabel", btn)
    lbl.Size = UDim2.new(1, 0, 0, 18)
    lbl.Position = UDim2.new(0, 0, 1, -20)
    lbl.BackgroundTransparency = 1
    lbl.Text = c.Name
    lbl.TextColor3 = Color3.fromRGB(220, 220, 220)
    lbl.Font = Enum.Font.Gotham
    lbl.TextSize = 10
    lbl.ZIndex = 8
    btn.MouseButton1Click:Connect(function()
        applyCursor(c.ID)
    end)
end

task.spawn(function()
    while true do
        task.wait(0.5)
        if currentCursorID ~= "" then
            if UIS.MouseIcon ~= currentCursorID or not UIS.MouseIconEnabled then
                UIS.MouseIcon = currentCursorID
                UIS.MouseIconEnabled = true
            end
        end
    end
end)

-- Профиль (БЕЗ ЧЁРНОЙ ПОЛОСЫ, С СУГРОБАМИ)
local profilePanel = Instance.new("Frame", main)
profilePanel.Size = UDim2.new(1, -20, 0, 70)
profilePanel.Position = UDim2.new(0.5, -main.Size.X.Offset / 2, 1, -76)
profilePanel.BackgroundColor3 = Color3.fromRGB(15, 10, 14)
profilePanel.BackgroundTransparency = 0.35
profilePanel.ZIndex = 5
profilePanel.Parent = main
Instance.new("UICorner", profilePanel).CornerRadius = UDim.new(0, 14)
Instance.new("UIStroke", profilePanel).Color = Color3.fromRGB(255, 50, 50)

local snowBank2 = Instance.new("Frame", profilePanel)
snowBank2.Size = UDim2.new(1, 0, 0, 8)
snowBank2.Position = UDim2.new(0, 0, 0, -4)
snowBank2.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
snowBank2.BackgroundTransparency = 0.2
snowBank2.ZIndex = 6
snowBank2.Parent = profilePanel
Instance.new("UICorner", snowBank2).CornerRadius = UDim.new(1, 0)

local avatarFrame = Instance.new("Frame", profilePanel)
avatarFrame.Size = UDim2.new(0, 48, 0, 48)
avatarFrame.Position = UDim2.new(0, 12, 0.5, -24)
avatarFrame.BackgroundColor3 = Color3.fromRGB(30, 20, 25)
avatarFrame.ZIndex = 7
avatarFrame.Parent = profilePanel
Instance.new("UICorner", avatarFrame).CornerRadius = UDim.new(1, 0)
Instance.new("UIStroke", avatarFrame).Color = Color3.fromRGB(255, 50, 50)

local avatarImg = Instance.new("ImageLabel", avatarFrame)
avatarImg.Size = UDim2.new(1, -6, 1, -6)
avatarImg.Position = UDim2.new(0, 3, 0, 3)
avatarImg.BackgroundTransparency = 1
avatarImg.ZIndex = 8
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
nameLabel.ZIndex = 7
nameLabel.Parent = profilePanel

local statusLabel = Instance.new("TextLabel", profilePanel)
statusLabel.Size = UDim2.new(1, -160, 0, 16)
statusLabel.Position = UDim2.new(0, 70, 0, 34)
statusLabel.BackgroundTransparency = 1
statusLabel.Text = "● ONLINE"
statusLabel.TextColor3 = Color3.fromRGB(0, 255, 128)
statusLabel.Font = Enum.Font.Gotham
statusLabel.TextSize = 12
statusLabel.TextXAlignment = Enum.TextXAlignment.Left
statusLabel.ZIndex = 7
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
tgLabel.ZIndex = 7
tgLabel.Parent = profilePanel
tgLabel.MouseButton1Click:Connect(function()
    pcall(function() setclipboard("@ExsutClub") end)
end)

LP:GetPropertyChangedSignal("DisplayName"):Connect(function()
    nameLabel.Text = LP.DisplayName .. " (@" .. LP.Name .. ")"
end)

-- Режим снега в настройках
createToggle(pageSettings, "❄ Снег на карте (Snow)", CONFIG.SnowOnMap, function(s) CONFIG.SnowOnMap = s end)
createToggle(pageSettings, "❄ Снег на панели (Panel Snow)", CONFIG.SnowOnPanel, function(s) CONFIG.SnowOnPanel = s end)

pages["ESP"].Visible = true
print("✅ ExsutClub V83 NEW YEAR загружен! Фон Санта 1122334455, сугробы, гирлянда, снег, FOV исправлен, Anti-Murderer 35 стадов.")
