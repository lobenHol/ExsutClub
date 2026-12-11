--============================================================
-- ExsutClub v15 (Fixed Telegram + Splash Timer + Mini Btn)
--============================================================
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")
local LP = Players.LocalPlayer

local CONFIG = {
    Mode = "None",
    FarmSpeed = 50,
    Noclip = false,
    ESP_Highlight = true,
    AntiAFK = true,
    Snow = false,
    NightSaturn = false,
    LowGfx = false,
    BigGfx = false,
    FakeHeadless = false,
    FakeKorblox = false,
    Aimbot = false,
    AimbotTarget = "Murderer",
}

local function getChar() return LP.Character end
local function getHRP() local c = getChar(); return c and c:FindFirstChild("HumanoidRootPart") end
local function getHum() local c = getChar(); return c and c:FindFirstChildOfClass("Humanoid") end

--==================== СНЕГ И АТМОСФЕРА ====================
local snowParticles
local function toggleSnow(state)
    if state then
        if not snowParticles then
            snowParticles = Instance.new("ParticleEmitter")
            snowParticles.Texture = "rbxassetid://241614153"
            snowParticles.Rate = 100
            snowParticles.Lifetime = NumberRange.new(10, 20)
            snowParticles.Speed = NumberRange.new(5, 10)
            snowParticles.SpreadAngle = Vector2.new(0, 360)
            snowParticles.Size = NumberSequence.new(0.5)
            snowParticles.Transparency = NumberSequence.new(0.5)
            local attachment = Instance.new("Attachment", workspace.CurrentCamera)
            snowParticles.Parent = attachment
        end
        snowParticles.Enabled = true
    else
        if snowParticles then snowParticles.Enabled = false end
    end
end

local function toggleNightSaturn(state)
    if state then
        Lighting.ClockTime = 0
        Lighting.Brightness = 1
        Lighting.Ambient = Color3.fromRGB(80, 80, 100)
        Lighting.OutdoorAmbient = Color3.fromRGB(80, 80, 100)
        
        local saturn = LP:WaitForChild("PlayerGui"):FindFirstChild("SaturnGui")
        if not saturn then
            saturn = Instance.new("ImageLabel")
            saturn.Name = "SaturnGui"
            saturn.Size = UDim2.new(0, 300, 0, 300)
            saturn.Position = UDim2.new(0.7, 0, 0.1, 0)
            saturn.BackgroundTransparency = 1
            saturn.Image = "rbxassetid://175154589"
            saturn.Parent = LP:WaitForChild("PlayerGui")
        end
        saturn.Visible = true
    else
        Lighting.ClockTime = 14
        Lighting.Brightness = 2
        Lighting.Ambient = Color3.fromRGB(70, 70, 70)
        Lighting.OutdoorAmbient = Color3.fromRGB(128, 128, 128)
        local saturn = LP:WaitForChild("PlayerGui"):FindFirstChild("SaturnGui")
        if saturn then saturn.Visible = false end
    end
end

--==================== ГРАФИКА ====================
local blurEffect, bloomEffect, colorEffect
local function toggleLowGfx(state)
    if state then
        for _, v in ipairs(workspace:GetDescendants()) do
            if v:IsA("ParticleEmitter") or v:IsA("Smoke") or v:IsA("Fire") or v:IsA("Sparkles") then
                v.Enabled = false
            end
        end
        Lighting.GlobalShadows = false
    end
end

