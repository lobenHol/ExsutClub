--====================================================================
--  ExsutClub | Script (V75 MM2 ORIGINAL UI)
--  Кнопка встроена в оригинальное меню MM2
--  Пофикшен ползунок и усилен Anti-AFK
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
local TweenService = game:GetService("TweenService")
local LP = Players.LocalPlayer

local CONFIG = {
    AutoFarm = false,
    FarmMode = "Classic",
    Speed = 80,
    MaxHeight = 100,
    SafeHeight = 50,
    AutoDeath = true,
    AutoDeathBagLimit = 40,
    LevelFarmKillRange = 25,
    ESP_Players = true,
    ESP_Coins = true,
    ESP_Guns = true,
    AimbotSheriff = false,
    AimbotMurderer = false,
    AutoShoot = false,
    GodMode = false,
    AntiAFK = true,
    AntiMurderer = true,
    AutoRejoin = false,
    Fly = false,
    SpeedHack = false,
    Noclip = true,
    InfiniteJump = false,
    KillAura = false,
    BigHitbox = false,
    GunGrabber = false,
    RoleNotifier = true,
    FPSBoost = false,
    CoinHUD = true,
}

local collected = {}
local highlights = {}
local coinHighlights = {}
local roleCache = {}
local currentTarget = nil
local originalSizes = {}
local antiMurdererCooldown = 0
local lastCoinScan = 0
local coinCache = {}
local levelFarmActive = false
local hudLabel = nil
local manualVel = nil
local flyVel = nil
local isInGame = false
local gameStartTime = 0
local lastSafePosition = nil
local stuckTimer = 0
local lastTargetPos = nil
local notified = false

-- ==== УЛУЧШЕННОЕ ОПРЕДЕЛЕНИЕ ЛОББИ ====
local function isInLobby()
    local pgui = LP:FindFirstChild("PlayerGui")
    if pgui then
        for _, v in ipairs(pgui:GetDescendants()) do
            if v:IsA("TextLabel") then
                local text = v.Text:lower()
                if text:find("waiting") or text:find("lobby") or text:find("start") or 
                   text:find("игра начнется") or text:find("ожидание") or text:find("лобби") then
                    return true
                end
            end
        end
    end
    
    local coinCount = 0
    for _, obj in ipairs(workspace:GetDescendants()) do
        if (obj.Name == "Coin_Server" or obj.Name == "MainCoin") and obj:IsA("BasePart") then
            coinCount = coinCount + 1
            if coinCount > 5 then return false end
        end
    end
    
    local char = LP.Character
    if char then
        local hrp = char:FindFirstChild("HumanoidRootPart")
        if hrp then
            local playersNearby = 0
            for _, plr in ipairs(Players:GetPlayers()) do
                if plr ~= LP and plr.Character then
                    local thrp = plr.Character:FindFirstChild("HumanoidRootPart")
                    if thrp and (thrp.Position - hrp.Position).Magnitude < 50 then
                        playersNearby = playersNearby + 1
                    end
                end
            end
            if playersNearby > 3 and coinCount == 0 then
                return true
            end
        end
    end
    
    if tick() - gameStartTime < 10 and coinCount == 0 then
        return true
    end
    
    return false
end

-- ==== ОТСЛЕЖИВАНИЕ СОСТОЯНИЯ ИГРЫ ====
task.spawn(function()
    while true do
        task.wait(1)
        local newState = not isInLobby()
        if newState ~= isInGame then
            isInGame = newState
            if isInGame then
                collected = {}
                roleCache = {}
                currentTarget = nil
                notified = false
            else
                stopFarmMovement()
                currentTarget = nil
                levelFarmActive = false
                if flyVel then flyVel:Destroy(); flyVel = nil end
            end
        end
    end
end)

-- ==== УМНАЯ СИСТЕМА СБОРА МОНЕТ ====
local function isCoinReachable(coinPos, hrpPos)
    if coinPos.Y > CONFIG.MaxHeight then return false end
    local heightDiff = math.abs(coinPos.Y - hrpPos.Y)
    if heightDiff > 30 then
        if coinPos.Y > hrpPos.Y + 30 then return false end
    end
    return true
end

