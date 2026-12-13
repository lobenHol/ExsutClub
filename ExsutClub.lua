--====================================================================
--  ExsutClub | Script (V79 ULTRA UI FIX)
--  Пофикшен клик по кнопке открытия, интерфейс поднят на верхний слой
--====================================================================
if _G.ExsutClubLoaded then return end
_G.ExsutClubLoaded = true

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TeleportService = game:GetService("TeleportService")
local Lighting = game:GetService("Lighting")
local HttpService = game:GetService("HttpService")

local LocalPlayer = Players.LocalPlayer

local CONFIG = {
    AutoFarm = false,
    FarmMode = "Classic",
    Speed = 50,
    AutoDeath = true,
    AutoDeathBagLimit = 40,
    SafeDistanceFromMurder = 25,
    LevelFarmKillRange = 25,
    AutoPickup = false,
    Noclip = true,
    Fly = false,
    SpeedHack = false,
    InfiniteJump = false,
    AntiFling = true,
    AntiAFK = true,
    SilentAim = false,
    AimbotMurderer = false,
    AimbotSheriff = false,
    AutoShoot = false,
    Tracers = false,
    KillAura = false,
    GunGrabber = false,
    BigHitbox = false,
    GodMode = false,
    ESP_Players = true,
    ESP_Coins = true,
    ESP_Guns = true,
    CoinHUD = true,
    FPSBoost = false,
    AutoRejoin = false,
    AntiMurderer = true,
}

local collected = {}
local highlights = {}
local coinHighlights = {}
local roleCache = {}
local originalSizes = {}
local currentTarget = nil
local antiMurdererCooldown = 0
local lastCoinScan = 0
local coinCache = {}
local levelFarmActive = false
local hudLabel = nil
local manualVel = nil
local flyVel = nil
local tracerFolder = nil

local function stopFarmMovement()
    if flyVel then flyVel:Destroy(); flyVel = nil end
end

local function cleanHighlights(tbl)
    for obj, hl in pairs(tbl) do
        if not obj or not obj.Parent then
            if hl and hl.Parent then hl:Destroy() end
            tbl[obj] = nil
        end
    end
end

local function isInLobby()
    local gui = LocalPlayer:FindFirstChild("PlayerGui")
    if not gui then return true end
    for _, v in ipairs(gui:GetDescendants()) do
        if v:IsA("TextLabel") and (v.Text:find("Игра начинается") or v.Text:find("Waiting for your turn") or v.Text:find("WAITING FOR YOUR TURN")) then
            return true
        end
    end
    return false
end

local function refreshCoinCache()
    local now = tick()
    if now - lastCoinScan < 0.4 then return end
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

local function getBagCoinCount()
    local pgui = LocalPlayer:FindFirstChild("PlayerGui")
    if not pgui then return 0 end
    local mainGui = pgui:FindFirstChild("MainGUI")
    if not mainGui then return 0 end
    local gameGui = mainGui:FindFirstChild("Game")
    if not gameGui then return 0 end
    local coinBags = gameGui:FindFirstChild("CoinBags")
    if not coinBags then return 0 end
    local container = coinBags:FindFirstChild("Container")
    if not container then return 0 end
    local coin = container:FindFirstChild("Coin")
    if not coin then return 0 end
    local currencyFrame = coin:FindFirstChild("CurrencyFrame")
    if not currencyFrame then return 0 end
    local icon = currencyFrame:FindFirstChild("Icon")
    if not icon then return 0 end
    local coinsLabel = icon:FindFirstChild("Coins")
    if not coinsLabel then return 0 end
    return tonumber(coinsLabel.Text) or 0
end

local function createTracer(startPos, endPos)
    if not CONFIG.Tracers then return end
    if not tracerFolder then
        tracerFolder = Instance.new("Folder")
        tracerFolder.Name = "ExsutTracers"
        tracerFolder.Parent = workspace
    end
    local part = Instance.new("Part")
    part.Anchored = true
    part.CanCollide = false
    part.Material = Enum.Material.Neon
    part.Color = Color3.fromRGB(255, 50, 50)
    part.Transparency = 0.2
    local distance = (startPos - endPos).Magnitude
    part.Size = Vector3.new(0.1, 0.1, distance)
    part.CFrame = CFrame.lookAt(startPos, endPos) * CFrame.new(0, 0, -distance / 2)
    part.Parent = tracerFolder
    task.delay(0.4, function() if part then part:Destroy() end end)
