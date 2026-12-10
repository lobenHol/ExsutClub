--============================================================
-- ExsutClub IRON FARM v1 — MM2 (Xeno / Delta)
-- Меню + Железный автофарм + ESP + Авто-подбор пистолета
--============================================================

local Players    = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS        = game:GetService("UserInputService")
local LP         = Players.LocalPlayer

--==================== CONFIG ====================
local CONFIG = {
    Enabled        = false,
    Radius         = 30,
    WalkSpeed      = 25,
    ArriveDist     = 4,
    DwellTime      = 0.25,
    RespawnAfter   = 50,
    UnderMap       = false,
    CoinsCollected = 0,
    LastPos        = nil,
    StuckCounter   = 0,
    ESP_Murderer   = true,
    ESP_Sheriff    = true,
    AutoPickupGun  = true,
    AntiAFK        = true,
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

--==================== ДВИЖЕНИЕ ====================
local moveMode = "MoveTo"

local function stopAll()
    local hrp = getHRP()
    if hrp then
        local bv = hrp:FindFirstChild("ExsutBV")
        if bv then bv:Destroy() end
        local hum = getHum()
        if hum then pcall(function() hum:MoveTo(hrp.Position) end) end
    end
end

local function moveTo(pos)
    local hrp, hum = getHRP(), getHum()
    if not hrp or not hum then return end
    if moveMode == "MoveTo" then
        hum.WalkSpeed = CONFIG.WalkSpeed
        hum:MoveTo(pos)
    elseif moveMode == "BodyVelocity" then
        local bv = hrp:FindFirstChild("ExsutBV")
        if not bv then
            bv = Instance.new("BodyVelocity")
            bv.Name = "ExsutBV"
            bv.MaxForce = Vector3.new(1e5,1e5,1e5)
            bv.Parent = hrp
        end
        local dir = pos - hrp.Position
        bv.Velocity = dir.Magnitude > 0.1 and dir.Unit * CONFIG.WalkSpeed or Vector3.new(0,0,0)
    else
        local dir = pos - hrp.Position
        local step = math.min(dir.Magnitude, 8)
        if dir.Magnitude > 0.1 then
            hrp.CFrame = hrp.CFrame + dir.Unit * step
        end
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
                        if moveMode == "MoveTo" then moveMode = "BodyVelocity"
                        elseif moveMode == "BodyVelocity" then moveMode = "CFrame"
                        else moveMode = "MoveTo" end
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

        local best, bestDist = nil, CONFIG.Radius
        for _, c in ipairs(coins) do
            local d = (c.Position - hrp.Position).Magnitude
            if d < bestDist then bestDist = d; best = c end
        end

        if not best then
            local far, farDist = nil, 200
            for _, c in ipairs(coins) do
                local d = (c.Position - hrp.Position).Magnitude
                if d < farDist then farDist = d; far = c end
            end
            if far then moveTo(far.Position); task.wait(0.1)
            else stopAll(); task.wait(0.5) end
            continue
        end

        currentTarget = best
        local goal = best.Position
        if CONFIG.UnderMap then
            goal = Vector3.new(best.Position.X, best.Position.Y - 5, best.Position.Z)
        end

        if bestDist > CONFIG.ArriveDist then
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
main.Size = UDim2.new(0, 340, 0, 440)
main.Position = UDim2.new(0.5, -170, 0.5, -220)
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

addLabel("— АВТОФАРМ —")
local farmBtn = addButton("▶ Включить автофарм", function()
    CONFIG.Enabled = not CONFIG.Enabled
    farmBtn.Text = CONFIG.Enabled and "■ Выключить автофарм" or "▶ Включить автофарм"
    notify("Автофарм: "..(CONFIG.Enabled and "ВКЛ" or "ВЫКЛ"))
end)
addButton("Радиус: 20", function() CONFIG.Radius = 20; notify("Радиус 20") end)
addButton("Радиус: 30", function() CONFIG.Radius = 30; notify("Радиус 30") end)
addButton("Радиус: 50", function() CONFIG.Radius = 50; notify("Радиус 50") end)
local underBtn = addButton("Под картой: ВЫКЛ", function()
    CONFIG.UnderMap = not CONFIG.UnderMap
    underBtn.Text = "Под картой: "..(CONFIG.UnderMap and "ВКЛ" or "ВЫКЛ")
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
local gBtn = addButton("Авто-подбор пистолета: ВКЛ", function()
    CONFIG.AutoPickupGun = not CONFIG.AutoPickupGun
    gBtn.Text = "Авто-подбор пистолета: "..(CONFIG.AutoPickupGun and "ВКЛ" or "ВЫКЛ")
end)

addLabel("— СИСТЕМА —")
addButton("Закрыть меню", function() gui.Enabled = false end)

--==================== ОБНОВЛЕНИЕ ====================
RunService.Heartbeat:Connect(function()
    if CONFIG.ESP_Murderer or CONFIG.ESP_Sheriff then updateRoleESP() end
end)

notify("ExsutClub загружен. Включи автофарм в меню.")