local function moveToCoin(targetPos)
    local char = LP.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    if not hrp then return false end
    local myPos = hrp.Position
    if targetPos.Y > CONFIG.SafeHeight and targetPos.Y > myPos.Y + 20 then return false end
    local safeTarget = targetPos
    if targetPos.Y > myPos.Y + 15 then
        safeTarget = Vector3.new(targetPos.X, myPos.Y + 5, targetPos.Z)
    end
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
    alignPos.Position = safeTarget
    alignPos.MaxVelocity = CONFIG.Speed
    return true
end

local function checkStuck(hrp)
    if not lastTargetPos then
        lastTargetPos = hrp.Position
        stuckTimer = 0
        return false
    end
    local distance = (hrp.Position - lastTargetPos).Magnitude
    if distance < 1 then
        stuckTimer = stuckTimer + 1
        if stuckTimer > 20 then
            stuckTimer = 0
            return true
        end
    else
        stuckTimer = 0
    end
    lastTargetPos = hrp.Position
    return false
end

local alignPos = nil
local alignAttachment = nil

local function updateFarmMovement(targetPos)
    local char = LP.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    if not hrp then return false end
    if not isCoinReachable(targetPos, hrp.Position) then return false end
    return moveToCoin(targetPos)
end

local function stopFarmMovement()
    if alignPos then alignPos:Destroy(); alignPos = nil end
    if alignAttachment then alignAttachment:Destroy(); alignAttachment = nil end
    lastTargetPos = nil
    stuckTimer = 0
end

local function findSafeCoin(hrp, coins)
    local best, bestDist = nil, math.huge
    local fallback, fallbackDist = nil, math.huge
    for _, c in ipairs(coins) do
        if c.Parent and not collected[c] then
            local coinPos = c.Position
            local myPos = hrp.Position
            local dist = (coinPos - myPos).Magnitude
            if isCoinReachable(coinPos, myPos) then
                local heightDiff = math.abs(coinPos.Y - myPos.Y)
                if heightDiff < 20 then
                    if dist < bestDist then bestDist = dist; best = c end
                else
                    if dist < fallbackDist then fallbackDist = dist; fallback = c end
                end
            end
        end
    end
    if best then return best end
    if fallback then return fallback end
    return nil
end

local function cleanHighlights(tbl)
    for obj, hl in pairs(tbl) do
        if not obj or not obj.Parent then
            if hl and hl.Parent then hl:Destroy() end
            tbl[obj] = nil
        end
    end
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
    local pgui = LP:FindFirstChild("PlayerGui")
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

LP.CharacterAdded:Connect(function(char)
    stopFarmMovement()
    if manualVel then manualVel:Destroy(); manualVel = nil end
    currentTarget = nil; collected = {}; roleCache = {}; antiMurdererCooldown = 0; levelFarmActive = false
    char:WaitForChild("HumanoidRootPart", 5)
end)

-- HUD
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
                    hudLabel.TextColor3 = Color3.fromRGB(255, 215, 0)
                    hudLabel.Font = Enum.Font.GothamBold
                    hudLabel.TextSize = 18
                    hudLabel.Text = "💰 0"
                    hudLabel.Parent = hudGui
                    Instance.new("UICorner", hudLabel).CornerRadius = UDim.new(0, 8)
                    Instance.new("UIStroke", hudLabel).Color = Color3.fromRGB(255, 215, 0)
                end
            end
            if hudLabel then
                local count = getBagCoinCount()
                hudLabel.Text = "💰 " .. count .. " / " .. CONFIG.AutoDeathBagLimit
            end
        end
    end
end)

-- FPS Boost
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

-- Auto Rejoin
LP.OnTeleport:Connect(function(state)
    if state == Enum.TeleportState.Started and CONFIG.AutoRejoin then
        pcall(function() TeleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, LP) end)
    end
end)