end

LocalPlayer.CharacterAdded:Connect(function(char)
    stopFarmMovement()
    if manualVel then manualVel:Destroy(); manualVel = nil end
    currentTarget = nil; collected = {}; roleCache = {}; antiMurdererCooldown = 0; levelFarmActive = false
    char:WaitForChild("HumanoidRootPart", 5)
end)

-- HUD
task.spawn(function()
    while task.wait(0.5) do
        if CONFIG.CoinHUD then
            if not hudLabel or not hudLabel.Parent then
                local pgui = LocalPlayer:FindFirstChild("PlayerGui")
                if pgui then
                    local hudGui = pgui:FindFirstChild("ExsutHUD") or Instance.new("ScreenGui")
                    hudGui.Name = "ExsutHUD"; hudGui.ResetOnSpawn = false; hudGui.DisplayOrder = 999; hudGui.Parent = pgui
                    hudLabel = Instance.new("TextLabel")
                    hudLabel.Size = UDim2.new(0, 150, 0, 40)
                    hudLabel.Position = UDim2.new(1, -160, 0, 10)
                    hudLabel.BackgroundColor3 = Color3.fromRGB(15, 15, 25)
                    hudLabel.BackgroundTransparency = 0.2
                    hudLabel.TextColor3 = Color3.fromRGB(255, 215, 0)
                    hudLabel.Font = Enum.Font.GothamBold
                    hudLabel.TextSize = 18
                    hudLabel.Parent = hudGui
                    Instance.new("UICorner", hudLabel).CornerRadius = UDim.new(0, 8)
                    Instance.new("UIStroke", hudLabel).Color = Color3.fromRGB(255, 215, 0)
                end
            end
            if hudLabel then
                hudLabel.Text = "💰 " .. getBagCoinCount() .. " / " .. CONFIG.AutoDeathBagLimit
            end
        end
    end
end)

-- Auto Features
task.spawn(function()
    while task.wait(0.1) do
        if CONFIG.AutoPickup then
            local char = LocalPlayer.Character
            local hrp = char and char:FindFirstChild("HumanoidRootPart")
            if hrp and detectRole(LocalPlayer) == "Innocent" then 
                for _, obj in ipairs(workspace:GetDescendants()) do
                    if obj:IsA("Tool") and (obj.Name:lower():find("gun") or obj.Name:lower():find("revolver")) then
                        if obj:FindFirstChild("Handle") and not obj:IsDescendantOf(char) then
                            if (obj.Handle.Position - hrp.Position).Magnitude < 30 then pcall(function() obj.Parent = char end) end
                        end
                    end
                end
            end
        end
    end
end)

RunService.Heartbeat:Connect(function()
    if CONFIG.AntiFling then
        local hrp = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
        if hrp and (hrp.Velocity.Magnitude > 150 or hrp.RotVelocity.Magnitude > 50) then
            hrp.Velocity = Vector3.new(0, hrp.Velocity.Y, 0)
            hrp.RotVelocity = Vector3.new(0, 0, 0)
        end
    end
end)

-- ESP
task.spawn(function()
    while task.wait(0.5) do
        if CONFIG.ESP_Players or CONFIG.ESP_Guns or CONFIG.ESP_Coins then
            for _, plr in ipairs(Players:GetPlayers()) do
                if plr ~= LocalPlayer and plr.Character then
                    local role = detectRole(plr)
                    local show, color = false, Color3.fromRGB(255, 255, 255)
                    if CONFIG.ESP_Players and (role == "Murderer" or role == "Sheriff") then
                        show = true
                        color = (role == "Murderer") and Color3.fromRGB(255, 0, 0) or Color3.fromRGB(0, 170, 255)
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
                end
            end
            cleanHighlights(highlights)
            if CONFIG.ESP_Coins then
                refreshCoinCache()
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
    end
end)

-- Aim / Silent Aim
local function getClosestTarget()
    local myHrp = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
    if not myHrp then return nil end
    local target, dist = nil, math.huge
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LocalPlayer and plr.Character then
            local role = detectRole(plr)
            local isTarget = (role == "Sheriff" and CONFIG.AimbotSheriff) or (role == "Murderer" and CONFIG.AimbotMurderer)
            if isTarget then
                local hrp = plr.Character:FindFirstChild("HumanoidRootPart")
                if hrp then
                    local d = (hrp.Position - myHrp.Position).Magnitude
                    if d < dist and d < 500 then dist = d; target = hrp end
                end
            end
        end
    end
    return target
