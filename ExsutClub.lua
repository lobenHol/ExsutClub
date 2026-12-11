local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")
local LP = Players.LocalPlayer

local SCRIPT_RUNNING = false

local CONFIG = {
    Mode = "None",
    FarmSpeed = 65,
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

--==================== ESP + АИМБОТ ====================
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
            if role and CONFIG.ESP_Highlight and SCRIPT_RUNNING then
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

RunService.RenderStepped:Connect(function()
    if not CONFIG.Aimbot or not SCRIPT_RUNNING then return end
    local myHrp = getHRP()
    if not myHrp then return end
    local target = nil
    local shortestDist = 500
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LP and plr.Character then
            local role = detectRole(plr)
            if role == CONFIG.AimbotTarget then
                local hrp = plr.Character:FindFirstChild("HumanoidRootPart")
                if hrp and (hrp.Position - myHrp.Position).Magnitude < shortestDist then
                    shortestDist = (hrp.Position - myHrp.Position).Magnitude
                    target = hrp
                end
            end
        end
    end
    if target then workspace.CurrentCamera.CFrame = CFrame.new(workspace.CurrentCamera.CFrame.Position, target.Position) end
end)

--==================== НОКЛИП И ФАРМ ====================
RunService.Stepped:Connect(function()
    if not SCRIPT_RUNNING then return end
    if CONFIG.Noclip or CONFIG.Mode == "FastFly" then
        local char = getChar()
        if char then
            for _, p in ipairs(char:GetDescendants()) do
                if p:IsA("BasePart") and p.CanCollide then p.CanCollide = false end
            end
        end
    end
end)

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

local flyVelocity
local function startSmoothFly(hrp, speed)
    if not flyVelocity then
        flyVelocity = Instance.new("BodyVelocity")
        flyVelocity.Name = "ExsutSmoothFly"
        flyVelocity.MaxForce = Vector3.new(math.huge, math.huge, math.huge)
        flyVelocity.Parent = hrp
    end
    local coins = getCoins()
    if #coins > 0 then
        local best, dist = nil, math.huge
        for _, c in ipairs(coins) do
            local d = (c.Position - hrp.Position).Magnitude
            if d < dist then dist = d; best = c end
        end
        if best then 
            local targetPos = Vector3.new(best.Position.X, best.Position.Y + 3, best.Position.Z)
            flyVelocity.Velocity = (targetPos - hrp.Position).Unit * speed
        end
    else
        flyVelocity.Velocity = Vector3.new(0,0,0)
    end
end

local function stopSmoothFly()
    if flyVelocity then flyVelocity:Destroy(); flyVelocity = nil end
end

task.spawn(function()
    while true do
        local hrp = getHRP()
        if SCRIPT_RUNNING and hrp and CONFIG.Mode == "FastFly" then
            startSmoothFly(hrp, CONFIG.FarmSpeed)
            task.wait(0.05)
        else 
            stopSmoothFly() 
            task.wait(0.5) 
        end
    end
end)
--==================== UI (ЧЕРНЫЙ + ГОЛУБОЙ ОБВОДКА + ФОН) ====================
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
main.Size = UDim2.new(0, 550, 0, 420)
main.Position = UDim2.new(0.5, -275, 0.5, -210)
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

-- ТВОЙ ФОН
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
end)

closeBtn.MouseButton1Click:Connect(function() 
    main.Visible = false 
    openBtn.Visible = true 
end)

local sideBar = Instance.new("Frame")
sideBar.Size = UDim2.new(0, 150, 1, -80)
sideBar.Position = UDim2.new(0, 10, 0, 50)
sideBar.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
sideBar.BackgroundTransparency = 0.5
sideBar.BorderSizePixel = 0
sideBar.Parent = main
Instance.new("UICorner", sideBar).CornerRadius = UDim.new(0, 6)

local sideList = Instance.new("UIListLayout", sideBar)
sideList.Padding = UDim.new(0, 5)
sideList.HorizontalAlignment = Enum.HorizontalAlignment.Center
sideList.SortOrder = Enum.SortOrder.LayoutOrder

local content = Instance.new("Frame")
content.Size = UDim2.new(1, -170, 1, -85)
content.Position = UDim2.new(0, 165, 0, 50)
content.BackgroundTransparency = 1
content.Parent = main