local function toggleBigGfx(state)
    if state then
        if not bloomEffect then bloomEffect = Instance.new("BloomEffect", Lighting); bloomEffect.Intensity = 1; bloomEffect.Size = 24 end
        if not colorEffect then colorEffect = Instance.new("ColorCorrectionEffect", Lighting); colorEffect.Brightness = 0.1; colorEffect.Contrast = 0.3; colorEffect.Saturation = 0.3 end
        if not blurEffect then blurEffect = Instance.new("BlurEffect", Lighting); blurEffect.Size = 2 end
    else
        if bloomEffect then bloomEffect:Destroy(); bloomEffect = nil end
        if colorEffect then colorEffect:Destroy(); colorEffect = nil end
        if blurEffect then blurEffect:Destroy(); blurEffect = nil end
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
            if leg:IsA("MeshPart") then
                leg.TextureID = "rbxassetid://171195897"
            else
                leg.Material = Enum.Material.Plastic
                leg.Color = Color3.fromRGB(255, 0, 0)
            end
        else
            if leg:IsA("MeshPart") then
                leg.TextureID = ""
            else
                leg.Color = Color3.fromRGB(255, 204, 0)
            end
        end
    end
end

--==================== ESP + AIMBOT ====================
local highlights = {}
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
    return "Innocent"
end

local function updateESP()
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LP and plr.Character then
            local role = detectRole(plr)
            if role and CONFIG.ESP_Highlight then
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
                hl.OutlineColor = Color3.new(1,1,1)
            else
                if highlights[plr] then highlights[plr]:Destroy(); highlights[plr] = nil end
            end
        end
    end
end

RunService.RenderStepped:Connect(function()
    if not CONFIG.Aimbot then return end
    local myHrp = getHRP()
    if not myHrp then return end
    local target = nil
    local shortestDist = 500
    
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LP and plr.Character then
            local role = detectRole(plr)
            if role == CONFIG.AimbotTarget then
                local hrp = plr.Character:FindFirstChild("HumanoidRootPart")
                if hrp then
                    local dist = (hrp.Position - myHrp.Position).Magnitude
                    if dist < shortestDist then
                        shortestDist = dist
                        target = hrp
                    end
                end
            end
        end
    end
    
    if target then
        workspace.CurrentCamera.CFrame = CFrame.new(workspace.CurrentCamera.CFrame.Position, target.Position)
    end
end)

--==================== НОКЛИП ====================
RunService.Stepped:Connect(function()
    if CONFIG.Noclip or CONFIG.Mode == "FastFly" then
        local char = getChar()
        if char then
            for _, p in ipairs(char:GetDescendants()) do
                if p:IsA("BasePart") and p.CanCollide then p.CanCollide = false end
            end
        end
    end
end)

--==================== ИСПРАВЛЕННЫЙ ФАРМ ====================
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
                        TweenService:Create(hrp, TweenInfo.new(0.2, Enum.EasingStyle.Linear), {CFrame = CFrame.new(best.Position + Vector3.new(0, 2, 0))}):Play() 
                    end)
                    task.wait(0.25)
                elseif CONFIG.Mode == "FastFly" then 
                    startFly(hrp, 120)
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

--==================== ЗАГРУЗОЧНЫЙ ЭКРАН ====================
local gui = Instance.new("ScreenGui")
gui.Name = "ExsutClubUI"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = LP:WaitForChild("PlayerGui")

local splash = Instance.new("Frame", gui)
splash.Size = UDim2.new(1, 0, 1, 0)
splash.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
splash.BorderSizePixel = 0
splash.ZIndex = 10

local splashTitle = Instance.new("TextLabel", splash)
splashTitle.Size = UDim2.new(1, 0, 0, 100)
splashTitle.Position = UDim2.new(0, 0, 0.4, 0)
splashTitle.BackgroundTransparency = 1
splashTitle.Text = "ExsutClub"
splashTitle.TextColor3 = Color3.fromRGB(0, 170, 255)
splashTitle.Font = Enum.Font.GothamBlack
splashTitle.TextSize = 50
splashTitle.ZIndex = 11

local tgBtn = Instance.new("TextButton", splash)
tgBtn.Size = UDim2.new(0, 250, 0, 50)
tgBtn.Position = UDim2.new(0.5, -125, 0.6, 0)
tgBtn.BackgroundColor3 = Color3.fromRGB(0, 170, 255)
tgBtn.Text = "Подписаться на Telegram"
tgBtn.TextColor3 = Color3.new(1,1,1)
tgBtn.Font = Enum.Font.GothamBold
tgBtn.TextSize = 16
tgBtn.ZIndex = 11
Instance.new("UICorner", tgBtn).CornerRadius = UDim.new(0, 8)