end

RunService.RenderStepped:Connect(function()
    if not CONFIG.SilentAim and not CONFIG.AimbotMurderer and not CONFIG.AimbotSheriff then return end
    local target = getClosestTarget()
    if target and (CONFIG.SilentAim or UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton2)) then
        workspace.CurrentCamera.CFrame = CFrame.new(workspace.CurrentCamera.CFrame.Position, target.Position)
        if CONFIG.Tracers and UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton1) then
            local myHrp = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
            if myHrp then createTracer(myHrp.Position, target.Position) end
        end
    end
end)

-- Movement
UserInputService.JumpRequest:Connect(function()
    if CONFIG.InfiniteJump then
        local hum = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
        if hum then hum:ChangeState(Enum.HumanoidStateType.Jumping) end
    end
end)

RunService.Stepped:Connect(function()
    if LocalPlayer.Character then
        if CONFIG.Noclip or CONFIG.AutoFarm or CONFIG.Fly then
            for _, p in ipairs(LocalPlayer.Character:GetDescendants()) do
                if p:IsA("BasePart") then p.CanCollide = false end
            end
        end
        if CONFIG.SpeedHack then
            local hum = LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
            if hum then hum.WalkSpeed = 50 end
        end
    end
end)

RunService.RenderStepped:Connect(function()
    if CONFIG.Fly and not CONFIG.AutoFarm then
        local hrp = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
        if hrp then
            if not manualVel then
                manualVel = Instance.new("BodyVelocity")
                manualVel.MaxForce = Vector3.new(math.huge, math.huge, math.huge)
                manualVel.Parent = hrp
            end
            local camera = workspace.CurrentCamera
            local dir = Vector3.new()
            if UserInputService:IsKeyDown(Enum.KeyCode.W) then dir = dir + camera.CFrame.LookVector end
            if UserInputService:IsKeyDown(Enum.KeyCode.S) then dir = dir - camera.CFrame.LookVector end
            if UserInputService:IsKeyDown(Enum.KeyCode.A) then dir = dir - camera.CFrame.RightVector end
            if UserInputService:IsKeyDown(Enum.KeyCode.D) then dir = dir + camera.CFrame.RightVector end
            if UserInputService:IsKeyDown(Enum.KeyCode.Space) then dir = dir + Vector3.new(0,1,0) end
            if UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) then dir = dir - Vector3.new(0,1,0) end
            manualVel.Velocity = dir.Magnitude > 0 and dir.Unit * CONFIG.Speed or Vector3.new(0,0,0)
        end
    end
end)

-- Auto Farm
task.spawn(function()
    while true do
        if CONFIG.AutoFarm then
            if isInLobby() then stopFarmMovement(); currentTarget = nil; task.wait(0.5); continue end
            refreshCoinCache()
            if #coinCache == 0 then stopFarmMovement(); task.wait(0.3); continue end
            
            local hrp = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
            if not hrp then stopFarmMovement(); task.wait(0.2); continue end

            local murderers = {}
            for _, plr in ipairs(Players:GetPlayers()) do
                if plr ~= LocalPlayer and plr.Character and detectRole(plr) == "Murderer" then
                    local mhrp = plr.Character:FindFirstChild("HumanoidRootPart")
                    if mhrp then table.insert(murderers, mhrp.Position) end
                end
            end

            local best, bestDist = nil, math.huge
            for _, c in ipairs(coinCache) do
                if c.Parent and not collected[c] then
                    local d = (c.Position - hrp.Position).Magnitude
                    local tooClose = false
                    if CONFIG.FarmMode == "Safe" then
                        for _, mpos in ipairs(murderers) do 
                            if (c.Position - mpos).Magnitude < CONFIG.SafeDistanceFromMurder then tooClose = true; break end 
                        end
                    end
                    if not tooClose and d < bestDist then bestDist = d; best = c end
                end
            end
            currentTarget = best

            if currentTarget then
                local dist = (currentTarget.Position - hrp.Position).Magnitude
                if dist < 4 then
                    stopFarmMovement()
                    collected[currentTarget] = true; currentTarget = nil; task.wait(0.05)
                else
                    local dir = Vector3.new(currentTarget.Position.X - hrp.Position.X, 0, currentTarget.Position.Z - hrp.Position.Z).Unit
                    if not flyVel then
                        flyVel = Instance.new("BodyVelocity")
                        flyVel.MaxForce = Vector3.new(10000, 0, 10000)
                        flyVel.Parent = hrp
                    end
                    flyVel.Velocity = dir * CONFIG.Speed
                    task.wait(0.04)
                end
            else
                stopFarmMovement(); task.wait(0.15)
            end
        else
            stopFarmMovement(); task.wait(0.5)
        end
    end
end)

