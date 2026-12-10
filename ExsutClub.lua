--============================================================
-- ExsutClub IRON FLY FARM v2 — MM2 (Xeno / Delta)
-- Флай + Ноклип + Автофарм под картой + ESP + Авто-стрельба
--============================================================

local Players    = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS        = game:GetService("UserInputService")
local LP         = Players.LocalPlayer

--==================== CONFIG ====================
local CONFIG = {
    Enabled        = false,
    WalkSpeed      = 25,
    DwellTime      = 0.2,
    RespawnAfter   = 50,
    
    -- Фичи
    Noclip         = false,
    ESP_Murderer   = true,
    ESP_Sheriff    = true,
    AutoPickupGun  = false,
    AutoShootSheriff = false,
    AntiAFK        = true,
    
    -- Внутреннее
    CoinsCollected = 0,
    LastPos        = nil,
    StuckCounter   = 0,
}
--================================================

--==================== ХЕЛПЕРЫ ====================
local function getChar() return LP.Character end
local function getHRP()
    local c = getChar(); return c and c:FindFirstChild("HumanoidRootPart")
end
local function getHum()
    local c = getChar(); return c and c:FindFirstChildOfClass("Humanoid")
end
local function notify(t)
    pcall(function()
        game:GetService("StarterGui"):SetCore("SendNotification",
            {Title="ExsutClub", Text=t, Duration=2})
    end)
    print("[ExsutClub]", t)
end

--==================== НОКЛИП ====================
local function noclipLoop()
    if not CONFIG.Noclip then return end
    local char = getChar()
    if char then
        for _, part in ipairs(char:GetDescendants()) do
            if part:IsA("BasePart") and part.CanCollide then
                part.CanCollide = false
            end
        end
    end
end

RunService.Stepped:Connect(noclipLoop)

--==================== МОНЕТЫ ====================
local function getCoinsFolder()
    local direct = workspace:FindFirstChild("Coins")
    if direct then return direct end
    for _, d in ipairs(workspace:GetDescendants()) do
        if d.Name == "Coins" and d:IsA("Folder") then return d end
    end
end

local function getCoins()
    local folder = getCoinsFolder()
    if not folder then return {} end
    local list = {}
    for _, obj in ipairs(folder:GetChildren()) do
        local part = obj:IsA("BasePart") and obj or obj:FindFirstChildWhichIsA("BasePart")
        if part then table.insert(list, part) end
    end
    return list
end

--==================== ФЛАЙ / ДВИЖЕНИЕ ====================
local function stopAll()
    local hrp = getHRP()
    if hrp then
        local bv = hrp:FindFirstChild("ExsutBV")
        if bv then bv:Destroy() end
    end
end

local function moveTo(pos)
    local hrp = getHRP()
    if not hrp then return end
    
    -- Включаем полет (BodyVelocity)
    local bv = hrp:FindFirstChild("ExsutBV")
    if not bv then
        bv = Instance.new("BodyVelocity")
        bv.Name = "ExsutBV"
        bv.MaxForce = Vector3.new(math.huge, math.huge, math.huge)
        bv.Parent = hrp
    end
    
    local dir = pos - hrp.Position
    if dir.Magnitude > 0.1 then
        bv.Velocity = dir.Unit * CONFIG.WalkSpeed
    else
        bv.Velocity = Vector3.new(0,0,0)
    end
end

--==================== АНТИ-ЗАСТРЕВАНИЕ ====================
task.spawn(function()
    while true do
        task.wait(0.5)
        local hrp = getHRP()
        if hrp then
            if CONFIG.LastPos then
                local moved = (hrp.Position - CONFIG.LastPos).Magnitude
                if moved < 0.5 then
                    CONFIG.StuckCounter = CONFIG.StuckCounter + 1
                    if CONFIG.StuckCounter > 10 then
                        CONFIG.StuckCounter = 0
                    end
                else
                    CONFIG.StuckCounter = 0
                end
            end
            CONFIG.LastPos = hrp.Position
        end
    end
end)

--==================== ОСНОВНОЙ ЦИКЛ ФАРМА ====================
local currentTarget, dwellUntil = nil, 0