-- Auto Shoot
RunService.Heartbeat:Connect(function()
    if not CONFIG.AutoShoot or detectRole(LP) ~= "Sheriff" or not isInGame then return end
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

-- ESP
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

-- Уведомитель ролей
RunService.Heartbeat:Connect(function()
    if not CONFIG.RoleNotifier or notified or not isInGame then return end
    local char = LP.Character
    if char then
        local role = detectRole(LP)
        if role == "Murderer" then
            game:GetService("StarterGui"):SetCore("SendNotification", {
                Title = "🔪 Ты Убийца!", 
                Text = "Убей всех, но осторожно с Шерифом!", 
                Duration = 5
            })
            notified = true
        elseif role == "Sheriff" then
            game:GetService("StarterGui"):SetCore("SendNotification", {
                Title = "🔫 Ты Шериф!", 
                Text = "Найди и убей Убийцу!", 
                Duration = 5
            })
            notified = true
        end
    end
end)

-- Kill Aura
RunService.Heartbeat:Connect(function()
    if CONFIG.KillAura and isInGame then
        local char = LP.Character
        if char and detectRole(LP) == "Murderer" then
            local myHrp = char:FindFirstChild("HumanoidRootPart")
            if myHrp then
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
        end
    end
    if CONFIG.GodMode then
        local hum = LP.Character and LP.Character:FindFirstChildOfClass("Humanoid")
        if hum then hum.Health = hum.MaxHealth end
    end
end)

-- Big Hitbox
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

-- Gun Grabber
task.spawn(function()
    while true do
        task.wait(0.3)
        if CONFIG.GunGrabber and isInGame then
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

-- Infinite Jump
UIS.JumpRequest:Connect(function()
    if CONFIG.InfiniteJump then
        local char = LP.Character
        if char then
            local hum = char:FindFirstChildOfClass("Humanoid")
            if hum then hum:ChangeState(Enum.HumanoidStateType.Jumping) end
        end
    end
end)

-- Noclip + Speed
RunService.Stepped:Connect(function()
    if not LP.Character then return end
    if CONFIG.Noclip or CONFIG.AutoFarm or CONFIG.Fly then
        for _, p in ipairs(LP.Character:GetDescendants()) do
            if p:IsA("BasePart") then p.CanCollide = false end
        end
    end
    if CONFIG.SpeedHack then
        local hum = LP.Character:FindFirstChildOfClass("Humanoid")
        if hum then hum.WalkSpeed = 50 end
    end
end)

-- Fly
RunService.RenderStepped:Connect(function()
    if not CONFIG.Fly then 
        if manualVel then manualVel:Destroy(); manualVel = nil end
        return 
    end
    if CONFIG.AutoFarm or not isInGame then return end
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
    if UIS:IsKeyDown(Enum.KeyCode.Space) then dir = dir + Vector3.new(0,1,0) end
    if UIS:IsKeyDown(Enum.KeyCode.LeftControl) then dir = dir - Vector3.new(0,1,0) end
    manualVel.Velocity = dir.Magnitude > 0 and dir.Unit * CONFIG.Speed or Vector3.new(0,0,0)
end)

-- АВТОФАРМ
task.spawn(function()
    while true do
        if CONFIG.AutoFarm then
            if isInLobby() or not isInGame then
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
                    stopFarmMovement()
                    task.wait(0.2); continue
                else
                    if hum then hum.Health = 0 end
                    task.wait(3); collected = {}; levelFarmActive = false; continue
                end
            end

            refreshCoinCache()
            if #coinCache == 0 then
                if CONFIG.FarmMode == "LevelFarm" and CONFIG.AutoDeath and getBagCoinCount() >= CONFIG.AutoDeathBagLimit then levelFarmActive = true end
                stopFarmMovement()
                task.wait(0.3); continue
            end

            local hrp = LP.Character and LP.Character:FindFirstChild("HumanoidRootPart")
            if not hrp then stopFarmMovement(); currentTarget = nil; task.wait(0.2); continue end
            local hum = LP.Character:FindFirstChildOfClass("Humanoid")
            if not hum or hum.Health <= 0 then stopFarmMovement(); currentTarget = nil; task.wait(0.3); continue end

            if checkStuck(hrp) then
                if currentTarget then
                    collected[currentTarget] = true
                    currentTarget = nil
                end
                stopFarmMovement()
                task.wait(0.5)
                continue
            end

            local best = findSafeCoin(hrp, coinCache)
            currentTarget = best

            if currentTarget then
                local dist = (currentTarget.Position - hrp.Position).Magnitude
                if dist < 3 then
                    stopFarmMovement()
                    task.wait(0.1); collected[currentTarget] = true; currentTarget = nil; task.wait(0.03)
                else
                    local success = updateFarmMovement(currentTarget.Position)
                    if not success then
                        collected[currentTarget] = true
                        currentTarget = nil
                        stopFarmMovement()
                    end
                    task.wait(0.04)
                end
            else
                stopFarmMovement()
                task.wait(0.15)
            end
        else
            stopFarmMovement()
            currentTarget = nil; levelFarmActive = false; task.wait(0.5)
        end
    end
end)

-- Автосмерть
task.spawn(function()
    while true do
        task.wait(1)
        if CONFIG.AutoDeath and CONFIG.AutoFarm and isInGame and not isInLobby() and CONFIG.FarmMode ~= "LevelFarm" then
            if CONFIG.FarmMode == "CoinsOnly" then task.wait(1); continue end
            local char = LP.Character
            if char and getBagCoinCount() >= CONFIG.AutoDeathBagLimit then
                local hum = char:FindFirstChildOfClass("Humanoid")
                if hum then hum.Health = 0; task.wait(3); collected = {} end
            end
        end
    end
end)

-- ==== УЛЬТИМАТИВНЫЙ ANTI-AFK ====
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

-- Анти-Мардер
RunService.Heartbeat:Connect(function()
    if not CONFIG.AntiMurderer or CONFIG.AutoFarm or not isInGame then return end
    local now = tick()
    if now - antiMurdererCooldown < 0.4 or detectRole(LP) ~= "Innocent" then return end
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LP and plr.Character and detectRole(plr) == "Murderer" then
            local myHrp = LP.Character and LP.Character:FindFirstChild("HumanoidRootPart")
            local murderHrp = plr.Character:FindFirstChild("HumanoidRootPart")
            if myHrp and murderHrp and (myHrp.Position - murderHrp.Position).Magnitude < 15 then
                antiMurdererCooldown = now
                myHrp.CFrame = myHrp.CFrame + (myHrp.Position - murderHrp.Position).Unit * 8
                currentTarget = nil; stopFarmMovement()
            end
        end
    end
end)

--============================================================
-- UI ВСТРОЕННЫЙ В MM2
--============================================================
local gui = Instance.new("ScreenGui")
gui.Name = "ExsutClubUI"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.Parent = LP:WaitForChild("PlayerGui")

-- Ищем оригинальное меню MM2 для вставки кнопки
local mainGUI = LP.PlayerGui:WaitForChild("MainGUI", 5)
local gameTab = mainGUI and mainGUI:FindFirstChild("Game")

-- Кнопка открытия (стилизована под MM2)
local openBtn = Instance.new("TextButton")
openBtn.Size = UDim2.new(0, 45, 0, 45)
openBtn.Position = UDim2.new(0, 10, 1, -60) -- В левом нижнем углу (рядом с рюкзаком)
openBtn.BackgroundColor3 = Color3.fromRGB(20, 20, 30)
openBtn.BackgroundTransparency = 0.2
openBtn.Text = "❄"
openBtn.TextColor3 = Color3.fromRGB(255, 50, 50)
openBtn.Font = Enum.Font.GothamBlack
openBtn.TextSize = 22
openBtn.Visible = true
openBtn.Parent = gui
Instance.new("UICorner", openBtn).CornerRadius = UDim.new(1, 0)
Instance.new("UIStroke", openBtn).Color = Color3.fromRGB(255, 50, 50)
Instance.new("UIStroke", openBtn).Thickness = 2

-- ОСНОВНОЕ ОКНО (Стиль MM2)
local main = Instance.new("Frame")
main.Size = UDim2.new(0, 500, 0, 400)
main.Position = UDim2.new(0.5, -250, 0.5, -200)
main.BackgroundColor3 = Color3.fromRGB(15, 15, 25)
main.BackgroundTransparency = 0.1
main.Active = true
main.Draggable = true
main.ClipsDescendants = true
main.Visible = false
main.Parent = gui
Instance.new("UICorner", main).CornerRadius = UDim.new(0, 12)
Instance.new("UIStroke", main).Color = Color3.fromRGB(255, 50, 50)

local topBar = Instance.new("Frame")
topBar.Size = UDim2.new(1, 0, 0, 40)
topBar.BackgroundColor3 = Color3.fromRGB(25, 15, 20)
topBar.BackgroundTransparency = 0.2
topBar.Parent = main
Instance.new("UICorner", topBar).CornerRadius = UDim.new(0, 12)

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, -100, 1, 0)
title.BackgroundTransparency = 1
title.Text = "ExsutClub | MM2"
title.TextColor3 = Color3.fromRGB(255, 50, 50)
title.Font = Enum.Font.GothamBlack
title.TextSize = 16
title.TextXAlignment = Enum.TextXAlignment.Left
title.Position = UDim2.new(0, 15, 0, 0)
title.Parent = topBar

local closeBtn = Instance.new("TextButton")
closeBtn.Size = UDim2.new(0, 30, 0, 30)
closeBtn.Position = UDim2.new(1, -40, 0, 5)
closeBtn.BackgroundColor3 = Color3.fromRGB(255, 50, 50)
closeBtn.Text = "✕"
closeBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
closeBtn.Font = Enum.Font.GothamBold
closeBtn.TextSize = 16
closeBtn.Parent = topBar
Instance.new("UICorner", closeBtn).CornerRadius = UDim.new(0, 6)

closeBtn.MouseButton1Click:Connect(function() main.Visible = false; openBtn.Visible = true end)
openBtn.MouseButton1Click:Connect(function() main.Visible = true; openBtn.Visible = false end)

local sidebar = Instance.new("Frame")
sidebar.Size = UDim2.new(0, 120, 1, -40)
sidebar.Position = UDim2.new(0, 0, 0, 40)
sidebar.BackgroundColor3 = Color3.fromRGB(20, 15, 25)
sidebar.BackgroundTransparency = 0.3
sidebar.Parent = main
Instance.new("UICorner", sidebar).CornerRadius = UDim.new(0, 10)

local sidebarLayout = Instance.new("UIListLayout")
sidebarLayout.Padding = UDim.new(0, 5)
sidebarLayout.SortOrder = Enum.SortOrder.LayoutOrder
sidebarLayout.Parent = sidebar
Instance.new("UIPadding", sidebar).PaddingTop = UDim.new(0, 10)

local content = Instance.new("Frame")
content.Size = UDim2.new(1, -130, 1, -50)
content.Position = UDim2.new(0, 120, 0, 40)
content.BackgroundTransparency = 1
content.Parent = main
Instance.new("UIPadding", content).PaddingLeft = UDim.new(0, 10)
Instance.new("UIPadding", content).PaddingTop = UDim.new(0, 5)

local pages = {}
local currentPage = "Farm"

local function createTab(name, icon, pageName)
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(1, -10, 0, 35)
    btn.Position = UDim2.new(0, 5, 0, 0)
    btn.BackgroundColor3 = (pageName == currentPage) and Color3.fromRGB(80, 20, 30) or Color3.fromRGB(30, 20, 25)
    btn.Text = icon .. " " .. name
    btn.TextColor3 = Color3.fromRGB(200, 200, 200)
    btn.Font = Enum.Font.GothamBold
    btn.TextSize = 12
    btn.TextXAlignment = Enum.TextXAlignment.Left
    btn.Parent = sidebar
    Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 6)
    Instance.new("UIPadding", btn).PaddingLeft = UDim.new(0, 10)
    
    btn.MouseButton1Click:Connect(function()
        currentPage = pageName
        for _, v in ipairs(sidebar:GetChildren()) do
            if v:IsA("TextButton") then
                if v.Text:find(pageName) then
                    v.BackgroundColor3 = Color3.fromRGB(80, 20, 30)
                else
                    v.BackgroundColor3 = Color3.fromRGB(30, 20, 25)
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
    frame.ScrollBarThickness = 2
    frame.Parent = content
    Instance.new("UIListLayout", frame).Padding = UDim.new(0, 6)
    pages[name] = frame
    return frame
end

local pageESP = createPage("ESP")
local pageLocal = createPage("Local")
local pageAim = createPage("Aim")
local pageMisc = createPage("Misc")
local pageFarm = createPage("Farm")
local pageTeleport = createPage("Teleport")

createTab("ESP", "👁", "ESP")
createTab("Local Player", "🏃", "Local")
createTab("Aim", "🎯", "Aim")
createTab("Misc", "⚙", "Misc")
createTab("Farm", "💰", "Farm")
createTab("Teleports", "🌐", "Teleport")

local function createToggle(parent, text, defaultState, callback)
    local frame = Instance.new("Frame", parent)
    frame.Size = UDim2.new(1, -10, 0, 35)
    frame.BackgroundColor3 = Color3.fromRGB(25, 20, 30)
    frame.BackgroundTransparency = 0.3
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
    local btn = Instance.new("TextButton", frame)
    btn.Size = UDim2.new(0, 40, 0, 20)
    btn.Position = UDim2.new(1, -50, 0.5, -10)
    btn.BackgroundColor3 = defaultState and Color3.fromRGB(255, 50, 50) or Color3.fromRGB(60, 60, 60)
    btn.Text = ""
    btn.Parent = frame
    Instance.new("UICorner", btn).CornerRadius = UDim.new(1, 0)
    local circle = Instance.new("Frame", btn)
    circle.Size = UDim2.new(0, 16, 0, 16)
    circle.Position = defaultState and UDim2.new(1, -18, 0.5, -8) or UDim2.new(0, 2, 0.5, -8)
    circle.BackgroundColor3 = Color3.new(1,1,1)
    Instance.new("UICorner", circle).CornerRadius = UDim.new(1, 0)
    
    btn.MouseButton1Click:Connect(function()
        defaultState = not defaultState
        btn.BackgroundColor3 = defaultState and Color3.fromRGB(255, 50, 50) or Color3.fromRGB(60, 60, 60)
        circle.Position = defaultState and UDim2.new(1, -18, 0.5, -8) or UDim2.new(0, 2, 0.5, -8)
        callback(defaultState)
    end)
end

local function createButton(parent, text, callback)
    local btn = Instance.new("TextButton", parent)
    btn.Size = UDim2.new(1, -10, 0, 35)
    btn.BackgroundColor3 = Color3.fromRGB(40, 20, 30)
    btn.Text = text
    btn.TextColor3 = Color3.fromRGB(255, 255, 255)
    btn.Font = Enum.Font.GothamBold
    btn.TextSize = 13
    Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 6)
    btn.MouseButton1Click:Connect(callback)