-- Auto Death & AFK
task.spawn(function()
    while task.wait(1) do
        if CONFIG.AutoDeath and CONFIG.AutoFarm and not isInLobby() then
            local char = LocalPlayer.Character
            if char and getBagCoinCount() >= CONFIG.AutoDeathBagLimit then
                local hum = char:FindFirstChildOfClass("Humanoid")
                if hum then hum.Health = 0; task.wait(3); collected = {} end
            end
        end
    end
end)

task.spawn(function()
    while task.wait(15) do
        if CONFIG.AntiAFK then
            local char = LocalPlayer.Character
            if char then
                local hum = char:FindFirstChildOfClass("Humanoid")
                if hum then hum:Move(Vector3.new(math.random(-1,1), 0, math.random(-1,1)), Vector3.new(0,0,0)); hum.Jump = true end
                local camera = workspace.CurrentCamera
                if camera then camera.CFrame = camera.CFrame * CFrame.Angles(0, math.rad(1), 0) end
            end
        end
    end
end)

RunService.Heartbeat:Connect(function()
    if not CONFIG.AntiMurderer or CONFIG.AutoFarm then return end
    local now = tick()
    if now - antiMurdererCooldown < 0.4 or detectRole(LocalPlayer) ~= "Innocent" then return end
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LocalPlayer and plr.Character and detectRole(plr) == "Murderer" then
            local myHrp = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
            local murderHrp = plr.Character:FindFirstChild("HumanoidRootPart")
            if myHrp and murderHrp and (myHrp.Position - murderHrp.Position).Magnitude < 15 then
                antiMurdererCooldown = now
                myHrp.CFrame = myHrp.CFrame + (myHrp.Position - murderHrp.Position).Unit * 8
                currentTarget = nil; stopFarmMovement()
            end
        end
    end
end)

--====================================================================
-- ИНТЕРФЕЙС (ИСПРАВЛЕННЫЙ UI)
--====================================================================
local gui = Instance.new("ScreenGui")
gui.Name = "ExsutClubUI"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.DisplayOrder = 999 -- ПОДНИМАЕМ ИНТЕРФЕЙС НА САМЫЙ ВЕРХ (ПОВЕРХ ИГРЫ)
gui.Parent = LocalPlayer:WaitForChild("PlayerGui")

-- КНОПКА ОТКРЫТИЯ (ВВЕРХУ ПО ЦЕНТРУ)
local openBtn = Instance.new("TextButton")
openBtn.Size = UDim2.new(0, 50, 0, 50)
openBtn.Position = UDim2.new(0.5, -25, 0, 70)
openBtn.BackgroundColor3 = Color3.fromRGB(20, 20, 30)
openBtn.Text = "❄"
openBtn.TextColor3 = Color3.fromRGB(255, 50, 50)
openBtn.Font = Enum.Font.GothamBlack
openBtn.TextSize = 24
openBtn.Visible = true 
openBtn.Active = true
openBtn.ZIndex = 100
openBtn.Parent = gui
Instance.new("UICorner", openBtn).CornerRadius = UDim.new(1, 0)
Instance.new("UIStroke", openBtn).Color = Color3.fromRGB(255, 50, 50)

-- ОСНОВНОЕ ОКНО
local main = Instance.new("Frame")
main.Size = UDim2.new(0, 600, 0, 480)
main.Position = UDim2.new(0.5, -300, 0.5, -240)
main.BackgroundColor3 = Color3.fromRGB(18, 15, 22)
main.BackgroundTransparency = 0.1
main.Active = true
main.Draggable = true
main.ClipsDescendants = true
main.Visible = false
main.ZIndex = 99
main.Parent = gui
Instance.new("UICorner", main).CornerRadius = UDim.new(0, 15)
local mainStroke = Instance.new("UIStroke", main)
mainStroke.Color = Color3.fromRGB(255, 50, 50)

