--============================================================
-- ExsutClub V62 | FIXED UI (Кнопки на месте)
--============================================================
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local TeleportService = game:GetService("TeleportService")
local TweenService = game:GetService("TweenService")
local LP = Players.LocalPlayer

local CONFIG = {
    AutoFarm = false,
    FarmMode = 2,
    Speed = 45,
    ESP_Roles = true,
    ESP_Coins = true,
    AimbotSheriff = false,
    AimbotMurderer = false,
    GodMode = false,
    AntiAFK = true,
    AntiMurderer = true,
    AutoReconnect = true,
    Fly = false,
    SpeedHack = false,
    Noclip = true,
    InfiniteJump = false,
    KillAura = false,
    BigHitbox = false,
    GunGrabber = false,
    RoleNotifier = true,
    AutoDeath = true,
}

local collected = {}
local highlights = {}
local coinHighlights = {}
local roleCache = {}
local flyVel = nil
local currentTarget = nil
local nextTarget = nil
local originalSizes = {}
local isDead = false

-- 1. Проверка на лобби
local function isInLobby()
    local gui = LP:FindFirstChild("PlayerGui")
    if not gui then return true end
    for _, v in ipairs(gui:GetDescendants()) do
        if v:IsA("TextLabel") and (v.Text:find("Игра начинается") or v.Text:find("Waiting for your turn")) then
            return true
        end
    end
    return false
end

-- 2. Поиск монет
local function getCoins()
    local list = {}
    if #collected > 500 then collected = {} end
    for _, obj in ipairs(workspace:GetDescendants()) do
        if (obj.Name == "Coin_Server" or obj.Name == "MainCoin" or obj.Name == "Coin") and obj:IsA("BasePart") then
            if not collected[obj] then table.insert(list, obj) end
        end
    end
    return list
end

-- 3. Определение роли
local function detectRole(plr)
    if not plr.Character then return "Innocent" end
    local attrRole = plr:GetAttribute("Role") or plr.Character:GetAttribute("Role")
    if attrRole then
        local roleStr = tostring(attrRole):lower()
        if roleStr:find("murder") or roleStr:find("kill") then return "Murderer" end
        if roleStr:find("sheriff") or roleStr:find("police") then return "Sheriff" end
    end
    for _, container in ipairs({plr.Character, plr:FindFirstChild("Backpack")}) do
        if container then
            for _, t in ipairs(container:GetChildren()) do
                if t:IsA("Tool") then
                    local name = t.Name:lower()
                    if name:find("knife") or name:find("sword") then return "Murderer" end
                    if name:find("gun") or name:find("revolver") then return "Sheriff" end
                end
            end
        end
    end
    return "Innocent"
end

-- 4. ESP Ролей
local function updateESP()
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LP and plr.Character then
            local role = detectRole(plr)
            if roleCache[plr] ~= role then roleCache[plr] = role end
            if CONFIG.ESP_Roles then
                local show = (role == "Murderer" or role == "Sheriff")
                if show then
                    if not highlights[plr] then
                        local hl = Instance.new("Highlight")
                        hl.Adornee = plr.Character
                        hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
                        hl.Parent = plr.Character
                        highlights[plr] = hl
                    end
                    local hl = highlights[plr]
                    if role == "Murderer" then
                        hl.FillColor = Color3.fromRGB(255, 0, 0)
                        hl.OutlineColor = Color3.fromRGB(255, 100, 100)
                    elseif role == "Sheriff" then
                        hl.FillColor = Color3.fromRGB(0, 170, 255)
                        hl.OutlineColor = Color3.fromRGB(100, 200, 255)
                    end
                else
                    if highlights[plr] then highlights[plr]:Destroy(); highlights[plr] = nil end
                end
            else
                if highlights[plr] then highlights[plr]:Destroy(); highlights[plr] = nil end
            end
        end
    end
end

