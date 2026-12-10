--============================================================
-- ExsutClub v9 WINTER EDITION (True Fast Fly + BG)
--============================================================
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local LP = Players.LocalPlayer

local CONFIG = {
    Mode = "None",
    FarmSpeed = 50,
    AutoRespawn = true,
    MaxCoins = 50,
    Noclip = false,
    ESP_Murderer = true,
    ESP_Sheriff = true,
    AntiAFK = true,
}

local function getChar() return LP.Character end
local function getHRP() local c = getChar(); return c and c:FindFirstChild("HumanoidRootPart") end
local function getHum() local c = getChar(); return c and c:FindFirstChildOfClass("Humanoid") end

--==================== НОКЛИП ====================
RunService.Stepped:Connect(function()
    -- Включаем ноклип, если он включен в меню ИЛИ если выбран быстрый фарм
    if CONFIG.Noclip or CONFIG.Mode == "FastFly" then
        local char = getChar()
        if char then
            for _, p in ipairs(char:GetDescendants()) do
                if p:IsA("BasePart") and p.CanCollide then p.CanCollide = false end
            end
        end
    end
end)

--==================== ПОИСК МОНЕТ ====================
local function getCoins()
    local list = {}
    for _, obj in ipairs(workspace:GetDescendants()) do
        if obj.Name:lower():find("coin") and (obj:IsA("BasePart") or obj:IsA("Model")) then
            local part = obj:IsA("BasePart") and obj or obj:FindFirstChildWhichIsA("BasePart")
            if part then table.insert(list, part) end
        end
    end
    return list
end

--==================== ЛОГИКА ФАРМА ====================
local function startFly(hrp, speed)
    local bv = hrp:FindFirstChild("ExsutFly")
    if not bv then
        bv = Instance.new("BodyVelocity")
        bv.Name = "ExsutFly"
        bv.MaxForce = Vector3.new(math.huge, math.huge, math.huge)
        bv.Parent = hrp
    end
    local coins = getCoins()
    if #coins > 0 then
        local best, dist = nil, math.huge
        for _, c in ipairs(coins) do
            local d = (c.Position - hrp.Position).Magnitude
            if d < dist then dist = d; best = c end
        end
        if best then
            local dir = (best.Position - hrp.Position).Unit
            bv.Velocity = dir * speed
        end
    else
        bv.Velocity = Vector3.new(0,0,0)
    end
end

local function stopFly()
    local hrp = getHRP()
    if hrp then
        local bv = hrp:FindFirstChild("ExsutFly")
        if bv then bv:Destroy() end
    end
end

task.spawn(function()
    while true do
        local hrp = getHRP()
        if hrp and CONFIG.Mode ~= "None" then
            local coins = getCoins()
            local best, dist = nil, math.huge
            for _, c in ipairs(coins) do
                local d = (c.Position - hrp.Position).Magnitude
                if d < dist then dist = d; best = c end
            end

            if best then
                if CONFIG.Mode == "Fly" then
                    startFly(hrp, CONFIG.FarmSpeed)
                    task.wait(0.1)
                elseif CONFIG.Mode == "TP" then
                    stopFly()
                    pcall(function()
                        local tween = TweenService:Create(hrp, TweenInfo.new(0.15, Enum.EasingStyle.Linear), {CFrame = CFrame.new(best.Position + Vector3.new(0, 2, 0))})
                        tween:Play()
                    end)
                    task.wait(0.2)
                elseif CONFIG.Mode == "FastFly" then
                    -- Быстрый полет в 2 раза быстрее (скорость 150) + сквозь стены
                    startFly(hrp, 150)
                    task.wait(0.05)
                end
            else
                task.wait(0.5)
            end
        else
            stopFly()
            task.wait(0.5)
        end
    end
end)

--==================== АНТИ-АФК ====================
task.spawn(function()
    while true do
        task.wait(30)
        if CONFIG.AntiAFK then
            local hum = getHum()
            if hum then
                pcall(function()
                    hum:Move(Vector3.new(math.random(-1,1), 0, math.random(-1,1)), Vector3.new(0,0,0))
                    hum.Jump = true
                end)
            end
        end
    end
end)

--==================== РЕСПАВН ====================
task.spawn(function()
    while true do
        task.wait(1)
        if CONFIG.AutoRespawn then
            local ls = LP:FindFirstChild("leaderstats")
            local cv = ls and ls:FindFirstChild("Coins")
            if cv and cv.Value >= CONFIG.MaxCoins then
                local hum = getHum()
                if hum then
                    hum.Health = 0
                    task.wait(1)
                end
            end
        end
    end
end)