-- ФОН
local bgImage = Instance.new("ImageLabel")
bgImage.Size = UDim2.new(1, 0, 1, 0)
bgImage.BackgroundTransparency = 1
bgImage.Image = "rbxassetid://137540618822053"
bgImage.ImageTransparency = 0.8
bgImage.ScaleType = Enum.ScaleType.Crop
bgImage.ZIndex = 100
bgImage.Parent = main
Instance.new("UICorner", bgImage).CornerRadius = UDim.new(0, 15)

-- ВЕРХНЯЯ ПАНЕЛЬ
local topBar = Instance.new("Frame")
topBar.Size = UDim2.new(1, 0, 0, 40)
topBar.BackgroundColor3 = Color3.fromRGB(25, 20, 30)
topBar.BackgroundTransparency = 0.3
topBar.ZIndex = 101
topBar.Parent = main
Instance.new("UICorner", topBar).CornerRadius = UDim.new(0, 15)

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, -100, 1, 0)
title.BackgroundTransparency = 1
title.Text = "❄ ExsutClub | Script"
title.TextColor3 = Color3.fromRGB(255, 255, 255)
title.Font = Enum.Font.GothamBold
title.TextSize = 16
title.TextXAlignment = Enum.TextXAlignment.Left
title.Position = UDim2.new(0, 15, 0, 0)
title.ZIndex = 102
title.Parent = topBar

local closeBtn = Instance.new("TextButton")
closeBtn.Size = UDim2.new(0, 30, 0, 30)
closeBtn.Position = UDim2.new(1, -40, 0, 5)
closeBtn.BackgroundColor3 = Color3.fromRGB(255, 50, 50)
closeBtn.Text = "✕"
closeBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
closeBtn.Font = Enum.Font.GothamBold
closeBtn.TextSize = 16
closeBtn.ZIndex = 102
closeBtn.Parent = topBar
Instance.new("UICorner", closeBtn).CornerRadius = UDim.new(0, 6)

-- САЙДБАР
local sidebar = Instance.new("Frame")
sidebar.Size = UDim2.new(0, 130, 1, -100)
sidebar.Position = UDim2.new(0, 0, 0, 40)
sidebar.BackgroundColor3 = Color3.fromRGB(22, 18, 26)
sidebar.BackgroundTransparency = 0.3
sidebar.ZIndex = 101
sidebar.Parent = main
Instance.new("UICorner", sidebar).CornerRadius = UDim.new(0, 10)
local sidebarLayout = Instance.new("UIListLayout", sidebar)
sidebarLayout.Padding = UDim.new(0, 5)
sidebarLayout.SortOrder = Enum.SortOrder.LayoutOrder
sidebarLayout.ZIndex = 102
Instance.new("UIPadding", sidebar).PaddingTop = UDim.new(0, 10)
Instance.new("UIPadding", sidebar).PaddingLeft = UDim.new(0, 5)
Instance.new("UIPadding", sidebar).PaddingRight = UDim.new(0, 5)

-- КОНТЕНТ
local content = Instance.new("Frame")
content.Size = UDim2.new(1, -140, 1, -100)
content.Position = UDim2.new(0, 130, 0, 40)
content.BackgroundTransparency = 1
content.ZIndex = 101
content.Parent = main
Instance.new("UIPadding", content).PaddingLeft = UDim.new(0, 10)
Instance.new("UIPadding", content).PaddingTop = UDim.new(0, 5)

-- ПЛАШКА TELEGRAM
local bottomFrame = Instance.new("Frame", main)
bottomFrame.Size = UDim2.new(1, 0, 0, 55)
bottomFrame.Position = UDim2.new(0, 0, 1, -55)
bottomFrame.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
bottomFrame.BackgroundTransparency = 0.4
bottomFrame.ZIndex = 101
Instance.new("UICorner", bottomFrame).CornerRadius = UDim.new(0, 15)