-- 5. ESP Монет
local function updateCoinESP()
    if CONFIG.ESP_Coins then
        local coins = getCoins()
        for _, coin in ipairs(coins) do
            if not coinHighlights[coin] then
                local hl = Instance.new("Highlight")
                hl.Adornee = coin
                hl.FillColor = Color3.fromRGB(255, 215, 0)
                hl.OutlineColor = Color3.fromRGB(255, 255, 255)
                hl.FillTransparency = 0.3
                hl.OutlineTransparency = 0.5
                hl.Parent = coin
                coinHighlights[coin] = hl
            end
        end
    else
        for coin, hl in pairs(coinHighlights) do
            if hl then hl:Destroy() end
        end
        coinHighlights = {}
    end
end

task.spawn(function()
    while task.wait(0.5) do
        updateESP()
        updateCoinESP()
    end
end)

-- 6. Уведомитель ролей
local notified = false
RunService.Heartbeat:Connect(function()
    if not CONFIG.RoleNotifier or notified then return end
    local char = LP.Character
    if char then
        local role = detectRole(LP)
        if role == "Murderer" then
            game:GetService("StarterGui"):SetCore("SendNotification", {Title = "🔪 Ты Убийца!", Text = "Убей всех!", Duration = 5})
            notified = true
        elseif role == "Sheriff" then
            game:GetService("StarterGui"):SetCore("SendNotification", {Title = "🔫 Ты Шериф!", Text = "Найди Убийцу!", Duration = 5})
            notified = true
        end
    end
end)

LP.CharacterAdded:Connect(function()
    task.wait(1)
    notified = false
    roleCache = {}
    collected = {}
    currentTarget = nil
    if flyVel then flyVel:Destroy(); flyVel = nil end
end)

-- 7. Аимбот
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

-- 8. Kill Aura
RunService.Heartbeat:Connect(function()
    if not CONFIG.KillAura then return end
    local char = LP.Character
    if not char then return end
    local role = detectRole(LP)
    if role ~= "Murderer" then return end
    local myHrp = char:FindFirstChild("HumanoidRootPart")
    if not myHrp then return end
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LP and plr.Character then
            local thrp = plr.Character:FindFirstChild("HumanoidRootPart")
            if thrp and (thrp.Position - myHrp.Position).Magnitude < 20 then
                local knife = nil
                for _, tool in ipairs(char:GetChildren()) do
                    if tool:IsA("Tool") and (tool.Name:lower():find("knife") or tool.Name:lower():find("sword")) then
                        knife = tool
                        break
                    end
                end
                if knife then
                    pcall(function() knife:Activate() end)
                end
            end
        end
    end
end)

-- 9. Режим Бога
RunService.Heartbeat:Connect(function()
    if not CONFIG.GodMode then return end
    local hum = LP.Character and LP.Character:FindFirstChildOfClass("Humanoid")
    if hum then hum.Health = hum.MaxHealth end
end)

-- 10. Big Hitbox
RunService.Heartbeat:Connect(function()
    if CONFIG.BigHitbox then
        local char = LP.Character
        if char then
            for _, p in ipairs(char:GetDescendants()) do
                if p:IsA("BasePart") then
                    if not originalSizes[p] then originalSizes[p] = p.Size end
                    p.Size = Vector3.new(8, 8, 8)
                    p.Transparency = 0.3
                end
            end
        end
    end
end)

-- 11. Gun Grabber
task.spawn(function()
    while true do
        task.wait(0.3)
        if CONFIG.GunGrabber then
            local hrp = LP.Character and LP.Character:FindFirstChild("HumanoidRootPart")
            if hrp then
                for _, obj in ipairs(workspace:GetDescendants()) do
                    if obj:IsA("Tool") and (obj.Name:lower():find("gun") or obj.Name:lower():find("revolver")) then
                        if obj:FindFirstChild("Handle") then
                            hrp.CFrame = obj.Handle.CFrame + Vector3.new(0, 3, 0)
                            break
                        end
                    end
                end
            end
        end
    end
end)

-- 12. Infinite Jump
UIS.JumpRequest:Connect(function()
    if CONFIG.InfiniteJump then
        local char = LP.Character
        if char then
            local hum = char:FindFirstChildOfClass("Humanoid")
            if hum then hum:ChangeState(Enum.HumanoidStateType.Jumping) end
        end
    end
end)

