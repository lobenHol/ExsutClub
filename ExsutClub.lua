--====================================================================
--  ███████╗██╗  ██╗███████╗██╗   ██╗████████╗
--  ██╔════╝╚██╗██╔╝██╔════╝██║   ██║╚══██╔══╝
--  █████╗   ╚███╔╝ ███████╗██║   ██║   ██║   
--  ██╔══╝   ██╔██╗ ╚════██║██║   ██║   ██║   
--  ███████╗██╔╝ ██╗███████║╚██████╔╝   ██║   
--  ╚══════╝╚═╝  ╚═╝╚══════╝ ╚═════╝    ╚═╝   
--====================================================================
--  ExsutClub | Script (V77 Ultimate Edition)
--  Функционал: AutoFarm, Silent Aim, ESP, Anti-Fling, Tracers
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

--====================================================================
-- КОНФИГУРАЦИЯ (Все настройки скрипта)
--====================================================================
local CONFIG = {
    -- Фарм
    AutoFarm = false,
    FarmMode = "Classic", -- Classic / LevelFarm / CoinsOnly / Safe
    Speed = 50,
    AutoDeath = true,
    AutoDeathBagLimit = 40,
    SafeDistanceFromMurder = 25,
    LevelFarmKillRange = 25,
    AutoPickup = false,

    -- Локальные (движение)
    Noclip = true,
    Fly = false,
    SpeedHack = false,
    InfiniteJump = false,
    AntiFling = true,
    AntiAFK = true,

    -- Бой
    SilentAim = false,
    AimbotMurderer = false,
    AimbotSheriff = false,
    AutoShoot = false,
    Tracers = false,
    KillAura = false,
    GunGrabber = false,
    BigHitbox = false,
    GodMode = false,

    -- Визуал
    ESP_Players = true,
    ESP_Coins = true,
    ESP_Guns = true,
    CoinHUD = true,
    FPSBoost = false,

    -- Разное
    AutoRejoin = false,
    AntiMurderer = true,
}

-- Переменные состояния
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

--====================================================================
-- ВСПОМОГАТЕЛЬНЫЕ ФУНКЦИИ
--====================================================================
local function stopFarmMovement()
    if flyVel then 
        flyVel:Destroy() 
        flyVel = nil 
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

local function isInLobby()
    local gui = LocalPlayer:FindFirstChild("PlayerGui")
    if not gui then return true end
    for _, v in ipairs(gui:GetDescendants()) do
        if v:IsA("TextLabel") and (v.Text:find("Игра начинается") or v.Text:find("Waiting for your turn")) then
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
            if not collected[obj] then 
                table.insert(coinCache, obj) 
            end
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
    
    task.delay(0.4, function() 
        if part then part:Destroy() end 
    end)
end

-- Сброс при респавне
LocalPlayer.CharacterAdded:Connect(function(char)
    stopFarmMovement()
    if manualVel then manualVel:Destroy(); manualVel = nil end
    currentTarget = nil
    collected = {}
    roleCache = {}
    antiMurdererCooldown = 0
    levelFarmActive = false
    char:WaitForChild("HumanoidRootPart", 5)
end)

--====================================================================
-- HUD (Счетчик монет)
--====================================================================
task.spawn(function()
    while task.wait(0.5) do
        if CONFIG.CoinHUD then
            if not hudLabel or not hudLabel.Parent then
                local pgui = LocalPlayer:FindFirstChild("PlayerGui")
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
                hudLabel.Text = "💰 " .. getBagCoinCount() .. " / " .. CONFIG.AutoDeathBagLimit
            end
        else
            if hudLabel and hudLabel.Parent then 
                hudLabel.Parent:Destroy()
                hudLabel = nil 
            end
        end
    end
end)