--==================== ESP ====================
local roleESP = {}
local ROLE_COLORS = { Murderer = Color3.fromRGB(255,50,50), Sheriff = Color3.fromRGB(50,150,255) }
local function detectRole(plr)
    if not plr.Character then return nil end
    local function scan(container)
        for _, t in ipairs(container:GetChildren()) do
            if t:IsA("Tool") then
                if t.Name:find("Knife") or t.Name:find("Murder") then return "Murderer" end
                if t.Name:find("Gun") or t.Name:find("Revolver") or t.Name:find("Sheriff") then return "Sheriff" end
            end
        end
    end
    local r = scan(plr.Character)
    if r then return r end
    local bp = plr:FindFirstChild("Backpack")
    if bp then return scan(bp) end
end

local function updateESP()
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LP and plr.Character then
            local role = detectRole(plr)
            local show = (role == "Murderer" and CONFIG.ESP_Murderer) or (role == "Sheriff" and CONFIG.ESP_Sheriff)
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
                end
            else
                if roleESP[plr] then roleESP[plr].gui:Destroy(); roleESP[plr] = nil end
            end
        end
    end
end
RunService.Heartbeat:Connect(updateESP)

--==================== НОВОГОДНЕЕ МЕНЮ ====================
local gui = Instance.new("ScreenGui")
gui.Name = "ExsutClubUI"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = LP:WaitForChild("PlayerGui")

-- Мини-кнопка
local miniBtn = Instance.new("TextButton")
miniBtn.Size = UDim2.new(0, 120, 0, 35)
miniBtn.Position = UDim2.new(0.5, -60, 0, 10)
miniBtn.BackgroundColor3 = Color3.fromRGB(180, 0, 0)
miniBtn.Text = "❄ ExsutClub"
miniBtn.TextColor3 = Color3.fromRGB(255,255,255)
miniBtn.Font = Enum.Font.GothamBold
miniBtn.TextSize = 14
miniBtn.Visible = false
miniBtn.Active = true
miniBtn.Draggable = true
miniBtn.Parent = gui
Instance.new("UICorner", miniBtn).CornerRadius = UDim.new(0, 6)
local miniStroke = Instance.new("UIStroke", miniBtn)
miniStroke.Color = Color3.fromRGB(50, 200, 255)
miniStroke.Thickness = 2

-- Главное окно
local main = Instance.new("Frame")
main.Size = UDim2.new(0, 480, 0, 380)
main.Position = UDim2.new(0.5, -240, 0.5, -190)
main.BackgroundColor3 = Color3.fromRGB(15, 15, 20)
main.BorderSizePixel = 0
main.Active = true
main.Draggable = true
main.ClipsDescendants = true
main.Parent = gui
Instance.new("UICorner", main).CornerRadius = UDim.new(0, 10)
local stroke = Instance.new("UIStroke", main)
stroke.Color = Color3.fromRGB(50, 200, 255)
stroke.Thickness = 2

-- ФОН (Зимняя картинка, одобренная Roblox)
local bgImage = Instance.new("ImageLabel")
bgImage.Size = UDim2.new(1, 0, 1, 0)
bgImage.BackgroundTransparency = 1
bgImage.Image = "rbxassetid://137540618822053" -- Зимний лес
bgImage.ImageTransparency = 0.1
bgImage.ScaleType = Enum.ScaleType.Crop
bgImage.Parent = main

-- Затемнение для читаемости
local bgDark = Instance.new("Frame")
bgDark.Size = UDim2.new(1, 0, 1, 0)
bgDark.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
bgDark.BackgroundTransparency = 0.6
bgDark.BorderSizePixel = 0
bgDark.Parent = main
Instance.new("UICorner", bgDark).CornerRadius = UDim.new(0, 10)

-- Верхняя панель
local topBar = Instance.new("Frame")
topBar.Size = UDim2.new(1, 0, 0, 45)
topBar.BackgroundColor3 = Color3.fromRGB(25, 25, 30)
topBar.BackgroundTransparency = 0.5
topBar.BorderSizePixel = 0
topBar.Parent = main
Instance.new("UICorner", topBar).CornerRadius = UDim.new(0, 10)

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, -80, 1, 0)
title.BackgroundTransparency = 1
title.Text = "❄ EXSUT CLUB | Winter Edition ❄"
title.TextColor3 = Color3.fromRGB(255,255,255)
title.Font = Enum.Font.GothamBlack
title.TextSize = 16
title.TextXAlignment = Enum.TextXAlignment.Left
title.Position = UDim2.new(0, 15, 0, 0)
title.Parent = topBar