-- 13. Ноклип + Speed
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

-- 14. Fly
local manualVel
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
    if UIS:IsKeyDown(Enum.KeyCode.Space) then dir = dir + Vector3.new(0,1,0) end
    if UIS:IsKeyDown(Enum.KeyCode.LeftControl) then dir = dir - Vector3.new(0,1,0) end
    manualVel.Velocity = dir.Magnitude > 0 and dir.Unit * 50 or Vector3.new(0,0,0)
end)

-- 15. АВТОФАРМ
task.spawn(function()
    while true do
        if CONFIG.AutoFarm then
            if isInLobby() then task.wait(1); continue end

            local coins = getCoins()
            if #coins == 0 then task.wait(0.5); continue end

            local hrp = LP.Character and LP.Character:FindFirstChild("HumanoidRootPart")
            if hrp then
                if currentTarget and (not currentTarget.Parent or collected[currentTarget]) then
                    currentTarget = nextTarget
                    nextTarget = nil
                    if flyVel then flyVel:Destroy(); flyVel = nil end
                end

                if not currentTarget then
                    local best, dist = nil, math.huge
                    for _, c in ipairs(coins) do
                        local d = (c.Position - hrp.Position).Magnitude
                        if d < dist then dist = d; best = c end
                    end
                    if best then currentTarget = best end
                end

                if currentTarget and not nextTarget then
                    for _, c in ipairs(coins) do
                        if c ~= currentTarget and not collected[c] then
                            nextTarget = c
                            break
                        end
                    end
                end

                if currentTarget then
                    local dist = (currentTarget.Position - hrp.Position).Magnitude
                    if CONFIG.FarmMode == 1 then
                        if dist > 3 then
                            hrp.CFrame = CFrame.new(currentTarget.Position + Vector3.new(0, 2, 0))
                            task.wait(0.15)
                        else
                            collected[currentTarget] = true
                            currentTarget = nil
                            task.wait(0.1)
                        end
                    elseif CONFIG.FarmMode == 2 then
                        if dist < 3 then
                            if flyVel then flyVel:Destroy(); flyVel = nil end
                            task.wait(0.15)
                            collected[currentTarget] = true
                            currentTarget = nil
                        else
                            if not flyVel then
                                flyVel = Instance.new("BodyVelocity")
                                flyVel.MaxForce = Vector3.new(math.huge, math.huge, math.huge)
                                flyVel.Parent = hrp
                            end
                            local targetVel = (currentTarget.Position - hrp.Position).Unit * CONFIG.Speed
                            if dist < 10 then
                                targetVel = targetVel * (dist / 10)
                            end
                            flyVel.Velocity = targetVel
                            task.wait(0.05)
                        end
                    elseif CONFIG.FarmMode == 3 then
                        if dist > 5 then
                            local underPos = currentTarget.Position - Vector3.new(0, 20, 0)
                            hrp.CFrame = CFrame.new(underPos)
                            task.wait(0.1)
                        else
                            hrp.CFrame = CFrame.new(currentTarget.Position + Vector3.new(0, -5, 0))
                            task.wait(0.1)
                            if dist < 3 then
                                collected[currentTarget] = true
                                currentTarget = nil
                            end
                        end
                    end
                else
                    if flyVel then flyVel.Velocity = Vector3.new(0,0,0) end
                    task.wait(0.2)
                end
            else task.wait(0.2) end
        else
            if flyVel then flyVel:Destroy(); flyVel = nil end
            task.wait(0.5)
        end
    end
end)

-- 16. АВТО-СМЕРТЬ
task.spawn(function()
    while true do
        task.wait(1)
        if CONFIG.AutoDeath and CONFIG.AutoFarm and not isInLobby() then
            local bagCount = LP:GetAttribute("BagCount") or 0
            if bagCount >= 40 then
                local hum = LP.Character and LP.Character:FindFirstChildOfClass("Humanoid")
                if hum then hum.Health = 0 end
                task.wait(3)
                collected = {}
            end
        end
    end
end)