end

local function createModeSelector(parent)
    local frame = Instance.new("Frame", parent)
    frame.Size = UDim2.new(1, -10, 0, 65)
    frame.BackgroundColor3 = Color3.fromRGB(25, 20, 30)
    frame.BackgroundTransparency = 0.3
    Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 6)
    
    local lbl = Instance.new("TextLabel", frame)
    lbl.Size = UDim2.new(1, -20, 0, 20)
    lbl.Position = UDim2.new(0, 10, 0, 5)
    lbl.BackgroundTransparency = 1
    lbl.Text = "Режим фарма: Classic"
    lbl.TextColor3 = Color3.fromRGB(220, 220, 220)
    lbl.Font = Enum.Font.GothamBold
    lbl.TextSize = 12
    lbl.TextXAlignment = Enum.TextXAlignment.Left

    local btn = Instance.new("TextButton", frame)
    btn.Size = UDim2.new(1, -20, 0, 25)
    btn.Position = UDim2.new(0, 10, 0, 30)
    btn.BackgroundColor3 = Color3.fromRGB(50, 20, 30)
    btn.Text = "Сменить режим"
    btn.TextColor3 = Color3.fromRGB(255, 255, 255)
    btn.Font = Enum.Font.GothamBold
    btn.TextSize = 12
    Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 4)
    
    local modes = {"Classic", "LevelFarm", "CoinsOnly", "Safe"}
    local idx = 1
    
    btn.MouseButton1Click:Connect(function()
        idx = idx + 1
        if idx > #modes then idx = 1 end
        CONFIG.FarmMode = modes[idx]
        lbl.Text = "Режим фарма: " .. CONFIG.FarmMode
    end)
