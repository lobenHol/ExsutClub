--============================================================
-- ExsutClub v28 (SUPERIOR PREMIUM - PART 1)
--============================================================
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")
local LP = Players.LocalPlayer

local SCRIPT_RUNNING = false

local CONFIG = {
    FarmMode = "None", -- "Walk", "TP", "Silent"
    Speed = 60,
    Noclip = false,
    ESP = true,
    Invisible = false,
    Aimbot = false,
    AimbotTarget = "Murderer",
    AutoShoot = false,
    AntiAFK = true,
    AutoReset = false,
}

local function getChar() return LP.Character end
local function getHRP() local c = getChar(); return c and c:FindFirstChild("HumanoidRootPart") end
local function getHum() local c = getChar(); return c and c:FindFirstChildOfClass("Humanoid") end

--==================== НЕВИДИМОСТЬ ====================
local function toggleInvisible(state)
    local char = getChar()
    if not char then return end
    for _, part in ipairs(char:GetDescendants()) do
        if part:IsA("BasePart") and part.Name ~= "HumanoidRootPart" then
            part.Transparency = state and 1 or 0
        elseif part:IsA("Decal") or part:IsA("Texture") then
            part.Transparency = state and 1 or 0
        end
    end
end

--==================== ФЛИНГ ====================
local function flingPlayer(plr)
    if plr == LP or not plr.Character then return end
    local hrp = plr.Character:FindFirstChild("HumanoidRootPart")
    if hrp then
        local bv = Instance.new("BodyAngularVelocity")
        bv.MaxTorque = Vector3.new(math.huge, math.huge, math.huge)
        bv.AngularVelocity = Vector3.new(10000, 10000, 10000)
        bv.Parent = hrp
        task.delay(1, function() if bv then bv:Destroy() end end)
    end
end

--==================== ФЕЙК СКИНЫ ====================
local function toggleFakeHeadless(state)
    local char = getChar()
    if not char then return end
    local head = char:FindFirstChild("Head")
    if head then
        head.Transparency = state and 1 or 0
        local face = head:FindFirstChild("face")
        if face then face.Transparency = state and 1 or 0 end
    end
    for _, v in ipairs(char:GetChildren()) do
        if v:IsA("Accessory") and (v.Name:find("Hair") or v.Name:find("Hat")) then
            v:Destroy()
        end
    end
end

local function toggleFakeKorblox(state)
    local char = getChar()
    if not char then return end
    local leg = char:FindFirstChild("Right Leg") or char:FindFirstChild("RightUpperLeg")
    if leg then
        if state then
            if leg:IsA("MeshPart") then leg.TextureID = "rbxassetid://171195897"
            else leg.Material = Enum.Material.Plastic; leg.Color = Color3.fromRGB(255, 0, 0) end
        else
            if leg:IsA("MeshPart") then leg.TextureID = ""
            else leg.Color = Color3.fromRGB(255, 204, 0) end
        end
    end
end

--==================== ESP ====================
local highlights = {}
local function detectRole(plr)
    if not plr.Character then return "Innocent" end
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
    if bp then return scan(bp) or "Innocent" end
    return "Innocent"
end

local function updateESP()
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LP and plr.Character then
            local role = detectRole(plr)
            if CONFIG.ESP and SCRIPT_RUNNING then
                if not highlights[plr] then
                    local hl = Instance.new("Highlight")
                    hl.Adornee = plr.Character
                    hl.Parent = plr.Character
                    highlights[plr] = hl
                end
                local hl = highlights[plr]
                if role == "Murderer" then hl.FillColor = Color3.fromRGB(255, 0, 0)
                elseif role == "Sheriff" then hl.FillColor = Color3.fromRGB(0, 170, 255)
                else hl.FillColor = Color3.fromRGB(0, 255, 0) end
            else
                if highlights[plr] then highlights[plr]:Destroy(); highlights[plr] = nil end
            end
        end
    end
end