-- 17. Анти-АФК
task.spawn(function()
    while true do
        task.wait(60)
        if CONFIG.AntiAFK then
            local hum = LP.Character and LP.Character:FindFirstChildOfClass("Humanoid")
            if hum then hum:Move(Vector3.new(math.random(-1,1), 0, math.random(-1,1)), Vector3.new(0,0,0)) end
        end
    end
end)

-- 18. Анти-Мардер
RunService.Heartbeat:Connect(function()
    if not CONFIG.AntiMurderer then return end
    local myRole = detectRole(LP)
    if myRole == "Innocent" then
        for _, plr in ipairs(Players:GetPlayers()) do
            if plr ~= LP and plr.Character then
                local role = detectRole(plr)
                if role == "Murderer" then
                    local myHrp = LP.Character and LP.Character:FindFirstChild("HumanoidRootPart")
                    local murderHrp = plr.Character:FindFirstChild("HumanoidRootPart")
                    if myHrp and murderHrp then
                        local dist = (myHrp.Position - murderHrp.Position).Magnitude
                        if dist < 10 then
                            local escapeDir = (myHrp.Position - murderHrp.Position).Unit
                            myHrp.CFrame = myHrp.CFrame + escapeDir * 5
                        end
                    end
                end
            end
        end
    end
end)

-- 19. Авто-Реконнект
LP.OnTeleport:Connect(function()
    if CONFIG.AutoReconnect then
        task.wait(5)
        pcall(function() TeleportService:Teleport(game.PlaceId, LP) end)
    end
end)

-- 20. UI
local gui = Instance.new("ScreenGui")
gui.Name = "ExsutClubUI"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.Parent = LP:WaitForChild("PlayerGui")

local openBtn = Instance.new("TextButton")
openBtn.Size = UDim2.new(0, 220, 0, 45)
openBtn.Position = UDim2.new(0.5, -110, 0, 20)
openBtn.BackgroundColor3 = Color3.fromRGB(15, 15, 25)
openBtn.Text = "❄ EXSUT CLUB ❄"
openBtn.TextColor3 = Color3.fromRGB(0, 170, 255)
openBtn.Font = Enum.Font.GothamBlack
openBtn.TextSize = 18
openBtn.Visible = false
openBtn.Parent = gui
Instance.new("UICorner", openBtn).CornerRadius = UDim.new(0, 10)
local sStroke = Instance.new("UIStroke", openBtn)
sStroke.Color = Color3.fromRGB(0, 170, 255)
sStroke.Thickness = 2

local main = Instance.new("Frame")
main.Size = UDim2.new(0, 600, 0, 500)
main.Position = UDim2.new(0.5, -300, 0.5, -250)
main.BackgroundColor3 = Color3.fromRGB(15, 15, 25)
main.BackgroundTransparency = 0.1
main.Active = true
main.Draggable = true
main.ClipsDescendants = true
main.Parent = gui
Instance.new("UICorner", main).CornerRadius = UDim.new(0, 15)
local mainStroke = Instance.new("UIStroke", main)
mainStroke.Color = Color3.fromRGB(0, 170, 255)
mainStroke.Thickness = 2

local bgImage = Instance.new("ImageLabel")
bgImage.Size = UDim2.new(1, 0, 1, 0)
bgImage.BackgroundTransparency = 1
bgImage.Image = "rbxassetid://137540618822053"
bgImage.ImageTransparency = 0.3
bgImage.ScaleType = Enum.ScaleType.Crop
bgImage.Parent = main

local bgDark = Instance.new("Frame")
bgDark.Size = UDim2.new(1, 0, 1, 0)
bgDark.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
bgDark.BackgroundTransparency = 0.4
bgDark.Parent = main