local tgLink = Instance.new("TextButton", splash)
tgLink.Size = UDim2.new(0, 200, 0, 30)
tgLink.Position = UDim2.new(0.5, -100, 0.7, 0)
tgLink.BackgroundTransparency = 1
tgLink.Text = "https://t.me/ExsutClub"
tgLink.TextColor3 = Color3.fromRGB(150, 150, 150)
tgLink.Font = Enum.Font.Gotham
tgLink.TextSize = 14
tgLink.ZIndex = 11

-- Обработка нажатия на кнопку Telegram
tgBtn.MouseButton1Click:Connect(function()
    pcall(function() setclipboard("https://t.me/ExsutClub") end)
    
    -- Плавное исчезновение через 3 секунды
    task.spawn(function()
        task.wait(3)
        TweenService:Create(splash, TweenInfo.new(0.5), {BackgroundTransparency = 1}):Play()
        TweenService:Create(tgBtn, TweenInfo.new(0.5), {BackgroundTransparency = 1, TextTransparency = 1}):Play()
        TweenService:Create(splashTitle, TweenInfo.new(0.5), {TextTransparency = 1}):Play()
        TweenService:Create(tgLink, TweenInfo.new(0.5), {TextTransparency = 1}):Play()
        task.wait(0.5)
        splash.Visible = false
        main.Visible = true -- Включаем основное меню
    end)
end)

--==================== ОСНОВНОЕ МЕНЮ ====================
local main = Instance.new("Frame")
main.Size = UDim2.new(0, 500, 0, 400)
main.Position = UDim2.new(0.5, -250, 0.5, -200)
main.BackgroundColor3 = Color3.fromRGB(10, 10, 15)
main.BorderSizePixel = 0
main.Active = true
main.Draggable = true
main.ClipsDescendants = true
main.Visible = false -- Скрыто до нажатия кнопки в сплеше
main.Parent = gui
Instance.new("UICorner", main).CornerRadius = UDim.new(0, 10)
local stroke = Instance.new("UIStroke", main)
stroke.Color = Color3.fromRGB(0, 170, 255)
stroke.Thickness = 2

-- ФОН (Зимняя картинка)
local bgImage = Instance.new("ImageLabel")
bgImage.Size = UDim2.new(1, 0, 1, 0)
bgImage.BackgroundTransparency = 1
bgImage.Image = "rbxassetid://137540618822053" 
bgImage.ImageTransparency = 0.2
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

-- Мини-кнопка (по центру сверху)
local miniBtn = Instance.new("TextButton")
miniBtn.Size = UDim2.new(0, 120, 0, 35)
miniBtn.Position = UDim2.new(0.5, -60, 0, 10) -- По центру
miniBtn.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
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
miniStroke.Color = Color3.fromRGB(0, 170, 255)
miniStroke.Thickness = 2

closeBtn.MouseButton1Click:Connect(function() 
    main.Visible = false 
    miniBtn.Visible = true 
end)
miniBtn.MouseButton1Click:Connect(function() 
    miniBtn.Visible = false 
    main.Visible = true 
end)

local sideBar = Instance.new("Frame")
sideBar.Size = UDim2.new(0, 130, 1, -55)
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
content.Size = UDim2.new(1, -150, 1, -60)
content.Position = UDim2.new(0, 145, 0, 50)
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

-- ВКЛАДКА: ФАРМ
local tabFarm = Instance.new("Frame", content)
tabFarm.Size = UDim2.new(1, 0, 1, 0)
tabFarm.BackgroundTransparency = 1
Instance.new("UIListLayout", tabFarm).Padding = UDim.new(0, 8)