-- Функция переключателя (как на твоем фото)
local function createToggle(parent, text, defaultState, callback)
    local frame = Instance.new("Frame")
    frame.Size = UDim2.new(1, 0, 0, 40)
    frame.BackgroundColor3 = Color3.fromRGB(20, 20, 25)
    frame.BackgroundTransparency = 0.5
    frame.Parent = parent
    Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 4)
    
    local lbl = Instance.new("TextLabel", frame)
    lbl.Size = UDim2.new(0, 200, 1, 0)
    lbl.Position = UDim2.new(0, 10, 0, 0)
    lbl.BackgroundTransparency = 1
    lbl.Text = text
    lbl.TextColor3 = Color3.fromRGB(220, 220, 220)
    lbl.Font = Enum.Font.Gotham
    lbl.TextSize = 14
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    
    local btn = Instance.new("TextButton", frame)
    btn.Size = UDim2.new(0, 40, 0, 20)
    btn.Position = UDim2.new(1, -50, 0.5, -10)
    btn.BackgroundColor3 = defaultState and Color3.fromRGB(0, 170, 255) or Color3.fromRGB(60, 60, 60)
    btn.Text = ""
    btn.Parent = frame
    Instance.new("UICorner", btn).CornerRadius = UDim.new(1, 0)
    
    local circle = Instance.new("Frame", btn)
    circle.Size = UDim2.new(0, 16, 0, 16)
    circle.Position = defaultState and UDim2.new(1, -18, 0.5, -8) or UDim2.new(0, 2, 0.5, -8)
    circle.BackgroundColor3 = Color3.new(1,1,1)
    circle.Parent = btn
    Instance.new("UICorner", circle).CornerRadius = UDim.new(1, 0)

    btn.MouseButton1Click:Connect(function()
        defaultState = not defaultState
        TweenService:Create(btn, TweenInfo.new(0.2), {BackgroundColor3 = defaultState and Color3.fromRGB(0, 170, 255) or Color3.fromRGB(60, 60, 60)}):Play()
        TweenService:Create(circle, TweenInfo.new(0.2), {Position = defaultState and UDim2.new(1, -18, 0.5, -8) or UDim2.new(0, 2, 0.5, -8)}):Play()
        callback(defaultState)
    end)
end

-- ВКЛАДКИ
local tabFarm = Instance.new("Frame", content)
tabFarm.Size = UDim2.new(1, 0, 1, 0)
tabFarm.BackgroundTransparency = 1
Instance.new("UIListLayout", tabFarm).Padding = UDim.new(0, 6)
createToggle(tabFarm, "Быстрый полет (Farm)", false, function(state) CONFIG.Mode = state and "FastFly" or "None" end)

local tabVisual = Instance.new("Frame", content)
tabVisual.Size = UDim2.new(1, 0, 1, 0)
tabVisual.BackgroundTransparency = 1
tabVisual.Visible = false
Instance.new("UIListLayout", tabVisual).Padding = UDim.new(0, 6)
createToggle(tabVisual, "ESP Подсветка", true, function(state) CONFIG.ESP_Highlight = state end)
createToggle(tabVisual, "Ноклип", false, function(state) CONFIG.Noclip = state end)
createToggle(tabVisual, "Фейк Headless", false, function(state) toggleFakeHeadless(state) end)
createToggle(tabVisual, "Фейк Korblox", false, function(state) toggleFakeKorblox(state) end)

local tabAim = Instance.new("Frame", content)
tabAim.Size = UDim2.new(1, 0, 1, 0)
tabAim.BackgroundTransparency = 1
tabAim.Visible = false
Instance.new("UIListLayout", tabAim).Padding = UDim.new(0, 6)
createToggle(tabAim, "Аимбот (Убийца)", false, function(state) CONFIG.Aimbot = state; CONFIG.AimbotTarget = "Murderer" end)

local tabMisc = Instance.new("Frame", content)
tabMisc.Size = UDim2.new(1, 0, 1, 0)
tabMisc.BackgroundTransparency = 1
tabMisc.Visible = false
Instance.new("UIListLayout", tabMisc).Padding = UDim.new(0, 6)
createToggle(tabMisc, "Снег", false, function(state) toggleSnow(state) end)
createToggle(tabMisc, "Ночь и Сатурн", false, function(state) toggleNightSaturn(state) end)
createToggle(tabMisc, "Low GFX", false, function(state) CONFIG.LowGfx = state end)
createToggle(tabMisc, "Анти-АФК", true, function(state) CONFIG.AntiAFK = state end)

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
    b.TextXAlignment = Enum.TextXAlignment.Left
    b.PaddingLeft = UDim.new(0, 10)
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

addSideBtn("📁 Автофарм", tabFarm)
addSideBtn("👁 Визуал", tabVisual)
addSideBtn("🎯 Аимбот", tabAim)
addSideBtn("⚙ Миск", tabMisc)

-- TELEGRAM ВНИЗУ
local tgBtn = Instance.new("TextButton", main)
tgBtn.Size = UDim2.new(0, 150, 0, 25)
tgBtn.Position = UDim2.new(0, 15, 1, -30)
tgBtn.BackgroundTransparency = 1
tgBtn.Text = "📢 Telegram: ExsutClub"
tgBtn.TextColor3 = Color3.fromRGB(0, 170, 255)
tgBtn.Font = Enum.Font.GothamBold
tgBtn.TextSize = 12
tgBtn.TextXAlignment = Enum.TextXAlignment.Left
tgBtn.MouseButton1Click:Connect(function() 
    pcall(function() setclipboard("https://t.me/ExsutClub") end) 
end)

RunService.Heartbeat:Connect(function() 
    if SCRIPT_RUNNING and CONFIG.ESP_Highlight then updateESP() end 
end)

print("ExsutClub v23 загружен!")