local topBar = Instance.new("Frame")
topBar.Size = UDim2.new(1, 0, 0, 50)
topBar.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
topBar.BackgroundTransparency = 0.5
topBar.Parent = main
Instance.new("UICorner", topBar).CornerRadius = UDim.new(0, 15)

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, -80, 1, 0)
title.BackgroundTransparency = 1
title.Text = "❄ EXSUT CLUB | V62"
title.TextColor3 = Color3.fromRGB(0, 170, 255)
title.Font = Enum.Font.GothamBlack
title.TextSize = 20
title.TextXAlignment = Enum.TextXAlignment.Left
title.Position = UDim2.new(0, 15, 0, 0)
title.Parent = topBar

local closeBtn = Instance.new("TextButton")
closeBtn.Size = UDim2.new(0, 35, 0, 35)
closeBtn.Position = UDim2.new(1, -45, 0, 7)
closeBtn.BackgroundColor3 = Color3.fromRGB(255, 50, 50)
closeBtn.Text = "✕"
closeBtn.TextColor3 = Color3.new(1,1,1)
closeBtn.Font = Enum.Font.GothamBold
closeBtn.TextSize = 18
closeBtn.Parent = topBar
Instance.new("UICorner", closeBtn).CornerRadius = UDim.new(0, 8)

closeBtn.MouseButton1Click:Connect(function() 
    main.Visible = false
    openBtn.Visible = true
end)
openBtn.MouseButton1Click:Connect(function() 
    main.Visible = true
    openBtn.Visible = false
end)

local sideBar = Instance.new("Frame")
sideBar.Size = UDim2.new(0, 150, 1, -80)
sideBar.Position = UDim2.new(0, 10, 0, 60)
sideBar.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
sideBar.BackgroundTransparency = 0.5
sideBar.Parent = main
Instance.new("UICorner", sideBar).CornerRadius = UDim.new(0, 10)

local sideList = Instance.new("UIListLayout", sideBar)
sideList.Padding = UDim.new(0, 8)
sideList.HorizontalAlignment = Enum.HorizontalAlignment.Center

local content = Instance.new("Frame")
content.Size = UDim2.new(1, -180, 1, -95)
content.Position = UDim2.new(0, 170, 0, 60)
content.BackgroundTransparency = 1
content.Parent = main

-- Функция для создания вкладок (правильная привязка к content)
local tabs = {}
local function createTab(name)
    local tab = Instance.new("Frame", content) -- ВАЖНО: parent = content
    tab.Size = UDim2.new(1, 0, 1, 0)
    tab.BackgroundTransparency = 1
    tab.Visible = false
    local layout = Instance.new("UIListLayout", tab)
    layout.Padding = UDim.new(0, 8)
    layout.SortOrder = Enum.SortOrder.LayoutOrder
    tabs[name] = tab
    return tab
end

-- Функция создания переключателя
local function createToggle(parent, text, defaultState, callback)
    local frame = Instance.new("Frame", parent)
    frame.Size = UDim2.new(1, 0, 0, 40)
    frame.BackgroundColor3 = Color3.fromRGB(30, 30, 45)
    frame.BackgroundTransparency = 0.3
    frame.Parent = parent
    Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 8)
    
    local lbl = Instance.new("TextLabel", frame)
    lbl.Size = UDim2.new(0, 200, 1, 0)
    lbl.BackgroundTransparency = 1
    lbl.Text = text
    lbl.TextColor3 = Color3.fromRGB(220, 220, 220)
    lbl.Font = Enum.Font.Gotham
    lbl.TextSize = 14
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.Position = UDim2.new(0, 10, 0, 0)
    
    local btn = Instance.new("TextButton", frame)
    btn.Size = UDim2.new(0, 60, 0, 28)
    btn.Position = UDim2.new(1, -70, 0.5, -14)
    btn.BackgroundColor3 = defaultState and Color3.fromRGB(0, 170, 255) or Color3.fromRGB(60, 60, 60)
    btn.Text = defaultState and "ВКЛ" or "ВЫКЛ"
    btn.TextColor3 = Color3.new(1,1,1)
    btn.Font = Enum.Font.GothamBold
    btn.TextSize = 12
    btn.Parent = frame
    Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 6)
    
    btn.MouseButton1Click:Connect(function()
        defaultState = not defaultState
        btn.BackgroundColor3 = defaultState and Color3.fromRGB(0, 170, 255) or Color3.fromRGB(60, 60, 60)
        btn.Text = defaultState and "ВКЛ" or "ВЫКЛ"
        callback(defaultState)
    end)