createToggle(tabFarm, "Автофарм (Fly)", false, function(state) CONFIG.Mode = state and "Fly" or "None" end)
createToggle(tabFarm, "Автофарм (TP)", false, function(state) CONFIG.Mode = state and "TP" or "None" end)
createToggle(tabFarm, "Быстрый полёт", false, function(state) CONFIG.Mode = state and "FastFly" or "None" end)

-- ВКЛАДКА: ВИЗУАЛ
local tabVisual = Instance.new("Frame", content)
tabVisual.Size = UDim2.new(1, 0, 1, 0)
tabVisual.BackgroundTransparency = 1
tabVisual.Visible = false
Instance.new("UIListLayout", tabVisual).Padding = UDim.new(0, 8)

createToggle(tabVisual, "ESP Подсветка", true, function(state) CONFIG.ESP_Highlight = state end)
createToggle(tabVisual, "Ноклип", false, function(state) CONFIG.Noclip = state end)
createToggle(tabVisual, "Фейк Headless", false, function(state) CONFIG.FakeHeadless = state; toggleFakeHeadless(state) end)
createToggle(tabVisual, "Фейк Korblox", false, function(state) CONFIG.FakeKorblox = state; toggleFakeKorblox(state) end)
createToggle(tabVisual, "Аимбот на Убийцу", false, function(state) CONFIG.Aimbot = state; CONFIG.AimbotTarget = "Murderer" end)
createToggle(tabVisual, "Аимбот на Шерифа", false, function(state) CONFIG.Aimbot = state; CONFIG.AimbotTarget = "Sheriff" end)

-- ВКЛАДКА: АТМОСФЕРА
local tabMisc = Instance.new("Frame", content)
tabMisc.Size = UDim2.new(1, 0, 1, 0)
tabMisc.BackgroundTransparency = 1
tabMisc.Visible = false
Instance.new("UIListLayout", tabMisc).Padding = UDim.new(0, 8)

createToggle(tabMisc, "Снег", false, function(state) CONFIG.Snow = state; toggleSnow(state) end)
createToggle(tabMisc, "Ночь и Сатурн", false, function(state) CONFIG.NightSaturn = state; toggleNightSaturn(state) end)
createToggle(tabMisc, "Low GFX (ФПС+)", false, function(state) CONFIG.LowGfx = state; toggleLowGfx(state) end)
createToggle(tabMisc, "Big GFX (Sexy)", false, function(state) CONFIG.BigGfx = state; toggleBigGfx(state) end)
createToggle(tabMisc, "Анти-АФК", true, function(state) CONFIG.AntiAFK = state end)

-- Ссылка на ТГ внизу меню
local tgFooter = Instance.new("TextButton", main)
tgFooter.Size = UDim2.new(1, 0, 0, 25)
tgFooter.Position = UDim2.new(0, 0, 1, -25)
tgFooter.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
tgFooter.BackgroundTransparency = 0.5
tgFooter.Text = "Наш Telegram: https://t.me/ExsutClub"
tgFooter.TextColor3 = Color3.fromRGB(0, 170, 255)
tgFooter.Font = Enum.Font.GothamBold
tgFooter.TextSize = 12
tgFooter.MouseButton1Click:Connect(function() 
    pcall(function() setclipboard("https://t.me/ExsutClub") end) 
end)

-- Навигация
local function addSideBtn(text, frameToOpen)
    local b = Instance.new("TextButton", sideBar)
    b.Size = UDim2.new(0, 110, 0, 30)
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
        for _, child in ipairs(content:GetChildren()) do
            if child:IsA("Frame") then child.Visible = false end
        end
        frameToOpen.Visible = true
    end)
end

addSideBtn("Автофарм", tabFarm)
addSideBtn("Визуал/Аим", tabVisual)
addSideBtn("Атмосфера", tabMisc)

RunService.Heartbeat:Connect(function() if CONFIG.ESP_Highlight then updateESP() end end)

print("ExsutClub v15 загружен!")