end

local function createSlider(parent, text, min, max, default, callback)
    local frame = Instance.new("Frame", parent)
    frame.Size = UDim2.new(1, -10, 0, 50)
    frame.BackgroundColor3 = Color3.fromRGB(25, 20, 30)
    frame.BackgroundTransparency = 0.3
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

    local bar = Instance.new("Frame", frame)
    bar.Size = UDim2.new(1, -20, 0, 6)
    bar.Position = UDim2.new(0, 10, 0, 30)
    bar.BackgroundColor3 = Color3.fromRGB(60, 60, 60)
    Instance.new("UICorner", bar).CornerRadius = UDim.new(1, 0)

    local fill = Instance.new("Frame", bar)
    fill.Size = UDim2.new((default - min)/(max - min), 0, 1, 0)
    fill.BackgroundColor3 = Color3.fromRGB(255, 50, 50)
    Instance.new("UICorner", fill).CornerRadius = UDim.new(1, 0)

    local knob = Instance.new("Frame", bar)
    knob.Size = UDim2.new(0, 16, 0, 16)
    knob.Position = UDim2.new((default - min)/(max - min), -8, 0.5, -8)
    knob.BackgroundColor3 = Color3.new(1,1,1)
    Instance.new("UICorner", knob).CornerRadius = UDim.new(1, 0)

    local dragging = false
    bar.InputBegan:Connect(function(input) 
        if input.UserInputType == Enum.UserInputType.MouseButton1 then 
            dragging = true 
            main.Active = false 
        end 
    end)
    UIS.InputEnded:Connect(function(input) 
        if input.UserInputType == Enum.UserInputType.MouseButton1 then 
            dragging = false 
            main.Active = true 
        end 
    end)
    UIS.InputChanged:Connect(function(input)
        if dragging and input.UserInputType == Enum.UserInputType.MouseMovement then
            local pct = math.clamp((UIS:GetMouseLocation().X - bar.AbsolutePosition.X) / bar.AbsoluteSize.X, 0, 1)
            fill.Size = UDim2.new(pct, 0, 1, 0)
            knob.Position = UDim2.new(pct, -8, 0.5, -8)
            local val = math.floor(min + (max - min) * pct)
            lbl.Text = text..": "..val
            callback(val)
        end
    end)