end

-- Функция создания ползунка
local function createSlider(parent, text, min, max, default, callback)
    local frame = Instance.new("Frame", parent)
    frame.Size = UDim2.new(1, 0, 0, 55)
    frame.BackgroundColor3 = Color3.fromRGB(30, 30, 45)
    frame.BackgroundTransparency = 0.3
    frame.Parent = parent
    Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 8)
    
    local lbl = Instance.new("TextLabel", frame)
    lbl.Size = UDim2.new(1, -20, 0, 20)
    lbl.Position = UDim2.new(0, 10, 0, 5)
    lbl.BackgroundTransparency = 1
    lbl.Text = text..": "..default
    lbl.TextColor3 = Color3.fromRGB(220, 220, 220)
    lbl.Font = Enum.Font.Gotham
    lbl.TextSize = 13
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.Parent = frame

    local bar = Instance.new("Frame", frame)
    bar.Size = UDim2.new(1, -20, 0, 6)
    bar.Position = UDim2.new(0, 10, 0, 30)
    bar.BackgroundColor3 = Color3.fromRGB(60, 60, 60)
    bar.Parent = frame
    Instance.new("UICorner", bar).CornerRadius = UDim.new(1, 0)

    local fill = Instance.new("Frame", bar)
    fill.Size = UDim2.new((default - min)/(max - min), 0, 1, 0)
    fill.BackgroundColor3 = Color3.fromRGB(0, 170, 255)
    fill.Parent = bar
    Instance.new("UICorner", fill).CornerRadius = UDim.new(1, 0)

    local knob = Instance.new("Frame", bar)
    knob.Size = UDim2.new(0, 16, 0, 16)
    knob.Position = UDim2.new((default - min)/(max - min), -8, 0.5, -8)
    knob.BackgroundColor3 = Color3.new(1,1,1)
    knob.Parent = bar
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
            local mouseX = UIS:GetMouseLocation().X
            local barAbsX = bar.AbsolutePosition.X
            local barAbsW = bar.AbsoluteSize.X
            local pct = math.clamp((mouseX - barAbsX) / barAbsW, 0, 1)
            fill.Size = UDim2.new(pct, 0, 1, 0)
            knob.Position = UDim2.new(pct, -8, 0.5, -8)
            local val = math.floor(min + (max - min) * pct)
            lbl.Text = text..": "..val
            callback(val)
        end
    end)
end

-- Создание вкладок
local tabFarm = createTab("Фарм")
createToggle(tabFarm, "💰 Авто Фарм", false, function(s) CONFIG.AutoFarm = s end)
createSlider(tabFarm, "⚡ Скорость", 10, 100, 45, function(val) CONFIG.Speed = val end)
createToggle(tabFarm, "🛡️ Анти-АФК", true, function(s) CONFIG.AntiAFK = s end)
createToggle(tabFarm, "🛡️ Анти-Мардер", true, function(s) CONFIG.AntiMurderer = s end)
createToggle(tabFarm, "💀 Авто-Смерть (40 монет)", true, function(s) CONFIG.AutoDeath = s end)

local tabVisual = createTab("Визуал")
createToggle(tabVisual, "👁️ Роль ESP", true, function(s) CONFIG.ESP_Roles = s end)
createToggle(tabVisual, "💰 Монеты ESP", true, function(s) CONFIG.ESP_Coins = s end)
createToggle(tabVisual, "🎯 Аим (Убийца)", false, function(s) CONFIG.AimbotMurderer = s end)
createToggle(tabVisual, "🎯 Аим (Шериф)", false, function(s) CONFIG.AimbotSheriff = s end)
createToggle(tabVisual, "🌀 Fly + Noclip", false, function(s) CONFIG.Fly = s end)

