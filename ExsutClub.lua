--============================================================
-- ExsutClub | UnderMap Farm (Фикс: Высота 5 + Ноклип)
--============================================================
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local LP = Players.LocalPlayer

local CONFIG = {
    AutoFarm = false,
    FarmHeight = 5,   -- Высота под картой (5 стадов - безопасно)
    FarmSpeed = 60,
    Noclip = true,
    FlyEnabled = false,
    SpeedEnabled = false,
    AutoReset = true,
    AntiAFK = true,
    ESP_Roles = true,
    Snow = true,
}

local collected = {}
local flyVel, manualVel
local highlights = {}
local snowEmitter

-- 1. Снег
local function createSnow()
    if snowEmitter then return end
    snowEmitter = Instance.new("ParticleEmitter")
    snowEmitter.Texture = "rbxassetid://241614153"
    snowEmitter.Rate = 50
    snowEmitter.Lifetime = NumberRange.new(5, 10)
    snowEmitter.Speed = NumberRange.new(2, 5)
    snowEmitter.SpreadAngle = Vector2.new(0, 360)
    snowEmitter.Size = NumberSequence.new(0.5)
    snowEmitter.Transparency = NumberSequence.new(0.5)
    local attachment = Instance.new("Attachment", workspace.CurrentCamera)
    snowEmitter.Parent = attachment
end
if CONFIG.Snow then createSnow() end

-- 2. Поиск монет
local function getCoins()
    local list = {}
    if #collected > 500 then collected = {} end
    for _, obj in ipairs(workspace:GetDescendants()) do
        if (obj.Name == "Coin_Server" or obj.Name == "MainCoin") and obj:IsA("BasePart") then
            if not collected[obj] then
                table.insert(list, obj)
            end
        end
    end
    return list
end

-- 3. ESP
local function updateESP()
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LP and plr.Character then
            local role = "Innocent"
            for _, t in ipairs(plr.Character:GetChildren()) do
                if t:IsA("Tool") then
                    if t.Name:lower():find("knife") then role = "Murderer" end
                    if t.Name:lower():find("gun") or t.Name:lower():find("revolver") then role = "Sheriff" end
                end
            end
            if (role == "Murderer" or role == "Sheriff") and CONFIG.ESP_Roles then
                if not highlights[plr] then
                    local hl = Instance.new("Highlight")
                    hl.Adornee = plr.Character
                    hl.Parent = plr.Character
                    highlights[plr] = hl
                end
                local hl = highlights[plr]
                hl.FillColor = (role == "Murderer") and Color3.fromRGB(255, 0, 0) or Color3.fromRGB(0, 170, 255)
            else
                if highlights[plr] then highlights[plr]:Destroy(); highlights[plr] = nil end
            end
        end
    end
end
RunService.Heartbeat:Connect(updateESP)

-- 4. Ноклип (Постоянный, если включен фарм или ноклип)
RunService.Stepped:Connect(function()
    if not LP.Character then return end
    if CONFIG.Noclip or CONFIG.AutoFarm or CONFIG.FlyEnabled then
        for _, p in ipairs(LP.Character:GetDescendants()) do
            if p:IsA("BasePart") then p.CanCollide = false end
        end
    end
    if CONFIG.SpeedEnabled then
        local hum = LP.Character:FindFirstChildOfClass("Humanoid")
        if hum then hum.WalkSpeed = 50 end
    end
end)

-- 5. Ручной Флай
RunService.RenderStepped:Connect(function()
    if not CONFIG.FlyEnabled then 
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
    local cam = workspace.CurrentCamera
    local dir = Vector3.new()
    if UIS:IsKeyDown(Enum.KeyCode.W) then dir = dir + cam.CFrame.LookVector end
    if UIS:IsKeyDown(Enum.KeyCode.S) then dir = dir - cam.CFrame.LookVector end
    if UIS:IsKeyDown(Enum.KeyCode.A) then dir = dir - cam.CFrame.RightVector end
    if UIS:IsKeyDown(Enum.KeyCode.D) then dir = dir + cam.CFrame.RightVector end
    if UIS:IsKeyDown(Enum.KeyCode.Space) then dir = dir + Vector3.new(0,1,0) end
    if UIS:IsKeyDown(Enum.KeyCode.LeftControl) then dir = dir - Vector3.new(0,1,0) end
    manualVel.Velocity = dir.Magnitude > 0 and dir.Unit * 60 or Vector3.new(0,0,0)
end)