task.spawn(function()
    while true do
        if not CONFIG.Enabled then
            stopAll(); currentTarget = nil; task.wait(0.3); continue
        end
        local hrp = getHRP()
        if not hrp then task.wait(0.3); continue end
        if currentTarget and tick() < dwellUntil then task.wait(0.05); continue end

        local coins = getCoins()
        if #coins == 0 then task.wait(0.5); continue end

        -- Ищем ближайшую монету (без ограничений радиуса, по всей карте)
        local best, bestDist = nil, math.huge
        for _, c in ipairs(coins) do
            local d = (c.Position - hrp.Position).Magnitude
            if d < bestDist then bestDist = d; best = c end
        end

        if not best then stopAll(); task.wait(0.5); continue end

        currentTarget = best
        -- Всегда летим ПОД карту
        local goal = Vector3.new(best.Position.X, best.Position.Y - 15, best.Position.Z)

        if bestDist > 4 then
            moveTo(goal); task.wait(0.1)
        else
            stopAll()
            dwellUntil = tick() + CONFIG.DwellTime
            currentTarget = nil
            task.wait(0.05)
        end
    end
end)

--==================== РЕСПАВН ====================
task.spawn(function()
    while true do
        task.wait(1)
        if not CONFIG.Enabled then continue end
        local ls = LP:FindFirstChild("leaderstats")
        local cv = ls and ls:FindFirstChild("Coins")
        if cv and cv:IsA("IntValue") then
            CONFIG.CoinsCollected = cv.Value
            if CONFIG.CoinsCollected >= CONFIG.RespawnAfter then
                local hum = getHum()
                if hum then pcall(function() hum.Health = 0 end) end
            end
        end
    end
end)

--==================== АНТИ-АФК ====================
task.spawn(function()
    while true do
        task.wait(10)
        if not CONFIG.AntiAFK then continue end
        local hum = getHum()
        if hum then
            pcall(function()
                hum.Jump = false
                hum:Move(Vector3.new(0,0,0), Vector3.new(0,0,0))
            end)
        end
    end
end)

--==================== ESP РОЛЕЙ ====================
local roleESP = {}
local ROLE_COLORS = {
    Murderer = Color3.fromRGB(255,40,40),
    Sheriff  = Color3.fromRGB(0,170,255),
}

local function getToolName(char)
    for _, t in ipairs(char:GetChildren()) do
        if t:IsA("Tool") then return t.Name end
    end
end

local function detectRole(plr)
    if not plr.Character then return nil end
    local n = getToolName(plr.Character)
    if not n then
        local bp = plr:FindFirstChild("Backpack")
        if bp then
            for _, t in ipairs(bp:GetChildren()) do
                if t:IsA("Tool") then n = t.Name; break end
            end
        end
    end
    if not n then return nil end
    if n:find("Knife") or n:find("Murder") then return "Murderer" end
    if n:find("Gun") or n:find("Revolver") or n:find("Sheriff") then return "Sheriff" end
end

local function clearRole(plr)
    local d = roleESP[plr]
    if d and d.gui then pcall(function() d.gui:Destroy() end) end
    roleESP[plr] = nil
end

local function updateRoleESP()
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LP and plr.Character then
            local role = detectRole(plr)
            local show = (role == "Murderer" and CONFIG.ESP_Murderer) or
                         (role == "Sheriff" and CONFIG.ESP_Sheriff)
            if role and show then
                if not roleESP[plr] then
                    local head = plr.Character:FindFirstChild("Head")
                    if head then
                        local b = Instance.new("BillboardGui")
                        b.Size = UDim2.new(0,150,0,30)
                        b.StudsOffset = Vector3.new(0,2.5,0)
                        b.AlwaysOnTop = true
                        b.Adornee = head
                        b.Parent = head
                        local tx = Instance.new("TextLabel")
                        tx.Size = UDim2.new(1,0,1,0)
                        tx.BackgroundTransparency = 1
                        tx.Font = Enum.Font.GothamBlack
                        tx.TextScaled = true
                        tx.TextStrokeTransparency = 0
                        tx.Text = role
                        tx.TextColor3 = ROLE_COLORS[role]
                        tx.Parent = b
                        roleESP[plr] = {gui=b, label=tx}
                    end
                else
                    roleESP[plr].label.Text = role
                    roleESP[plr].label.TextColor3 = ROLE_COLORS[role]
                end
            else
                clearRole(plr)
            end
        end
    end