local closeBtn = Instance.new("TextButton")
closeBtn.Size = UDim2.new(0, 30, 0, 30)
closeBtn.Position = UDim2.new(1, -40, 0, 7)
closeBtn.BackgroundColor3 = Color3.fromRGB(60, 0, 0)
closeBtn.BackgroundTransparency = 0.4
closeBtn.Text = "X"
closeBtn.TextColor3 = Color3.fromRGB(255,255,255)
closeBtn.Font = Enum.Font.GothamBold
closeBtn.Parent = topBar
Instance.new("UICorner", closeBtn).CornerRadius = UDim.new(0, 6)

closeBtn.MouseButton1Click:Connect(function()
    main.Visible = false
    miniBtn.Visible = true
end)

miniBtn.MouseButton1Click:Connect(function()
    miniBtn.Visible = false
    main.Visible = true
end)

-- Левое меню
local sideBar = Instance.new("Frame")
sideBar.Size = UDim2.new(0, 130, 1, -55)
sideBar.Position = UDim2.new(0, 10, 0, 50)
sideBar.BackgroundColor3 = Color3.fromRGB(25, 25, 30)
sideBar.BackgroundTransparency = 0.5
sideBar.BorderSizePixel = 0
sideBar.Parent = main
Instance.new("UICorner", sideBar).CornerRadius = UDim.new(0, 6)

local sideList = Instance.new("UIListLayout", sideBar)
sideList.Padding = UDim.new(0, 8)
sideList.HorizontalAlignment = Enum.HorizontalAlignment.Center
sideList.SortOrder = Enum.SortOrder.LayoutOrder

-- Контент
local content = Instance.new("Frame")
content.Size = UDim2.new(1, -150, 1, -60)
content.Position = UDim2.new(0, 145, 0, 50)
content.BackgroundTransparency = 1
content.Parent = main

-- Элементы UI
local function createToggle(parent, text, defaultState, callback)
    local frame = Instance.new("Frame")
    frame.Size = UDim2.new(1, 0, 0, 35)
    frame.BackgroundTransparency = 1
    frame.Parent = parent

    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(0, 200, 1, 0)
    lbl.BackgroundTransparency = 1
    lbl.Text = text
    lbl.TextColor3 = Color3.fromRGB(220, 220, 220)
    lbl.Font = Enum.Font.Gotham
    lbl.TextSize = 14
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.Parent = frame

    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(0, 60, 0, 24)
    btn.Position = UDim2.new(1, -60, 0, 5)
    btn.BackgroundColor3 = defaultState and Color3.fromRGB(200, 20, 20) or Color3.fromRGB(60, 60, 60)
    btn.BackgroundTransparency = 0.4
    btn.Text = defaultState and "ВКЛ" or "ВЫКЛ"
    btn.TextColor3 = Color3.new(1,1,1)
    btn.Font = Enum.Font.GothamBold
    btn.TextSize = 12
    btn.Parent = frame
    Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 4)

    btn.MouseButton1Click:Connect(function()
        defaultState = not defaultState
        TweenService:Create(btn, TweenInfo.new(0.2), {BackgroundColor3 = defaultState and Color3.fromRGB(200, 20, 20) or Color3.fromRGB(60, 60, 60)}):Play()
        btn.Text = defaultState and "ВКЛ" or "ВЫКЛ"
        callback(defaultState)
    end)
end

local function createSlider(parent, text, min, max, default, callback)
    local frame = Instance.new("Frame")
    frame.Size = UDim2.new(1, 0, 0, 50)
    frame.BackgroundTransparency = 1
    frame.Parent = parent

    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(1, 0, 0, 20)
    lbl.BackgroundTransparency = 1
    lbl.Text = text..": "..default
    lbl.TextColor3 = Color3.fromRGB(220, 220, 220)
    lbl.Font = Enum.Font.Gotham
    lbl.TextSize = 13
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.Parent = frame

    local bar = Instance.new("Frame")
    bar.Size = UDim2.new(1, 0, 0, 6)
    bar.Position = UDim2.new(0, 0, 0, 25)
    bar.BackgroundColor3 = Color3.fromRGB(60, 60, 60)
    bar.BackgroundTransparency = 0.4
    bar.BorderSizePixel = 0
    bar.Parent = frame
    Instance.new("UICorner", bar).CornerRadius = UDim.new(1, 0)

    local fill = Instance.new("Frame")
    fill.Size = UDim2.new((default - min)/(max - min), 0, 1, 0)
    fill.BackgroundColor3 = Color3.fromRGB(50, 200, 255)
    fill.BorderSizePixel = 0
    fill.Parent = bar
    Instance.new("UICorner", fill).CornerRadius = UDim.new(1, 0)

    local knob = Instance.new("Frame")
    knob.Size = UDim2.new(0, 14, 0, 14)
    knob.Position = UDim2.new((default - min)/(max - min), -7, 0.5, -7)
    knob.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
    knob.BorderSizePixel = 0
    knob.Parent = bar
    Instance.new("UICorner", knob).CornerRadius = UDim.new(1, 0)

    local dragging = false
    bar.InputBegan:Connect(function(input) if input.UserInputType == Enum.UserInputType.MouseButton1 then dragging = true end end)
    UIS.InputEnded:Connect(function(input) if input.UserInputType == Enum.UserInputType.MouseButton1 then dragging = false end end)
    UIS.InputChanged:Connect(function(input)
        if dragging and input.UserInputType == Enum.UserInputType.MouseMovement then
            local mouseX = UIS:GetMouseLocation().X
            local barAbsX = bar.AbsolutePosition.X
            local barAbsW = bar.AbsoluteSize.X
            local pct = math.clamp((mouseX - barAbsX) / barAbsW, 0, 1)
            fill.Size = UDim2.new(pct, 0, 1, 0)
            knob.Position = UDim2.new(pct, -7, 0.5, -7)
            local val = math.floor(min + (max - min) * pct)
            lbl.Text = text..": "..val
            callback(val)
        end
    end)