-- 6. Анти-АФК и Авто-Рестарт
task.spawn(function()
    while true do
        task.wait(60)
        if CONFIG.AntiAFK then
            local hum = LP.Character and LP.Character:FindFirstChildOfClass("Humanoid")
            if hum then hum:Move(Vector3.new(math.random(-1,1), 0, math.random(-1,1)), Vector3.new(0,0,0)) end
        end
    end
end)

task.spawn(function()
    while true do
        task.wait(5)
        if CONFIG.AutoReset and CONFIG.AutoFarm then
            local mainGui = LP:FindFirstChild("PlayerGui") and LP.PlayerGui:FindFirstChild("MainGUI")
            if mainGui then
                local fullBag = mainGui:FindFirstChild("Game") and mainGui.Game:FindFirstChild("CoinBags")
                if fullBag and fullBag:FindFirstChild("Container") and fullBag.Container:FindFirstChild("SnowToken") then
                    local fullIcon = fullBag.Container.SnowToken:FindFirstChild("FullBagIcon")
                    if fullIcon and fullIcon.Visible then
                        local hum = LP.Character and LP.Character:FindFirstChildOfClass("Humanoid")
                        if hum then hum.Health = 0 end
                        task.wait(10)
                        collected = {}
                    end
                end
            end
        end
    end
end)

-- 7. Автофарм (Полет под картой с постоянным ноклипом)
local function flyToUnderMap(targetPos, duration)
    local hrp = LP.Character and LP.Character:FindFirstChild("HumanoidRootPart")
    if not hrp then return end
    local underPos = Vector3.new(targetPos.X, targetPos.Y - CONFIG.FarmHeight, targetPos.Z)
    local startPos = hrp.Position
    local startTime = tick()
    while tick() - startTime < duration do
        if not CONFIG.AutoFarm then return end
        local alpha = (tick() - startTime) / duration
        LP.Character:PivotTo(CFrame.new(startPos:Lerp(underPos, alpha)))
        task.wait()
    end
    task.wait(0.25)
end

task.spawn(function()
    while true do
        if CONFIG.AutoFarm then
            local hrp = LP.Character and LP.Character:FindFirstChild("HumanoidRootPart")
            if hrp then
                local coins = getCoins()
                local best, dist = nil, math.huge
                for _, c in ipairs(coins) do
                    local d = (c.Position - hrp.Position).Magnitude
                    if d < dist then dist = d; best = c end
                end
                if best then
                    if dist < 5 then
                        collected[best] = true
                        task.wait(0.1)
                    else
                        local duration = dist / CONFIG.FarmSpeed
                        flyToUnderMap(best.Position, duration)
                    end
                else
                    task.wait(0.5)
                end
            else
                task.wait(0.5)
            end
        else
            task.wait(0.5)
        end
    end
end)

-- 8. Меню (Вкладки и дизайн)
local gui = Instance.new("ScreenGui")
gui.Name = "ExsutClubUI"
gui.ResetOnSpawn = false
gui.Parent = LP:WaitForChild("PlayerGui")

local main = Instance.new("Frame")
main.Size = UDim2.new(0, 500, 0, 380)
main.Position = UDim2.new(0.5, -250, 0.5, -190)
main.BackgroundColor3 = Color3.fromRGB(10, 10, 15)
main.BackgroundTransparency = 0.2
main.Active = true
main.Draggable = true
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
topBar.Size = UDim2.new(1, 0, 0, 40)
topBar.BackgroundTransparency = 1
topBar.Parent = main

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, -60, 1, 0)
title.BackgroundTransparency = 1
title.Text = "❄ EXSUT CLUB | MEGA"
title.TextColor3 = Color3.fromRGB(0, 170, 255)
title.Font = Enum.Font.GothamBlack
title.TextSize = 18
title.TextXAlignment = Enum.TextXAlignment.Left
title.Position = UDim2.new(0, 15, 0, 0)
title.Parent = topBar

local closeBtn = Instance.new("TextButton")
closeBtn.Size = UDim2.new(0, 30, 0, 30)
closeBtn.Position = UDim2.new(1, -40, 0, 5)
closeBtn.BackgroundColor3 = Color3.fromRGB(200, 30, 30)
closeBtn.Text = "X"
closeBtn.TextColor3 = Color3.new(1,1,1)
closeBtn.Parent = topBar
Instance.new("UICorner", closeBtn).CornerRadius = UDim.new(0, 6)
closeBtn.MouseButton1Click:Connect(function() gui.Enabled = false end)