--==================== АИМБОТ И АВТО-ВЫСТРЕЛ ====================
RunService.RenderStepped:Connect(function()
    if not SCRIPT_RUNNING then return end
    local myHrp = getHRP()
    if not myHrp then return end
    
    if CONFIG.Aimbot then
        local target = nil
        local shortestDist = 500
        for _, plr in ipairs(Players:GetPlayers()) do
            if plr ~= LP and plr.Character and detectRole(plr) == CONFIG.AimbotTarget then
                local hrp = plr.Character:FindFirstChild("HumanoidRootPart")
                if hrp and (hrp.Position - myHrp.Position).Magnitude < shortestDist then
                    shortestDist = (hrp.Position - myHrp.Position).Magnitude
                    target = hrp
                end
            end
        end
        if target then workspace.CurrentCamera.CFrame = CFrame.new(workspace.CurrentCamera.CFrame.Position, target.Position) end
    end

    if CONFIG.AutoShoot then
        local char = getChar()
        if char and detectRole(LP) == "Sheriff" then
            local murderer = nil
            for _, plr in ipairs(Players:GetPlayers()) do
                if plr ~= LP and plr.Character and detectRole(plr) == "Murderer" then
                    local mHrp = plr.Character:FindFirstChild("HumanoidRootPart")
                    if mHrp and (mHrp.Position - myHrp.Position).Magnitude < 250 then murderer = mHrp; break end
                end
            end
            if murderer then
                workspace.CurrentCamera.CFrame = CFrame.new(workspace.CurrentCamera.CFrame.Position, murderer.Position)
                for _, t in ipairs(char:GetChildren()) do
                    if t:IsA("Tool") and (t.Name:find("Gun") or t.Name:find("Revolver")) then
                        pcall(function() t:Activate() end)
                    end
                end
            end
        end
    end
end)

--==================== НОКЛИП ====================
RunService.Stepped:Connect(function()
    if not SCRIPT_RUNNING then return end
    local char = getChar()
    if not char then return end
    if CONFIG.Noclip then
        for _, p in ipairs(char:GetDescendants()) do
            if p:IsA("BasePart") and p.CanCollide then p.CanCollide = false end
        end
    end
end)

--==================== ИСПРАВЛЕННЫЙ АВТОФАРМ ====================
local function isInLobby()
    -- В лобби нет папки с монетами
    local folder = workspace:FindFirstChild("Coins") or workspace:FindFirstChild("Coin_Server")
    return not folder or #folder:GetChildren() == 0
end

local function getCoins()
    local list = {}
    -- Ищем по всем возможным названиям и папкам
    for _, obj in ipairs(workspace:GetDescendants()) do
        if obj:IsA("BasePart") or obj:IsA("Model") then
            if obj.Name:lower():find("coin") or obj.Name:lower():find("money") then
                local part = obj:IsA("BasePart") and obj or obj:FindFirstChildWhichIsA("BasePart")
                if part then table.insert(list, part) end
            end
        end
    end
    return list
end

task.spawn(function()
    while true do
        local hrp = getHRP()
        if SCRIPT_RUNNING and hrp and CONFIG.FarmMode ~= "None" and not isInLobby() then
            local coins = getCoins()
            local best, dist = nil, math.huge
            for _, c in ipairs(coins) do
                local d = (c.Position - hrp.Position).Magnitude
                if d < dist then dist = d; best = c end
            end
            
            if best then
                if CONFIG.FarmMode == "Walk" then
                    local hum = getHum()
                    if hum then 
                        hum.WalkSpeed = CONFIG.Speed
                        hum:MoveTo(best.Position) 
                    end
                    task.wait(0.5)
                elseif CONFIG.FarmMode == "TP" then
                    pcall(function()
                        TweenService:Create(hrp, TweenInfo.new(1.5, Enum.EasingStyle.Linear), {CFrame = CFrame.new(best.Position + Vector3.new(0, 3, 0))}):Play()
                    end)
                    task.wait(1.5)
                elseif CONFIG.FarmMode == "Silent" then
                    pcall(function()
                        hrp.CFrame = CFrame.new(best.Position + Vector3.new(0, 3, 0))
                    end)
                    task.wait(0.1)
                end
            else
                task.wait(0.5)
            end
        else
            task.wait(0.5)
        end
    end
end)

--==================== АНТИ-АФК И АВТО-РЕСТАРТ ====================
task.spawn(function()
    while true do
        task.wait(30)
        if CONFIG.AntiAFK and SCRIPT_RUNNING then
            local hum = getHum()
            if hum then pcall(function() hum:Move(Vector3.new(math.random(-1,1), 0, math.random(-1,1)), Vector3.new(0,0,0)) end) end
        end
    end
end)