local tabMisc = createTab("Миск")
createToggle(tabMisc, "🛡️ Режим Бога", false, function(s) CONFIG.GodMode = s end)
createToggle(tabMisc, "🏃 Speed Hack", false, function(s) CONFIG.SpeedHack = s end)
createToggle(tabMisc, "🔔 Уведомитель роли", true, function(s) CONFIG.RoleNotifier = s end)
createToggle(tabMisc, "🔄 Авто-Реконнект", true, function(s) CONFIG.AutoReconnect = s end)
createToggle(tabMisc, "📦 Большой Хитбокс", false, function(s) CONFIG.BigHitbox = s end)
createToggle(tabMisc, "🔫 Gun Grabber", false, function(s) CONFIG.GunGrabber = s end)
createToggle(tabMisc, "🦘 Бесконечный прыжок", false, function(s) CONFIG.InfiniteJump = s end)
createToggle(tabMisc, "🔪 Kill Aura", false, function(s) CONFIG.KillAura = s end)

local hopBtn = Instance.new("TextButton", tabMisc)
hopBtn.Size = UDim2.new(1, 0, 0, 40)
hopBtn.BackgroundColor3 = Color3.fromRGB(0, 170, 255)
hopBtn.Text = "🌐 Сменить сервер"
hopBtn.TextColor3 = Color3.new(1,1,1)
hopBtn.Font = Enum.Font.GothamBold
hopBtn.TextSize = 14
hopBtn.Parent = tabMisc
Instance.new("UICorner", hopBtn).CornerRadius = UDim.new(0, 8)
hopBtn.MouseButton1Click:Connect(function()
    pcall(function() TeleportService:Teleport(game.PlaceId, LP) end)
end)

-- Нижняя панель
local bottomFrame = Instance.new("Frame", main)
bottomFrame.Size = UDim2.new(1, 0, 0, 55)
bottomFrame.Position = UDim2.new(0, 0, 1, -55)
bottomFrame.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
bottomFrame.BackgroundTransparency = 0.5
bottomFrame.Parent = main
Instance.new("UICorner", bottomFrame).CornerRadius = UDim.new(0, 15)

local avatar = Instance.new("ImageLabel", bottomFrame)
avatar.Size = UDim2.new(0, 40, 0, 40)
avatar.Position = UDim2.new(0, 10, 0.5, -20)
avatar.BackgroundTransparency = 1
avatar.Image = "rbxassetid://137540618822053"
avatar.Parent = bottomFrame
Instance.new("UICorner", avatar).CornerRadius = UDim.new(1, 0)

local tgText = Instance.new("TextLabel", bottomFrame)
tgText.Size = UDim2.new(1, -60, 1, 0)
tgText.Position = UDim2.new(0, 60, 0, 0)
tgText.BackgroundTransparency = 1
tgText.Text = "📱 Telegram: @ExsutClub"
tgText.TextColor3 = Color3.fromRGB(0, 170, 255)
tgText.Font = Enum.Font.GothamBold
tgText.TextSize = 14
tgText.TextXAlignment = Enum.TextXAlignment.Left
tgText.Parent = bottomFrame
tgText.MouseButton1Click:Connect(function() 
    pcall(function() setclipboard("@ExsutClub") end) 
end)

-- Кнопки навигации
local function addSideBtn(text, frameToOpen)
    local b = Instance.new("TextButton", sideBar)
    b.Size = UDim2.new(0, 130, 0, 35)
    b.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
    b.BackgroundTransparency = 0.5
    b.Text = text
    b.TextColor3 = Color3.fromRGB(0, 170, 255)
    b.Font = Enum.Font.GothamBold
    b.TextSize = 13
    b.Parent = sideBar
    Instance.new("UICorner", b).CornerRadius = UDim.new(0, 8)
    b.MouseButton1Click:Connect(function()
        for _, tab in pairs(tabs) do tab.Visible = false end
        frameToOpen.Visible = true
    end)
end

addSideBtn("💰 Фарм", tabFarm)
addSideBtn("👁️ Визуал", tabVisual)
addSideBtn("⚙️ Миск", tabMisc)

tabFarm.Visible = true

print("✅ ExsutClub V62 загружен! Кнопки на месте.")