end

createToggle(pageESP, "Player ESP", CONFIG.ESP_Players, function(s) CONFIG.ESP_Players = s end)
createToggle(pageESP, "Coin ESP", CONFIG.ESP_Coins, function(s) CONFIG.ESP_Coins = s end)
createToggle(pageESP, "Gun ESP", CONFIG.ESP_Guns, function(s) CONFIG.ESP_Guns = s end)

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

createToggle(pageMisc, "Auto Rejoin", CONFIG.AutoRejoin, function(s) CONFIG.AutoRejoin = s end)
createToggle(pageMisc, "FPS Boost", CONFIG.FPSBoost, function(s) CONFIG.FPSBoost = s; toggleFPSBoost(s) end)
createToggle(pageMisc, "Coin HUD", CONFIG.CoinHUD, function(s) CONFIG.CoinHUD = s end)
createToggle(pageMisc, "Anti-AFK", CONFIG.AntiAFK, function(s) CONFIG.AntiAFK = s end)
createToggle(pageMisc, "GodMode", CONFIG.GodMode, function(s) CONFIG.GodMode = s end)
createToggle(pageMisc, "Role Notifier", CONFIG.RoleNotifier, function(s) CONFIG.RoleNotifier = s end)

createToggle(pageFarm, "Auto Farm", CONFIG.AutoFarm, function(s) CONFIG.AutoFarm = s end)
createModeSelector(pageFarm)
createSlider(pageFarm, "⚡ Скорость", 10, 150, CONFIG.Speed, function(val) CONFIG.Speed = val end)
createToggle(pageFarm, "Auto Death (40)", CONFIG.AutoDeath, function(s) CONFIG.AutoDeath = s end)
createToggle(pageFarm, "Anti-Murderer", CONFIG.AntiMurderer, function(s) CONFIG.AntiMurderer = s end)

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

pages["Farm"].Visible = true
print("✅ ExsutClub V75 (MM2 ORIGINAL UI) загружен!")
print("✅ Кнопка ❄ теперь в левом нижнем углу экрана.")