task.spawn(function()
    while true do
        task.wait(300)
        if CONFIG.AutoReset and SCRIPT_RUNNING then
            local hum = getHum()
            if hum then hum.Health = 0 end
        end
    end
end)
--==================== UI ====================
local gui = Instance.new("ScreenGui")
gui.Name = "ExsutClubUI"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = LP:WaitForChild("PlayerGui")

local openBtn = Instance.new("TextButton")
openBtn.Size = UDim2.new(0, 220, 0, 45)
openBtn.Position = UDim2.new(0.5, -110, 0, 20)
openBtn.BackgroundColor3 = Color3.fromRGB(10, 10, 15)
openBtn.BackgroundTransparency = 0.3
openBtn.Text = "❄ ОТКРЫТЬ МЕНЮ ❄"
openBtn.TextColor3 = Color3.fromRGB(0, 170, 255)
openBtn.Font = Enum.Font.GothamBlack
openBtn.TextSize = 16
openBtn.Parent = gui
Instance.new("UICorner", openBtn).CornerRadius = UDim.new(0, 8)
local sStroke = Instance.new("UIStroke", openBtn)
sStroke.Color = Color3.fromRGB(0, 170, 255)
sStroke.Thickness = 2

local main = Instance.new("Frame")
main.Size = UDim2.new(0, 520, 0, 420)
main.Position = UDim2.new(0.5, -260, 0.5, -210)
main.BackgroundColor3 = Color3.fromRGB(10, 10, 15)
main.BackgroundTransparency = 0.2
main.BorderSizePixel = 0
main.Active = true
main.Draggable = true
main.ClipsDescendants = true
main.Visible = false 
main.Parent = gui
Instance.new("UICorner", main).CornerRadius = UDim.new(0, 10)
local stroke = Instance.new("UIStroke", main)
stroke.Color = Color3.fromRGB(0, 170, 255)
stroke.Thickness = 2

local bgImage = Instance.new("ImageLabel")
bgImage.Size = UDim2.new(1, 0, 1, 0)
bgImage.BackgroundTransparency = 1
bgImage.Image = "rbxassetid://137540618822053" 
bgImage.ImageTransparency = 0.4
bgImage.ScaleType = Enum.ScaleType.Crop
bgImage.Parent = main

local topBar = Instance.new("Frame")
topBar.Size = UDim2.new(1, 0, 0, 45)
topBar.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
topBar.BackgroundTransparency = 0.4
topBar.BorderSizePixel = 0
topBar.Parent = main
Instance.new("UICorner", topBar).CornerRadius = UDim.new(0, 10)

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, -80, 1, 0)
title.BackgroundTransparency = 1
title.Text = "❄ EXSUT CLUB | PREMIUM"
title.TextColor3 = Color3.fromRGB(0, 170, 255)
title.Font = Enum.Font.GothamBlack
title.TextSize = 18
title.TextXAlignment = Enum.TextXAlignment.Left
title.Position = UDim2.new(0, 15, 0, 0)
title.Parent = topBar

local closeBtn = Instance.new("TextButton")
closeBtn.Size = UDim2.new(0, 30, 0, 30)
closeBtn.Position = UDim2.new(1, -40, 0, 7)
closeBtn.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
closeBtn.BackgroundTransparency = 0.4
closeBtn.Text = "X"
closeBtn.TextColor3 = Color3.fromRGB(0, 170, 255)
closeBtn.Font = Enum.Font.GothamBold
closeBtn.Parent = topBar
Instance.new("UICorner", closeBtn).CornerRadius = UDim.new(0, 6)

openBtn.MouseButton1Click:Connect(function()
    SCRIPT_RUNNING = true
    openBtn.Visible = false
    main.Visible = true
    tabFarm.Visible = true
end)

closeBtn.MouseButton1Click:Connect(function() 
    main.Visible = false 
    openBtn.Visible = true 
end)