--====================================================================
-- FPS BOOST & REJOIN
--====================================================================
local function toggleFPSBoost(state)
    if state then
        pcall(function()
            Lighting.GlobalShadows = false
            Lighting.FogEnd = 100000
            Lighting.Brightness = 0
            for _, v in ipairs(Lighting:GetChildren()) do
                if v:IsA("BlurEffect") or v:IsA("SunRaysEffect") or v:IsA("ColorCorrectionEffect") or v:IsA("BloomEffect") then 
                    v.Enabled = false 
                end
            end
            for _, obj in ipairs(workspace:GetDescendants()) do
                if obj:IsA("Decal") or obj:IsA("Texture") then 
                    obj.Transparency = 1 
                end
            end
        end)
    else
        pcall(function()
            Lighting.GlobalShadows = true
            Lighting.Brightness = 2
            for _, v in ipairs(Lighting:GetChildren()) do
                if v:IsA("BlurEffect") or v:IsA("SunRaysEffect") or v:IsA("ColorCorrectionEffect") or v:IsA("BloomEffect") then 
                    v.Enabled = true 
                end
            end
        end)
    end
end

LocalPlayer.OnTeleport:Connect(function(state)
    if state == Enum.TeleportState.Started and CONFIG.AutoRejoin then
        pcall(function() 
            TeleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, LocalPlayer) 
        end)
    end
end)

--====================================================================
-- ANTI-FLING (Защита от подкидывания)
--====================================================================
RunService.Heartbeat:Connect(function()
    if not CONFIG.AntiFling then return end
    local char = LocalPlayer.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    if hrp then
        if hrp.Velocity.Magnitude > 150 or hrp.RotVelocity.Magnitude > 50 then
            hrp.Velocity = Vector3.new(0, hrp.Velocity.Y, 0)
            hrp.RotVelocity = Vector3.new(0, 0, 0)
        end
    end
end)

--====================================================================
-- AUTO PICKUP (Авто-подбор оружия)
--====================================================================
task.spawn(function()
    while task.wait(0.1) do
        if CONFIG.AutoPickup then
            local char = LocalPlayer.Character
            local hrp = char and char:FindFirstChild("HumanoidRootPart")
            if hrp and detectRole(LocalPlayer) == "Innocent" then 
                for _, obj in ipairs(workspace:GetDescendants()) do
                    if obj:IsA("Tool") and (obj.Name:lower():find("gun") or obj.Name:lower():find("revolver")) then
                        if obj:FindFirstChild("Handle") and not obj:IsDescendantOf(char) then
                            if (obj.Handle.Position - hrp.Position).Magnitude < 30 then
                                pcall(function() obj.Parent = char end)
                            end
                        end
                    end
                end
            end
        end
    end
end)

--====================================================================
-- ESP (Подсветка)
--====================================================================
task.spawn(function()
    while task.wait(0.5) do
        if CONFIG.ESP_Players or CONFIG.ESP_Guns or CONFIG.ESP_Coins then
            for _, plr in ipairs(Players:GetPlayers()) do
                if plr ~= LocalPlayer and plr.Character then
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
                                if tool.Name:lower():find("gun") then 
                                    show = true
                                    color = Color3.fromRGB(255, 255, 0) 
                                end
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

--====================================================================
-- AIMBOT / SILENT AIM / TRACERS
--====================================================================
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
                    if d < dist and d < 500 then
                        dist = d
                        target = hrp
                    end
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
            if myHrp then
                createTracer(myHrp.Position, target.Position)
            end
        end
    end
end)

--====================================================================
-- ОСТАЛЬНАЯ БОЕВАЯ ЛОГИКА
--====================================================================
RunService.Heartbeat:Connect(function()
    if CONFIG.KillAura then
        local char = LocalPlayer.Character
        if char and detectRole(LocalPlayer) == "Murderer" then
            local myHrp = char:FindFirstChild("HumanoidRootPart")
            if myHrp then
                for _, plr in ipairs(Players:GetPlayers()) do
                    if plr ~= LocalPlayer and plr.Character then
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
        local hum = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
        if hum then hum.Health = hum.MaxHealth end
    end
end)