local tgText = Instance.new("TextLabel", bottomFrame)
tgText.Size = UDim2.new(1, -20, 1, 0)
tgText.Position = UDim2.new(0, 10, 0, 0)
tgText.BackgroundTransparency = 1
tgText.Text = "📱 Telegram: @ExsutClub"
tgText.TextColor3 = Color3.fromRGB(0, 170, 255)
tgText.Font = Enum.Font.GothamBold
tgText.TextSize = 14
tgText.TextXAlignment = Enum.TextXAlignment.Left
tgText.ZIndex = 102
tgText.MouseButton1Click:Connect(function() pcall(function() setclipboard("@ExsutClub") end) end)

-- СИСТЕМА ВКЛАДОК
local pages = {}
local currentPage = "Farm"

local function createTab(name, icon, pageName, order)
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(1, 0, 0, 35)
    btn.LayoutOrder = order
    btn.BackgroundColor3 = (pageName == currentPage) and Color3.fromRGB(50, 30, 40) or Color3.fromRGB(30, 25, 35)
    btn.Text = icon .. " " .. name
    btn.TextColor3 = Color3.fromRGB(200, 200, 200)
    btn.Font = Enum.Font.GothamBold
    btn.TextSize = 12
    btn.TextXAlignment = Enum.TextXAlignment.Left
    btn.ZIndex = 102
    btn.Parent = sidebar
    Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 6)
    Instance.new("UIPadding", btn).PaddingLeft = UDim.new(0, 10)
    
    btn.MouseButton1Click:Connect(function()
        currentPage = pageName
        for _, v in ipairs(sidebar:GetChildren()) do
            if v:IsA("TextButton") then
                v.BackgroundColor3 = v.Text:find(pageName) and Color3.fromRGB(50, 30, 40) or Color3.fromRGB(30, 25, 35)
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
    frame.ScrollBarThickness = 2
    frame.ZIndex = 102
    frame.Parent = content
    local layout = Instance.new("UIListLayout", frame)
    layout.Padding = UDim.new(0, 6)
    layout.SortOrder = Enum.SortOrder.LayoutOrder
    layout.ZIndex = 103
    pages[name] = frame
    return frame
end

local pageFarm = createPage("Farm")
local pageAim = createPage("Aim")
local pageLocal = createPage("Local")
local pageESP = createPage("ESP")
local pageMisc = createPage("Misc")

createTab("Farm", "💰", "Farm", 1)
createTab("Aim", "🎯", "Aim", 2)
createTab("Local", "🏃", "Local", 3)
createTab("ESP", "👁", "ESP", 4)
createTab("Misc", "⚙", "Misc", 5)

local uiOrderCounter = 0

local function createToggle(parent, text, defaultState, callback)
    uiOrderCounter = uiOrderCounter + 1
    local frame = Instance.new("Frame", parent)
    frame.Size = UDim2.new(1, -10, 0, 35)
    frame.BackgroundColor3 = Color3.fromRGB(30, 25, 35)
    frame.BackgroundTransparency = 0.3
    frame.LayoutOrder = uiOrderCounter
    frame.ZIndex = 103
    Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 6)
    
    local lbl = Instance.new("TextLabel", frame)
    lbl.Size = UDim2.new(1, -70, 1, 0)
    lbl.BackgroundTransparency = 1
    lbl.Text = text
    lbl.TextColor3 = Color3.fromRGB(220, 220, 220)
    lbl.Font = Enum.Font.Gotham
    lbl.TextSize = 13
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.Position = UDim2.new(0, 10, 0, 0)
    lbl.ZIndex = 104
    
    local btn = Instance.new("TextButton", frame)
    btn.Size = UDim2.new(0, 40, 0, 20)
    btn.Position = UDim2.new(1, -50, 0.5, -10)
    btn.BackgroundColor3 = defaultState and Color3.fromRGB(255, 50, 50) or Color3.fromRGB(60, 60, 60)
    btn.Text = ""
    btn.ZIndex = 104
    btn.Parent = frame
    Instance.new("UICorner", btn).CornerRadius = UDim.new(1, 0)
    
    local circle = Instance.new("Frame", btn)
    circle.Size = UDim2.new(0, 16, 0, 16)
    circle.Position = defaultState and UDim2.new(1, -18, 0.5, -8) or UDim2.new(0, 2, 0.5, -8)
    circle.BackgroundColor3 = Color3.new(1,1,1)
    circle.ZIndex = 105
    Instance.new("UICorner", circle).CornerRadius = UDim.new(1, 0)
    
    btn.MouseButton1Click:Connect(function()
        defaultState = not defaultState
        btn.BackgroundColor3 = defaultState and Color3.fromRGB(255, 50, 50) or Color3.fromRGB(60, 60, 60)
        circle.Position = defaultState and UDim2.new(1, -18, 0.5, -8) or UDim2.new(0, 2, 0.5, -8)
        callback(defaultState)
    end)