local sideBar = Instance.new("Frame")
sideBar.Size = UDim2.new(0, 140, 1, -80)
sideBar.Position = UDim2.new(0, 10, 0, 50)
sideBar.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
sideBar.BackgroundTransparency = 0.5
sideBar.BorderSizePixel = 0
sideBar.Parent = main
Instance.new("UICorner", sideBar).CornerRadius = UDim.new(0, 6)

local sideList = Instance.new("UIListLayout", sideBar)
sideList.Padding = UDim.new(0, 8)
sideList.HorizontalAlignment = Enum.HorizontalAlignment.Center
sideList.SortOrder = Enum.SortOrder.LayoutOrder

local content = Instance.new("Frame")
content.Size = UDim2.new(1, -160, 1, -85)
content.Position = UDim2.new(0, 155, 0, 50)
content.BackgroundTransparency = 1
content.Parent = main

local function createToggle(parent, text, defaultState, callback)
    local frame = Instance.new("Frame")
    frame.Size = UDim2.new(1, 0, 0, 35)
    frame.BackgroundTransparency = 1
    frame.Parent = parent
    local lbl = Instance.new("TextLabel", frame)
    lbl.Size = UDim2.new(0, 200, 1, 0)
    lbl.BackgroundTransparency = 1
    lbl.Text = text
    lbl.TextColor3 = Color3.fromRGB(220, 220, 220)
    lbl.Font = Enum.Font.Gotham
    lbl.TextSize = 14
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    local btn = Instance.new("TextButton", frame)
    btn.Size = UDim2.new(0, 60, 0, 24)
    btn.Position = UDim2.new(1, -60, 0, 5)
    btn.BackgroundColor3 = defaultState and Color3.fromRGB(0, 170, 255) or Color3.fromRGB(40, 40, 40)
    btn.BackgroundTransparency = 0.5 
    btn.Text = defaultState and "ВКЛ" or "ВЫКЛ"
    btn.TextColor3 = Color3.new(1,1,1)
    btn.Font = Enum.Font.GothamBold
    btn.TextSize = 12
    Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 4)
    local bStroke = Instance.new("UIStroke", btn)
    bStroke.Color = Color3.fromRGB(0, 170, 255)
    bStroke.Thickness = 1
    btn.MouseButton1Click:Connect(function()
        defaultState = not defaultState
        TweenService:Create(btn, TweenInfo.new(0.2), {BackgroundColor3 = defaultState and Color3.fromRGB(0, 170, 255) or Color3.fromRGB(40, 40, 40)}):Play()
        btn.Text = defaultState and "ВКЛ" or "ВЫКЛ"
        callback(defaultState)
    end)
end

-- Красивый и удобный слайдер (не двигает панель)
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
    fill.BackgroundColor3 = Color3.fromRGB(0, 170, 255)
    fill.BorderSizePixel = 0
    fill.Parent = bar
    Instance.new("UICorner", fill).CornerRadius = UDim.new(1, 0)

    local knob = Instance.new("Frame")
    knob.Size = UDim2.new(0, 14, 0, 14)
    knob.Position = UDim2.new((default - min)/(max - min), -7, 0.5, -7)
    knob.BackgroundColor3 = Color3.new(1,1,1)
    knob.BorderSizePixel = 0
    knob.Parent = bar
    Instance.new("UICorner", knob).CornerRadius = UDim.new(1, 0)

    local dragging = false
    bar.InputBegan:Connect(function(input) 
        if input.UserInputType == Enum.UserInputType.MouseButton1 then 
            dragging = true 
            main.Active = false -- Отключаем перетаскивание панели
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
            knob.Position = UDim2.new(pct, -7, 0.5, -7)
            local val = math.floor(min + (max - min) * pct)
            lbl.Text = text..": "..val
            callback(val)
        end
    end)
end

-- Вкладки
local tabFarm = Instance.new("Frame", content)
tabFarm.Size = UDim2.new(1, 0, 1, 0)
tabFarm.BackgroundTransparency = 1
tabFarm.Visible = true 
Instance.new("UIListLayout", tabFarm).Padding = UDim.new(0, 8)

createToggle(tabFarm, "Безопасный фарм (Walk)", false, function(state) CONFIG.FarmMode = state and "Walk" or "None" end)
createToggle(tabFarm, "Быстрый фарм (TP)", false, function(state) CONFIG.FarmMode = state and "TP" or "None" end)
createToggle(tabFarm, "Чистый ТП (Silent)", false, function(state) CONFIG.FarmMode = state and "Silent" or "None" end)
createSlider(tabFarm, "Скорость фарма", 10, 150, 60, function(val) CONFIG.Speed = val end)