-- Big Hitbox
RunService.Heartbeat:Connect(function()
    local char = LocalPlayer.Character
    if not char then return end
    if CONFIG.BigHitbox then
        for _, p in ipairs(char:GetDescendants()) do
            if p:IsA("BasePart") then
                if not originalSizes[p] then originalSizes[p] = {Size = p.Size, Transparency = p.Transparency} end
                p.Size = Vector3.new(8, 8, 8)
                p.Transparency = 0.3
            end
        end
    else
        for p, orig in pairs(originalSizes) do
            if p and p.Parent then 
                p.Size = orig.Size
                p.Transparency = orig.Transparency 
            end
            originalSizes[p] = nil
        end
    end
end)

-- Gun Grabber
task.spawn(function()
    while task.wait(0.3) do
        if CONFIG.GunGrabber then
            local hrp = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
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

-- Auto Shoot
RunService.Heartbeat:Connect(function()
    if not CONFIG.AutoShoot or detectRole(LocalPlayer) ~= "Sheriff" then return end
    local char = LocalPlayer.Character
    if not char then return end
    
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LocalPlayer and plr.Character and detectRole(plr) == "Murderer" then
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

--====================================================================
-- ДВИЖЕНИЕ (Noclip, Fly, Jump)
--====================================================================
UserInputService.JumpRequest:Connect(function()
    if CONFIG.InfiniteJump then
        local char = LocalPlayer.Character
        if char then
            local hum = char:FindFirstChildOfClass("Humanoid")
            if hum then hum:ChangeState(Enum.HumanoidStateType.Jumping) end
        end
    end
end)

RunService.Stepped:Connect(function()
    if not LocalPlayer.Character then return end
    if CONFIG.Noclip or CONFIG.AutoFarm or CONFIG.Fly then
        for _, p in ipairs(LocalPlayer.Character:GetDescendants()) do
            if p:IsA("BasePart") then p.CanCollide = false end
        end
    end
    if CONFIG.SpeedHack then
        local hum = LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
        if hum then hum.WalkSpeed = 50 end
    end
end)

RunService.RenderStepped:Connect(function()
    if not CONFIG.Fly then return end
    if CONFIG.AutoFarm then return end
    local hrp = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
    if not hrp then return end
    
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
end)

--====================================================================
-- АВТОФАРМ (Умный полет по горизонтали + 4 режима)
--====================================================================
task.spawn(function()
    while true do
        if CONFIG.AutoFarm then
            -- Проверка на лобби
            if isInLobby() then
                stopFarmMovement()
                currentTarget = nil
                levelFarmActive = false
                task.wait(0.5); continue
            end

            -- Режим LevelFarm (после 40 монет)
            if CONFIG.FarmMode == "LevelFarm" and levelFarmActive then
                local myRole = detectRole(LocalPlayer)
                local char = LocalPlayer.Character
                local hum = char and char:FindFirstChildOfClass("Humanoid")
                
                if not char or not hum or hum.Health <= 0 then
                    levelFarmActive = false; stopFarmMovement(); task.wait(0.5); continue
                end

                if myRole == "Murderer" then
                    local myHrp = char:FindFirstChild("HumanoidRootPart")
                    local killed = false
                    for _, plr in ipairs(Players:GetPlayers()) do
                        if plr ~= LocalPlayer and plr.Character then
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
                            if plr ~= LocalPlayer and plr.Character then
                                local thrp = plr.Character:FindFirstChild("HumanoidRootPart")
                                if thrp and myHrp then
                                    local d = (thrp.Position - myHrp.Position).Magnitude
                                    if d < nearestDist then nearestDist = d; nearestPlr = thrp end
                                end
                            end
                        end
                        if nearestPlr and myHrp then
                            local dir = (nearestPlr.Position - myHrp.Position).Unit
                            if not flyVel then 
                                flyVel = Instance.new("BodyVelocity")
                                flyVel.MaxForce = Vector3.new(10000, 0, 10000)
                                flyVel.Parent = myHrp 
                            end
                            flyVel.Velocity = Vector3.new(dir.X * CONFIG.Speed, 0, dir.Z * CONFIG.Speed)
                        end
                    else
                        stopFarmMovement()
                    end
                    task.wait(0.1); continue
                    
                elseif myRole == "Sheriff" then
                    local murderer = nil
                    for _, plr in ipairs(Players:GetPlayers()) do
                        if plr ~= LocalPlayer and plr.Character and detectRole(plr) == "Murderer" then 
                            murderer = plr.Character; break 
                        end
                    end
                    
                    if murderer then
                        local myHrp = char:FindFirstChild("HumanoidRootPart")
                        local murderHrp = murderer:FindFirstChild("HumanoidRootPart")
                        if myHrp and murderHrp then
                            local gun = nil
                            for _, tool in ipairs(char:GetChildren()) do
                                if tool:IsA("Tool") and (tool.Name:lower():find("gun") or tool.Name:lower():find("revolver")) then gun = tool; break end
                            end
                            if not gun then
                                local bp = LocalPlayer:FindFirstChild("Backpack")
                                if bp then
                                    for _, tool in ipairs(bp:GetChildren()) do
                                        if tool:IsA("Tool") and (tool.Name:lower():find("gun") or tool.Name:lower():find("revolver")) then 
                                            pcall(function() tool.Parent = char end)
                                            gun = tool; break 
                                        end
                                    end
                                end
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

            -- Обычный сбор монет
            refreshCoinCache()
            if #coinCache == 0 then
                if CONFIG.FarmMode == "LevelFarm" and CONFIG.AutoDeath and getBagCoinCount() >= CONFIG.AutoDeathBagLimit then 
                    levelFarmActive = true 
                end
                stopFarmMovement()
                task.wait(0.3); continue
            end

            local hrp = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
            if not hrp then stopFarmMovement(); currentTarget = nil; task.wait(0.2); continue end
            
            local hum = LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
            if not hum or hum.Health <= 0 then stopFarmMovement(); currentTarget = nil; task.wait(0.3); continue end

            -- Поиск убийц
            local murderers = {}
            for _, plr in ipairs(Players:GetPlayers()) do
                if plr ~= LocalPlayer and plr.Character and detectRole(plr) == "Murderer" then
                    local mhrp = plr.Character:FindFirstChild("HumanoidRootPart")
                    if mhrp then table.insert(murderers, mhrp.Position) end
                end
            end

            if currentTarget and (not currentTarget.Parent or collected[currentTarget]) then 
                currentTarget = nil; stopFarmMovement() 
            end

            -- Выбор лучшей монеты
            local best, bestDist = nil, math.huge
            for _, c in ipairs(coinCache) do
                if c.Parent and not collected[c] then
                    local d = (c.Position - hrp.Position).Magnitude
                    local tooClose = false
                    
                    if CONFIG.FarmMode == "Safe" then
                        for _, mpos in ipairs(murderers) do 
                            if (c.Position - mpos).Magnitude < CONFIG.SafeDistanceFromMurder then 
                                tooClose = true; break 
                            end 
                        end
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
            currentTarget = best

            if currentTarget then
                local dist = (currentTarget.Position - hrp.Position).Magnitude
                if dist < 4 then
                    stopFarmMovement()
                    collected[currentTarget] = true
                    currentTarget = nil
                    task.wait(0.05)
                else
                    -- ИСПРАВЛЕННЫЙ ПОЛЕТ: строго по горизонтали, чтобы не улетал вверх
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
                stopFarmMovement()
                task.wait(0.15)
            end
        else
            stopFarmMovement()
            currentTarget = nil; levelFarmActive = false
            task.wait(0.5)
        end
    end
end)

--====================================================================
-- АВТОСМЕРТЬ
--====================================================================
task.spawn(function()
    while true do
        task.wait(1)
        if CONFIG.AutoDeath and CONFIG.AutoFarm and not isInLobby() then
            if CONFIG.FarmMode == "CoinsOnly" or CONFIG.FarmMode == "LevelFarm" then task.wait(1); continue end
            local char = LocalPlayer.Character
            if char and getBagCoinCount() >= CONFIG.AutoDeathBagLimit then
                local hum = char:FindFirstChildOfClass("Humanoid")
                if hum then 
                    hum.Health = 0
                    task.wait(3)
                    collected = {} 
                end
            end
        end
    end
end)

--====================================================================
-- ANTI-AFK & ANTI-MURDERER
--====================================================================
task.spawn(function()
    while true do
        task.wait(15)
        if CONFIG.AntiAFK then
            local char = LocalPlayer.Character
            if char then
                local hum = char:FindFirstChildOfClass("Humanoid")
                if hum then 
                    hum:Move(Vector3.new(math.random(-1,1), 0, math.random(-1,1)), Vector3.new(0,0,0))
                    hum.Jump = true 
                end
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
-- ИНТЕРФЕЙС (UI)
--====================================================================
local gui = Instance.new("ScreenGui")
gui.Name = "ExsutClubUI"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.Parent = LocalPlayer:WaitForChild("PlayerGui")

-- Кнопка открытия (Центр)
local openBtn = Instance.new("TextButton")
openBtn.Size = UDim2.new(0, 50, 0, 50)
openBtn.Position = UDim2.new(0.5, -25, 0.5, -25)
openBtn.BackgroundColor3 = Color3.fromRGB(20, 20, 30)
openBtn.Text = "❄"
openBtn.TextColor3 = Color3.fromRGB(255, 50, 50)
openBtn.Font = Enum.Font.GothamBlack
openBtn.TextSize = 24
openBtn.Visible = false
openBtn.Parent = gui
Instance.new("UICorner", openBtn).CornerRadius = UDim.new(1, 0)
Instance.new("UIStroke", openBtn).Color = Color3.fromRGB(255, 50, 50)

-- Основное окно
local main = Instance.new("Frame")
main.Size = UDim2.new(0, 600, 0, 480)
main.Position = UDim2.new(0.5, -300, 0.5, -240)
main.BackgroundColor3 = Color3.fromRGB(18, 15, 22)
main.BackgroundTransparency = 0.1
main.Active = true
main.Draggable = true
main.ClipsDescendants = true
main.Parent = gui
Instance.new("UICorner", main).CornerRadius = UDim.new(0, 15)
local mainStroke = Instance.new("UIStroke", main)
mainStroke.Color = Color3.fromRGB(255, 50, 50)

-- Фон
local bgImage = Instance.new("ImageLabel")
bgImage.Size = UDim2.new(1, 0, 1, 0)
bgImage.BackgroundTransparency = 1
bgImage.Image = "rbxassetid://137540618822053"
bgImage.ImageTransparency = 0.8
bgImage.ScaleType = Enum.ScaleType.Crop
bgImage.Parent = main
Instance.new("UICorner", bgImage).CornerRadius = UDim.new(0, 15)

-- Верхняя панель
local topBar = Instance.new("Frame")
topBar.Size = UDim2.new(1, 0, 0, 40)
topBar.BackgroundColor3 = Color3.fromRGB(25, 20, 30)
topBar.BackgroundTransparency = 0.3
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

-- Сайдбар
local sidebar = Instance.new("Frame")
sidebar.Size = UDim2.new(0, 130, 1, -100)
sidebar.Position = UDim2.new(0, 0, 0, 40)
sidebar.BackgroundColor3 = Color3.fromRGB(22, 18, 26)
sidebar.BackgroundTransparency = 0.3
sidebar.Parent = main
Instance.new("UICorner", sidebar).CornerRadius = UDim.new(0, 10)
Instance.new("UIListLayout", sidebar).Padding = UDim.new(0, 5)
Instance.new("UIPadding", sidebar).PaddingTop = UDim.new(0, 10)

-- Контент (вкладки)
local content = Instance.new("Frame")
content.Size = UDim2.new(1, -140, 1, -100)
content.Position = UDim2.new(0, 130, 0, 40)
content.BackgroundTransparency = 1
content.Parent = main
Instance.new("UIPadding", content).PaddingLeft = UDim.new(0, 10)
Instance.new("UIPadding", content).PaddingTop = UDim.new(0, 5)

-- Панель Telegram (Снизу)
local bottomFrame = Instance.new("Frame", main)
bottomFrame.Size = UDim2.new(1, 0, 0, 55)
bottomFrame.Position = UDim2.new(0, 0, 1, -55)
bottomFrame.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
bottomFrame.BackgroundTransparency = 0.4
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
tgText.MouseButton1Click:Connect(function() 
    pcall(function() setclipboard("@ExsutClub") end) 
end)

-- Система вкладок
local pages = {}
local currentPage = "Farm"

local function createTab(name, icon, pageName)
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(1, -10, 0, 35)
    btn.Position = UDim2.new(0, 5, 0, 0)
    btn.BackgroundColor3 = (pageName == currentPage) and Color3.fromRGB(50, 30, 40) or Color3.fromRGB(30, 25, 35)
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
    frame.ScrollBarThickness = 2
    frame.Parent = content
    Instance.new("UIListLayout", frame).Padding = UDim.new(0, 6)
    pages[name] = frame
    return frame
end

local pageFarm = createPage("Farm")
local pageAim = createPage("Aim")
local pageLocal = createPage("Local")
local pageESP = createPage("ESP")
local pageMisc = createPage("Misc")

createTab("Farm", "💰", "Farm")
createTab("Aim", "🎯", "Aim")
createTab("Local", "🏃", "Local")
createTab("ESP", "👁", "ESP")
createTab("Misc", "⚙", "Misc")

-- Элементы UI
local function createToggle(parent, text, defaultState, callback)
    local frame = Instance.new("Frame", parent)
    frame.Size = UDim2.new(1, -10, 0, 35)
    frame.BackgroundColor3 = Color3.fromRGB(30, 25, 35)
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
    btn.BackgroundColor3 = Color3.fromRGB(40, 30, 45)
    btn.Text = text
    btn.TextColor3 = Color3.fromRGB(255, 255, 255)
    btn.Font = Enum.Font.GothamBold
    btn.TextSize = 13
    Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 6)
    btn.MouseButton1Click:Connect(callback)
end

local function createSlider(parent, text, min, max, default, callback)
    local frame = Instance.new("Frame", parent)
    frame.Size = UDim2.new(1, -10, 0, 50)
    frame.BackgroundColor3 = Color3.fromRGB(30, 25, 35)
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
            dragging = true; main.Active = false 
        end 
    end)
    UserInputService.InputEnded:Connect(function(input) 
        if input.UserInputType == Enum.UserInputType.MouseButton1 then 
            dragging = false; main.Active = true 
        end 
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

-- Заполнение вкладок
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
    if bestServer then 
        pcall(function() TeleportService:TeleportToPlaceInstance(game.PlaceId, bestServer, LocalPlayer) end) 
    else 
        pcall(function() TeleportService:Teleport(game.PlaceId, LocalPlayer) end) 
    end
end)

createButton(pageMisc, "🔄 Rejoin (текущий)", function()
    pcall(function() TeleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, LocalPlayer) end)
end)

pages["Farm"].Visible = true
print("✅ ExsutClub | Script (V77) успешно загружен! Размер: 800+ строк.")
