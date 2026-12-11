--============================================================
-- ExsutClub | UnderMap + Noclip (Полет сквозь стены)
--============================================================
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local LP = Players.LocalPlayer

local CONFIG = {
    AutoFarm = false,
    Speed = 50, 
    HeightBelow = 0, -- 0 = летим ровно по координатам монеты
    Noclip = true,   -- Включает проход сквозь стены при полете
}

local collected = {}

-- 1. Поиск монет
local function getCoins()
    local list = {}
    for _, obj in ipairs(workspace:GetDescendants()) do
        if (obj.Name == "Coin_Server" or obj.Name == "MainCoin") and obj:IsA("BasePart") then
            if not collected[obj] then
                table.insert(list, obj)
            end
        end
    end
    return list
end

-- 2. Управление Ноклипом
local function setNoclip(state)
    local char = LP.Character
    if not char then return end
    for _, p in ipairs(char:GetDescendants()) do
        if p:IsA("BasePart") then
            p.CanCollide = not state
        end
    end
end

-- 3. Плавный полет (с ноклипом во время полета)
local function flyTo(targetPos, duration)
    local hrp = LP.Character and LP.Character:FindFirstChild("HumanoidRootPart")
    if not hrp then return end
    
    -- Включаем ноклип перед полетом
    if CONFIG.Noclip then setNoclip(true) end
    
    local underMapTarget = Vector3.new(targetPos.X, targetPos.Y - CONFIG.HeightBelow, targetPos.Z)
    local startPos = hrp.Position
    local startTime = tick()
    
    while tick() - startTime < duration do
        if not CONFIG.AutoFarm then 
            if CONFIG.Noclip then setNoclip(false) end
            return 
        end
        local alpha = (tick() - startTime) / duration
        LP.Character:PivotTo(CFrame.new(startPos:Lerp(underMapTarget, alpha)))
        task.wait()
    end
    
    -- Выключаем ноклип, когда долетели до монеты
    if CONFIG.Noclip then setNoclip(false) end
    task.wait(0.2)
end

-- 4. Основной цикл фарма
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
                        local duration = dist / CONFIG.Speed
                        flyTo(best.Position, duration)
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

-- 5. Меню
local gui = Instance.new("ScreenGui")
gui.Name = "ExsutClubHub"
gui.ResetOnSpawn = false
gui.Parent = LP:WaitForChild("PlayerGui")

local main = Instance.new("Frame")
main.Size = UDim2.new(0, 300, 0, 200)
main.Position = UDim2.new(0.5, -150, 0.5, -100)
main.BackgroundColor3 = Color3.fromRGB(10, 10, 15)
main.BackgroundTransparency = 0.2
main.BorderSizePixel = 0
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
title.Text = "❄ EXSUT CLUB | FLY NOCLIP"
title.TextColor3 = Color3.fromRGB(0, 170, 255)
title.Font = Enum.Font.GothamBlack
title.TextSize = 18
title.Parent = main

local farmBtn = Instance.new("TextButton")
farmBtn.Size = UDim2.new(1, -20, 0, 40)
farmBtn.Position = UDim2.new(0, 10, 0, 50)
farmBtn.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
farmBtn.Text = "Автофарм (Сквозь стены): ВЫКЛ"
farmBtn.TextColor3 = Color3.new(1,1,1)
farmBtn.Font = Enum.Font.GothamBold
farmBtn.Parent = main
Instance.new("UICorner", farmBtn).CornerRadius = UDim.new(0, 6)

local noclipBtn = Instance.new("TextButton")
noclipBtn.Size = UDim2.new(1, -20, 0, 40)
noclipBtn.Position = UDim2.new(0, 10, 0, 100)
noclipBtn.BackgroundColor3 = Color3.fromRGB(0, 170, 255)
noclipBtn.Text = "Ноклип при полете: ВКЛ"
noclipBtn.TextColor3 = Color3.new(1,1,1)
noclipBtn.Font = Enum.Font.GothamBold
noclipBtn.Parent = main
Instance.new("UICorner", noclipBtn).CornerRadius = UDim.new(0, 6)

-- Обработчики
farmBtn.MouseButton1Click:Connect(function()
    CONFIG.AutoFarm = not CONFIG.AutoFarm
    farmBtn.Text = CONFIG.AutoFarm and "Автофарм (Сквозь стены): ВКЛ" or "Автофарм (Сквозь стены): ВЫКЛ"
    farmBtn.BackgroundColor3 = CONFIG.AutoFarm and Color3.fromRGB(0, 100, 0) or Color3.fromRGB(40, 40, 40)
end)

noclipBtn.MouseButton1Click:Connect(function()
    CONFIG.Noclip = not CONFIG.Noclip
    noclipBtn.Text = CONFIG.Noclip and "Ноклип при полете: ВКЛ" or "Ноклип при полете: ВЫКЛ"
    noclipBtn.BackgroundColor3 = CONFIG.Noclip and Color3.fromRGB(0, 170, 255) or Color3.fromRGB(40, 40, 40)
end)

print("Fly Noclip загружен! Летаем сквозь стены.")