end

-- ВКЛАДКА: АВТОФАРМ
local tabFarm = Instance.new("Frame")
tabFarm.Size = UDim2.new(1, 0, 1, 0)
tabFarm.BackgroundTransparency = 1
tabFarm.Parent = content
local farmLayout = Instance.new("UIListLayout", tabFarm)
farmLayout.Padding = UDim.new(0, 8)
farmLayout.SortOrder = Enum.SortOrder.LayoutOrder

createToggle(tabFarm, "Автофарм Полёт (Fly)", false, function(state) CONFIG.Mode = state and "Fly" or "None" end)
createToggle(tabFarm, "Автофарм Телепорт (TP)", false, function(state) CONFIG.Mode = state and "TP" or "None" end)
createToggle(tabFarm, "Быстрый полёт (Fast Fly)", false, function(state) CONFIG.Mode = state and "FastFly" or "None" end)
createSlider(tabFarm, "Скорость", 10, 100, 50, function(val) CONFIG.FarmSpeed = val end)
createToggle(tabFarm, "Авто-респавн (50 монет)", true, function(state) CONFIG.AutoRespawn = state end)

-- ВКЛАДКА: ВИЗУАЛ
local tabESP = Instance.new("Frame")
tabESP.Size = UDim2.new(1, 0, 1, 0)
tabESP.BackgroundTransparency = 1
tabESP.Visible = false
tabESP.Parent = content
local espLayout = Instance.new("UIListLayout", tabESP)
espLayout.Padding = UDim.new(0, 8)
espLayout.SortOrder = Enum.SortOrder.LayoutOrder

createToggle(tabESP, "ESP Убийцы", true, function(state) CONFIG.ESP_Murderer = state end)
createToggle(tabESP, "ESP Шерифа", true, function(state) CONFIG.ESP_Sheriff = state end)
createToggle(tabESP, "Ноклип", false, function(state) CONFIG.Noclip = state end)

-- ВКЛАДКА: МИСК
local tabMisc = Instance.new("Frame")
tabMisc.Size = UDim2.new(1, 0, 1, 0)
tabMisc.BackgroundTransparency = 1
tabMisc.Visible = false
tabMisc.Parent = content
local miscLayout = Instance.new("UIListLayout", tabMisc)
miscLayout.Padding = UDim.new(0, 8)
miscLayout.SortOrder = Enum.SortOrder.LayoutOrder

createToggle(tabMisc, "Анти-АФК (Anti-AFK)", true, function(state) CONFIG.AntiAFK = state end)

-- Кнопки навигации
local function addSideBtn(text, frameToOpen)
    local b = Instance.new("TextButton")
    b.Size = UDim2.new(0, 110, 0, 30)
    b.BackgroundColor3 = Color3.fromRGB(35, 35, 40)
    b.BackgroundTransparency = 0.4
    b.Text = text
    b.TextColor3 = Color3.new(1,1,1)
    b.Font = Enum.Font.GothamBold
    b.TextSize = 13
    b.Parent = sideBar
    Instance.new("UICorner", b).CornerRadius = UDim.new(0, 4)
    
    b.MouseButton1Click:Connect(function()
        for _, child in ipairs(content:GetChildren()) do
            if child:IsA("Frame") then child.Visible = false end
        end
        frameToOpen.Visible = true
    end)
end

addSideBtn("Автофарм", tabFarm)
addSideBtn("Визуал", tabESP)
addSideBtn("Миск", tabMisc)

print("ExsutClub v9 Winter Edition загружен!")