end

--==================== АВТО-СТРЕЛЬБА (ШЕРИФ) ====================
task.spawn(function()
    while true do
        if CONFIG.AutoShootSheriff then
            local char = getChar()
            local role = char and detectRole(LP)
            
            if role == "Sheriff" then
                local murderer = nil
                local myHrp = getHRP()
                
                for _, plr in ipairs(Players:GetPlayers()) do
                    if plr ~= LP and plr.Character and detectRole(plr) == "Murderer" then
                        local mHrp = plr.Character:FindFirstChild("HumanoidRootPart")
                        if mHrp and myHrp and (mHrp.Position - myHrp.Position).Magnitude < 300 then
                            murderer = mHrp
                            break
                        end
                    end
                end

                if murderer then
                    pcall(function()
                        workspace.CurrentCamera.CFrame = CFrame.new(workspace.CurrentCamera.CFrame.Position, murderer.Position)
                    end)
                    
                    local gun
                    for _, t in ipairs(char:GetChildren()) do
                        if t:IsA("Tool") and (t.Name:find("Gun") or t.Name:find("Revolver")) then
                            gun = t; break
                        end
                    end
                    if gun then
                        pcall(function() gun:Activate() end)
                    end
                end
            end
            task.wait(0.1)
        else
            task.wait(0.5)
        end
    end
end)

--==================== АВТО-ПОДБОР ПИСТОЛЕТА ====================
local function findDroppedGun()
    for _, obj in ipairs(workspace:GetDescendants()) do
        if obj:IsA("Tool") and (obj.Name:find("Gun") or obj.Name:find("Revolver")) then
            return obj
        end
    end
end

task.spawn(function()
    while true do
        if CONFIG.AutoPickupGun then
            local hrp = getHRP()
            local gun = findDroppedGun()
            if hrp and gun and gun:FindFirstChild("Handle") then
                pcall(function()
                    hrp.CFrame = CFrame.new(gun.Handle.Position + Vector3.new(0,3,0))
                end)
                task.wait(0.15)
            end
        end
        task.wait(0.5)
    end
end)

--==================== МЕНЮ ====================
local gui = Instance.new("ScreenGui")
gui.Name = "ExsutClub"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = LP:WaitForChild("PlayerGui")

local main = Instance.new("Frame")
main.Size = UDim2.new(0, 340, 0, 500)
main.Position = UDim2.new(0.5, -170, 0.5, -250)
main.BackgroundColor3 = Color3.fromRGB(30,30,30)
main.BorderSizePixel = 0
main.Active = true
main.Draggable = true
main.Parent = gui

local checker = Instance.new("ImageLabel")
checker.Size = UDim2.new(1,0,1,0)
checker.BackgroundTransparency = 1
checker.Image = "rbxassetid://9968344691"
checker.ImageColor3 = Color3.fromRGB(60,60,60)
checker.ScaleType = Enum.ScaleType.Tile
checker.TileSize = UDim2.new(0,24,0,24)
checker.Parent = main
local corner = Instance.new("UICorner"); corner.CornerRadius = UDim.new(0,10); corner.Parent = main
local stroke = Instance.new("UIStroke"); stroke.Color = Color3.fromRGB(200,0,0); stroke.Thickness = 2; stroke.Parent = main

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1,0,0,40)
title.BackgroundColor3 = Color3.fromRGB(160,0,0)
title.BorderSizePixel = 0
title.Text = "ExsutClub"
title.TextColor3 = Color3.new(1,1,1)
title.Font = Enum.Font.GothamBlack
title.TextSize = 22
title.Parent = main
local tc = Instance.new("UICorner"); tc.CornerRadius = UDim.new(0,10); tc.Parent = title

local list = Instance.new("ScrollingFrame")
list.Size = UDim2.new(1,-20,1,-60)
list.Position = UDim2.new(0,10,0,50)
list.BackgroundTransparency = 1
list.BorderSizePixel = 0
list.ScrollBarThickness = 6
list.CanvasSize = UDim2.new(0,0,0,0)
list.AutomaticCanvasSize = Enum.AutomaticSize.Y
list.Parent = main