local tabVisual = Instance.new("Frame", content)
tabVisual.Size = UDim2.new(1, 0, 1, 0)
tabVisual.BackgroundTransparency = 1
tabVisual.Visible = false 
Instance.new("UIListLayout", tabVisual).Padding = UDim.new(0, 8)
createToggle(tabVisual, "ESP Подсветка", true, function(state) CONFIG.ESP = state end)
createToggle(tabVisual, "Невидимость", false, function(state) toggleInvisible(state) end)
createToggle(tabVisual, "Ноклип", false, function(state) CONFIG.Noclip = state end)
createToggle(tabVisual, "Фейк Headless", false, function(state) toggleFakeHeadless(state) end)
createToggle(tabVisual, "Фейк Korblox", false, function(state) toggleFakeKorblox(state) end)

local tabAim = Instance.new("Frame", content)
tabAim.Size = UDim2.new(1, 0, 1, 0)
tabAim.BackgroundTransparency = 1
tabAim.Visible = false 
Instance.new("UIListLayout", tabAim).Padding = UDim.new(0, 8)
createToggle(tabAim, "Аимбот (Убийца)", false, function(state) CONFIG.Aimbot = state; CONFIG.AimbotTarget = "Murderer" end)
createToggle(tabAim, "Аимбот (Шериф)", false, function(state) CONFIG.Aimbot = state; CONFIG.AimbotTarget = "Sheriff" end)
createToggle(tabAim, "Авто-выстрел", false, function(state) CONFIG.AutoShoot = state end)

local tabMisc = Instance.new("Frame", content)
tabMisc.Size = UDim2.new(1, 0, 1, 0)
tabMisc.BackgroundTransparency = 1
tabMisc.Visible = false 
Instance.new("UIListLayout", tabMisc).Padding = UDim.new(0, 8)
createToggle(tabMisc, "Анти-АФК", true, function(state) CONFIG.AntiAFK = state end)
createToggle(tabMisc, "Авто-Рестарт (Reset)", false, function(state) CONFIG.AutoReset = state end)

local flingBtn = Instance.new("TextButton", tabMisc)
flingBtn.Size = UDim2.new(1, 0, 0, 35)
flingBtn.BackgroundColor3 = Color3.fromRGB(200, 20, 20)
flingBtn.BackgroundTransparency = 0.5
flingBtn.Text = "Флинг Убийцы"
flingBtn.TextColor3 = Color3.new(1,1,1)
flingBtn.Font = Enum.Font.GothamBold
flingBtn.Parent = tabMisc
Instance.new("UICorner", flingBtn).CornerRadius = UDim.new(0,4)
flingBtn.MouseButton1Click:Connect(function()
    for _, plr in ipairs(Players:GetPlayers()) do
        if detectRole(plr) == "Murderer" then flingPlayer(plr) end
    end
end)

local function addSideBtn(text, frameToOpen)
    local b = Instance.new("TextButton", sideBar)
    b.Size = UDim2.new(0, 120, 0, 30)
    b.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
    b.BackgroundTransparency = 0.5
    b.Text = text
    b.TextColor3 = Color3.fromRGB(0, 170, 255)
    b.Font = Enum.Font.GothamBold
    b.TextSize = 13
    Instance.new("UICorner", b).CornerRadius = UDim.new(0, 4)
    local s = Instance.new("UIStroke", b)
    s.Color = Color3.fromRGB(0, 170, 255)
    b.MouseButton1Click:Connect(function()
        tabFarm.Visible = false
        tabVisual.Visible = false
        tabAim.Visible = false
        tabMisc.Visible = false
        frameToOpen.Visible = true
    end)
end

addSideBtn("Автофарм", tabFarm)
addSideBtn("Визуал", tabVisual)
addSideBtn("Аимбот", tabAim)
addSideBtn("Миск", tabMisc)

RunService.Heartbeat:Connect(function() 
    if SCRIPT_RUNNING and CONFIG.ESP then updateESP() end 
end)

print("ExsutClub v28 загружен!")