end

local function createButton(parent, text, callback)
    uiOrderCounter = uiOrderCounter + 1
    local btn = Instance.new("TextButton", parent)
    btn.Size = UDim2.new(1, -10, 0, 35)
    btn.BackgroundColor3 = Color3.fromRGB(40, 30, 45)
    btn.Text = text
    btn.TextColor3 = Color3.fromRGB(255, 255, 255)
    btn.Font = Enum.Font.GothamBold
    btn.TextSize = 13
    btn.LayoutOrder = uiOrderCounter
    btn.ZIndex = 103
    Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 6)
    btn.MouseButton1Click:Connect(callback)
end

local function createSlider(parent, text, min, max, default, callback)
    uiOrderCounter = uiOrderCounter + 1
    local frame = Instance.new("Frame", parent)
    frame.Size = UDim2.new(1, -10, 0, 50)
    frame.BackgroundColor3 = Color3.fromRGB(30, 25, 35)
    frame.BackgroundTransparency = 0.3
    frame.LayoutOrder = uiOrderCounter
    frame.ZIndex = 103
    Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 6)
    
    local lbl = Instance.new("TextLabel", frame)
    lbl.Size = UDim2.new(1, -20, 0, 20)
    lbl.Position = UDim2.new(0, 10, 0, 5)
    lbl.BackgroundTransparency = 1
    lbl.Text = text..": "..default
    lbl.TextColor3 = Color3.fromRGB(220, 220, 220)
    lbl.Font = Enum.Font.GothamBold
    lbl.TextSize = 12
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.ZIndex = 104
    
    local bar = Instance.new("Frame", frame)
    bar.Size = UDim2.new(1, -20, 0, 6)
    bar.Position = UDim2.new(0, 10, 0, 30)
    bar.BackgroundColor3 = Color3.fromRGB(60, 60, 60)
    bar.ZIndex = 104
    Instance.new("UICorner", bar).CornerRadius = UDim.new(1, 0)
    
    local fill = Instance.new("Frame", bar)
    fill.Size = UDim2.new((default - min)/(max - min), 0, 1, 0)
    fill.BackgroundColor3 = Color3.fromRGB(255, 50, 50)
    fill.ZIndex = 105
    Instance.new("UICorner", fill).CornerRadius = UDim.new(1, 0)
    
    local knob = Instance.new("Frame", bar)
    knob.Size = UDim2.new(0, 16, 0, 16)
    knob.Position = UDim2.new((default - min)/(max - min), -8, 0.5, -8)
    knob.BackgroundColor3 = Color3.new(1,1,1)
    knob.ZIndex = 106
    Instance.new("UICorner", knob).CornerRadius = UDim.new(1, 0)
    
    local dragging = false
    bar.InputBegan:Connect(function(input) 
        if input.UserInputType == Enum.UserInputType.MouseButton1 then dragging = true; main.Active = false end 
    end)
    UserInputService.InputEnded:Connect(function(input) 
        if input.UserInputType == Enum.UserInputType.MouseButton1 then dragging = false; main.Active = true end 
    end)
    UserInputService.InputChanged:Connect(function(input)
        if dragging and input.UserInputType == Enum.UserInputType.MouseMovement then
            local pct = math.clamp((UserInputService:GetMouseLocation().X - bar.AbsolutePosition.X) / bar.AbsoluteSize.X, 0, 1)
            fill.Size = UDim2.new(pct, 0, 1, 0)
            knob.Position = UDim2.new(pct, -8, 0.5, -8)
            local val = math.floor(min + (max - min) * pct)
            lbl.Text = text..": "..val
            callback(val)
        end
    end)
end

-- Наполнение вкладок
createToggle(pageFarm, "Auto Farm", CONFIG.AutoFarm, function(s) CONFIG.AutoFarm = s end)
createSlider(pageFarm, "⚡ Скорость", 10, 150, CONFIG.Speed, function(val) CONFIG.Speed = val end)
createToggle(pageFarm, "Auto Death (40)", CONFIG.AutoDeath, function(s) CONFIG.AutoDeath = s end)
createToggle(pageFarm, "Auto Pickup", CONFIG.AutoPickup, function(s) CONFIG.AutoPickup = s end)
createToggle(pageFarm, "Anti-Murderer", CONFIG.AntiMurderer, function(s) CONFIG.AntiMurderer = s end)

