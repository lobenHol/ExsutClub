--============================================================
-- ExsutClub V30 | Server Hop (Смерть -> Другой сервер)
--============================================================
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TeleportService = game:GetService("TeleportService")
local LP = Players.LocalPlayer

local CONFIG = {
    AutoFarm = false,
    Speed = 25,
    Noclip = true,
    AutoReset = true,
    ResetTime = 90, -- Смерть каждые 90 секунд
}

local collected = {}
local flyVel
local currentTarget = nil
local farmStartTime = nil

-- 1. Поиск монет
local function getCoins()
    local list = {}
    if #collected > 500 then collected = {} end
    for _, obj in ipairs(workspace:GetDescendants()) do
        if (obj.Name == "Coin_Server" or obj.Name == "MainCoin") and obj:IsA("BasePart") then
            if not collected[obj] then table.insert(list, obj) end
        end
    end
    return list
end

-- 2. Ноклип
RunService.Stepped:Connect(function()
    if not CONFIG.Noclip and not CONFIG.AutoFarm then return end
    local char = LP.Character
    if not char then return end
    for _, p in ipairs(char:GetDescendants()) do
        if p:IsA("BasePart") then p.CanCollide = false end
    end
end)

-- 3. АВТО-СМЕРТЬ И ПЕРЕХОД НА ДРУГОЙ СЕРВЕР
task.spawn(function()
    while true do
        task.wait(1)
        if CONFIG.AutoReset and CONFIG.AutoFarm then
            if not farmStartTime then farmStartTime = tick() end
            if tick() - farmStartTime >= CONFIG.ResetTime then
                print("Прошло 90 секунд! Переход на другой сервер...")
                -- Телепортируемся на другой сервер (Server Hop)
                local success, err = pcall(function()
                    TeleportService:Teleport(game.PlaceId, LP)
                end)
                if not success then
                    print("Ошибка телепорта: ", err)
                    -- Если не получилось, пробуем еще раз через 5 секунд
                    task.wait(5)
                    pcall(function() TeleportService:Teleport(game.PlaceId, LP) end)
                end
                -- Сбрасываем таймер и память
                farmStartTime = tick()
                collected = {}
                task.wait(10) -- Ждем, пока загрузится новый сервер
            end
        else
            farmStartTime = nil
        end
    end
end)

-- 4. АВТОФАРМ
task.spawn(function()
    while true do
        if CONFIG.AutoFarm then
            local coins = getCoins()
            if #coins == 0 then task.wait(1); continue end
            local hrp = LP.Character and LP.Character:FindFirstChild("HumanoidRootPart")
            if hrp then
                if currentTarget and (not currentTarget.Parent or collected[currentTarget]) then
                    currentTarget = nil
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

                if currentTarget then
                    local dist = (currentTarget.Position - hrp.Position).Magnitude
                    if dist < 3 then
                        collected[currentTarget] = true
                        currentTarget = nil
                        if flyVel then flyVel:Destroy(); flyVel = nil end
                        task.wait(0.1)
                    else
                        if not flyVel then
                            flyVel = Instance.new("BodyVelocity")
                            flyVel.MaxForce = Vector3.new(math.huge, math.huge, math.huge)
                            flyVel.Parent = hrp
                        end
                        local dir = (currentTarget.Position - hrp.Position).Unit
                        flyVel.Velocity = dir * CONFIG.Speed
                        task.wait(0.1)
                    end
                else
                    if flyVel then flyVel.Velocity = Vector3.new(0,0,0) end
                    task.wait(0.5)
                end
            else task.wait(0.5) end
        else
            if flyVel then flyVel:Destroy(); flyVel = nil end
            task.wait(0.5)
        end
    end
end)

-- 5. UI
local gui = Instance.new("ScreenGui")
gui.Name = "ExsutClubUI"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.Parent = LP:WaitForChild("PlayerGui")

local openBtn = Instance.new("TextButton")
openBtn.Size = UDim2.new(0, 200, 0, 40)
openBtn.Position = UDim2.new(0.5, -100, 0, 20)
openBtn.BackgroundColor3 = Color3.fromRGB(10, 10, 15)
openBtn.Text = "❄ ОТКРЫТЬ МЕНЮ ❄"
openBtn.TextColor3 = Color3.fromRGB(0, 170, 255)
openBtn.Font = Enum.Font.GothamBold
openBtn.TextSize = 16
openBtn.Visible = false
openBtn.Parent = gui
Instance.new("UICorner", openBtn).CornerRadius = UDim.new(0, 8)
local sStroke = Instance.new("UIStroke", openBtn)
sStroke.Color = Color3.fromRGB(0, 170, 255)
sStroke.Thickness = 2

local main = Instance.new("Frame")
main.Size = UDim2.new(0, 300, 0, 220)
main.Position = UDim2.new(0.5, -150, 0.5, -110)
main.BackgroundColor3 = Color3.fromRGB(10, 10, 15)
main.BackgroundTransparency = 0.2
main.Active = true
main.Draggable = true
main.Parent = gui
Instance.new("UICorner", main).CornerRadius = UDim.new(0, 10)
local stroke = Instance.new("UIStroke", main)
stroke.Color = Color3.fromRGB(0, 170, 255)
stroke.Thickness = 2

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, 0, 0, 40)
title.BackgroundTransparency = 1
title.Text = "❄ EXSUT CLUB | SERVER HOP"
title.TextColor3 = Color3.fromRGB(0, 170, 255)
title.Font = Enum.Font.GothamBlack
title.TextSize = 16
title.Parent = main

local closeBtn = Instance.new("TextButton")
closeBtn.Size = UDim2.new(0, 30, 0, 30)
closeBtn.Position = UDim2.new(1, -40, 0, 5)
closeBtn.BackgroundColor3 = Color3.fromRGB(200, 30, 30)
closeBtn.Text = "X"
closeBtn.TextColor3 = Color3.new(1,1,1)
closeBtn.Parent = main
Instance.new("UICorner", closeBtn).CornerRadius = UDim.new(0, 6)

closeBtn.MouseButton1Click:Connect(function() main.Visible = false; openBtn.Visible = true end)
openBtn.MouseButton1Click:Connect(function() main.Visible = true; openBtn.Visible = false end)

local function createToggle(text, y, defaultState, callback)
    local frame = Instance.new("Frame")
    frame.Size = UDim2.new(1, -20, 0, 35)
    frame.Position = UDim2.new(0, 10, 0, y)
    frame.BackgroundTransparency = 1
    frame.Parent = main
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

createToggle("💰 Автофарм", 50, false, function(s) 
    CONFIG.AutoFarm = s 
    if s then farmStartTime = tick() else farmStartTime = nil end
end)
createToggle("🌐 Server Hop (Смена сервера)", 90, true, function(s) CONFIG.AutoReset = s end)

print("ExsutClub V30 загружен! Server Hop активен.")