local sideBar = Instance.new("Frame")
sideBar.Size = UDim2.new(0, 130, 1, -50)
sideBar.Position = UDim2.new(0, 10, 0, 45)
sideBar.BackgroundColor3 = Color3.fromRGB(15, 15, 20)
sideBar.BackgroundTransparency = 0.5
sideBar.Parent = main
Instance.new("UICorner", sideBar).CornerRadius = UDim.new(0, 6)

local sideList = Instance.new("UIListLayout", sideBar)
sideList.Padding = UDim.new(0, 5)

local content = Instance.new("Frame")
content.Size = UDim2.new(1, -150, 1, -50)
content.Position = UDim2.new(0, 145, 0, 45)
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
    btn.Size = UDim2.new(0, 50, 0, 24)
    btn.Position = UDim2.new(1, -50, 0, 5)
    btn.BackgroundColor3 = defaultState and Color3.fromRGB(0, 170, 255) or Color3.fromRGB(40, 40, 40)
    btn.Text = defaultState and "ВКЛ" or "ВЫКЛ"
    btn.TextColor3 = Color3.new(1,1,1)
    btn.Font = Enum.Font.GothamBold
    btn.TextSize = 12
    Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 4)
    btn.MouseButton1Click:Connect(function()
        defaultState = not defaultState
        btn.BackgroundColor3 = defaultState and Color3.fromRGB(0, 170, 255) or Color3.fromRGB(40, 40, 40)
        btn.Text = defaultState and "ВКЛ" or "ВЫКЛ"
        callback(defaultState)
    end)
end

-- Вкладки
local tabFarm = Instance.new("Frame", content)
tabFarm.Size = UDim2.new(1, 0, 1, 0)
tabFarm.BackgroundTransparency = 1
Instance.new("UIListLayout", tabFarm).Padding = UDim.new(0, 8)

local tabVisual = Instance.new("Frame", content)
tabVisual.Size = UDim2.new(1, 0, 1, 0)
tabVisual.BackgroundTransparency = 1
tabVisual.Visible = false
Instance.new("UIListLayout", tabVisual).Padding = UDim.new(0, 8)

local tabMisc = Instance.new("Frame", content)
tabMisc.Size = UDim2.new(1, 0, 1, 0)
tabMisc.BackgroundTransparency = 1
tabMisc.Visible = false
Instance.new("UIListLayout", tabMisc).Padding = UDim.new(0, 8)

-- Наполнение
createToggle(tabFarm, "Автофарм (Под картой)", false, function(s) CONFIG.AutoFarm = s end)
createToggle(tabFarm, "Авто-Рестарт (Ночной режим)", true, function(s) CONFIG.AutoReset = s end)

createToggle(tabVisual, "ESP Ролей", true, function(s) CONFIG.ESP_Roles = s end)
createToggle(tabVisual, "Speed (Скорость)", false, function(s) 
    CONFIG.SpeedEnabled = s
    if not s then local hum = LP.Character and LP.Character:FindFirstChildOfClass("Humanoid"); if hum then hum.WalkSpeed = 16 end end
end)
createToggle(tabVisual, "Noclip", true, function(s) CONFIG.Noclip = s end)
createToggle(tabVisual, "Fly (Ручной полет)", false, function(s) CONFIG.FlyEnabled = s end)

createToggle(tabMisc, "Снег", true, function(s) 
    CONFIG.Snow = s
    if s then createSnow() else if snowEmitter then snowEmitter.Enabled = false end end
end)
createToggle(tabMisc, "Анти-АФК", true, function(s) CONFIG.AntiAFK = s end)

-- Навигация
local function addSideBtn(text, frameToOpen)
    local b = Instance.new("TextButton", sideBar)
    b.Size = UDim2.new(0, 115, 0, 30)
    b.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
    b.BackgroundTransparency = 0.5
    b.Text = text
    b.TextColor3 = Color3.fromRGB(0, 170, 255)
    b.Font = Enum.Font.GothamBold
    b.TextSize = 13
    Instance.new("UICorner", b).CornerRadius = UDim.new(0, 4)
    b.MouseButton1Click:Connect(function()
        tabFarm.Visible = false
        tabVisual.Visible = false
        tabMisc.Visible = false
        frameToOpen.Visible = true
    end)
end

addSideBtn("Автофарм", tabFarm)
addSideBtn("Визуал", tabVisual)
addSideBtn("Миск", tabMisc)

print("ExsutClub v15 MEGA (Height 5 + Noclip) загружен!")