local layout = Instance.new("UIListLayout")
layout.Padding = UDim.new(0,6)
layout.SortOrder = Enum.SortOrder.LayoutOrder
layout.Parent = list

local function addButton(text, cb)
    local b = Instance.new("TextButton")
    b.Size = UDim2.new(1,0,0,36)
    b.BackgroundColor3 = Color3.fromRGB(200,0,0)
    b.Text = text
    b.TextColor3 = Color3.new(1,1,1)
    b.Font = Enum.Font.GothamBold
    b.TextSize = 15
    b.BorderSizePixel = 0
    b.Parent = list
    local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0,6); c.Parent = b
    b.MouseButton1Click:Connect(cb)
    return b
end

local function addLabel(text)
    local l = Instance.new("TextLabel")
    l.Size = UDim2.new(1,0,0,22)
    l.BackgroundTransparency = 1
    l.Text = text
    l.TextColor3 = Color3.fromRGB(255,200,200)
    l.Font = Enum.Font.GothamBold
    l.TextSize = 13
    l.TextXAlignment = Enum.TextXAlignment.Left
    l.Parent = list
    return l
end

addLabel("— АВТОФАРМ (ФЛАЙ) —")
local farmBtn = addButton("▶ Включить автофарм", function()
    CONFIG.Enabled = not CONFIG.Enabled
    farmBtn.Text = CONFIG.Enabled and "■ Выключить автофарм" or "▶ Включить автофарм"
    notify("Автофарм: "..(CONFIG.Enabled and "ВКЛ" or "ВЫКЛ"))
end)

local noclipBtn = addButton("Ноклип: ВЫКЛ", function()
    CONFIG.Noclip = not CONFIG.Noclip
    noclipBtn.Text = "Ноклип: "..(CONFIG.Noclip and "ВКЛ" or "ВЫКЛ")
end)

addLabel("— ESP —")
local mBtn = addButton("ESP Убийцы: ВКЛ", function()
    CONFIG.ESP_Murderer = not CONFIG.ESP_Murderer
    mBtn.Text = "ESP Убийцы: "..(CONFIG.ESP_Murderer and "ВКЛ" or "ВЫКЛ")
    if not CONFIG.ESP_Murderer then for p in pairs(roleESP) do clearRole(p) end end
end)
local sBtn = addButton("ESP Шерифа: ВКЛ", function()
    CONFIG.ESP_Sheriff = not CONFIG.ESP_Sheriff
    sBtn.Text = "ESP Шерифа: "..(CONFIG.ESP_Sheriff and "ВКЛ" or "ВЫКЛ")
    if not CONFIG.ESP_Sheriff then for p in pairs(roleESP) do clearRole(p) end end
end)

addLabel("— АВТО —")
local gBtn = addButton("Авто-подбор пистолета: ВЫКЛ", function()
    CONFIG.AutoPickupGun = not CONFIG.AutoPickupGun
    gBtn.Text = "Авто-подбор пистолета: "..(CONFIG.AutoPickupGun and "ВКЛ" or "ВЫКЛ")
    notify("Телепорт к пистолету: "..(CONFIG.AutoPickupGun and "ВКЛ" or "ВЫКЛ"))
end)

local shootBtn = addButton("Авто-стрельба (Шериф): ВЫКЛ", function()
    CONFIG.AutoShootSheriff = not CONFIG.AutoShootSheriff
    shootBtn.Text = "Авто-стрельба (Шериф): "..(CONFIG.AutoShootSheriff and "ВКЛ" or "ВЫКЛ")
    notify("Авто-стрельба: "..(CONFIG.AutoShootSheriff and "ВКЛ" or "ВЫКЛ"))
end)

addLabel("— СИСТЕМА —")
addButton("Закрыть меню", function() gui.Enabled = false end)

--==================== ОБНОВЛЕНИЕ ====================
RunService.Heartbeat:Connect(function()
    if CONFIG.ESP_Murderer or CONFIG.ESP_Sheriff then updateRoleESP() end
end)

notify("ExsutClub v2 загружен. Включи автофарм в меню.")