createToggle(pageAim, "Silent Aim", CONFIG.SilentAim, function(s) CONFIG.SilentAim = s end)
createToggle(pageAim, "Aimbot Murderer", CONFIG.AimbotMurderer, function(s) CONFIG.AimbotMurderer = s end)
createToggle(pageAim, "Aimbot Sheriff", CONFIG.AimbotSheriff, function(s) CONFIG.AimbotSheriff = s end)
createToggle(pageAim, "Tracers (Линии)", CONFIG.Tracers, function(s) CONFIG.Tracers = s end)
createToggle(pageAim, "Kill Aura", CONFIG.KillAura, function(s) CONFIG.KillAura = s end)
createToggle(pageAim, "Auto Shoot", CONFIG.AutoShoot, function(s) CONFIG.AutoShoot = s end)

createToggle(pageLocal, "Fly", CONFIG.Fly, function(s) CONFIG.Fly = s end)
createToggle(pageLocal, "Noclip", CONFIG.Noclip, function(s) CONFIG.Noclip = s end)
createToggle(pageLocal, "Speed Hack", CONFIG.SpeedHack, function(s) CONFIG.SpeedHack = s end)
createToggle(pageLocal, "Infinite Jump", CONFIG.InfiniteJump, function(s) CONFIG.InfiniteJump = s end)
createToggle(pageLocal, "Anti-Fling", CONFIG.AntiFling, function(s) CONFIG.AntiFling = s end)
createToggle(pageLocal, "Big Hitbox", CONFIG.BigHitbox, function(s) CONFIG.BigHitbox = s end)

createToggle(pageESP, "Player ESP", CONFIG.ESP_Players, function(s) CONFIG.ESP_Players = s end)
createToggle(pageESP, "Coin ESP", CONFIG.ESP_Coins, function(s) CONFIG.ESP_Coins = s end)
createToggle(pageESP, "Gun ESP", CONFIG.ESP_Guns, function(s) CONFIG.ESP_Guns = s end)

createToggle(pageMisc, "Anti-AFK", CONFIG.AntiAFK, function(s) CONFIG.AntiAFK = s end)
createToggle(pageMisc, "FPS Boost", CONFIG.FPSBoost, function(s) CONFIG.FPSBoost = s; toggleFPSBoost(s) end)
createToggle(pageMisc, "Auto Rejoin", CONFIG.AutoRejoin, function(s) CONFIG.AutoRejoin = s end)
createToggle(pageMisc, "Gun Grabber", CONFIG.GunGrabber, function(s) CONFIG.GunGrabber = s end)
createToggle(pageMisc, "GodMode", CONFIG.GodMode, function(s) CONFIG.GodMode = s end)

createButton(pageMisc, "🌐 Server Hop (8+ players)", function()
    local servers = HttpService:JSONDecode(game:HttpGet("https://games.roblox.com/v1/games/" .. game.PlaceId .. "/servers/Public?sortOrder=Asc&limit=100"))
    local bestServer = nil
    for _, v in ipairs(servers.data) do
        if v.playing >= 8 and v.id ~= game.JobId then bestServer = v.id; break end
    end
    if bestServer then pcall(function() TeleportService:TeleportToPlaceInstance(game.PlaceId, bestServer, LocalPlayer) end) else pcall(function() TeleportService:Teleport(game.PlaceId, LocalPlayer) end) end
end)

createButton(pageMisc, "🔄 Rejoin (текущий)", function()
    pcall(function() TeleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, LocalPlayer) end)
end)

-- Переключение видимости (С ДЕБАГ ПРИНТОМ)
closeBtn.MouseButton1Click:Connect(function() 
    main.Visible = false
    openBtn.Visible = true 
end)

openBtn.MouseButton1Click:Connect(function() 
    print("Кнопка нажата! Открываем меню...")
    main.Visible = true 
    openBtn.Visible = false 
end)

pages["Farm"].Visible = true
print("✅ ExsutClub | Script (V79) успешно загружен! Интерфейс поднят на верхний слой.")
