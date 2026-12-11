--============================================================
-- ExsutClub | UnderMap Farm (Фикс глубины: 3 стада)
--============================================================
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local LP = Players.LocalPlayer

local CONFIG = {
    AutoFarm = false,
    Speed = 40, -- Скорость полета
    HeightBelow = 3, -- Насколько глубоко под карту летим (3 стада)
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

-- 2. Плавный полет под картой
local function flyToUnderMap(targetPos, duration)
    local hrp = LP.Character and LP.Character:FindFirstChild("HumanoidRootPart")
    if not hrp then return end
    
    -- Координаты цели: X и Z как у монеты, но Y ниже на HeightBelow
    local underMapTarget = Vector3.new(targetPos.X, targetPos.Y - CONFIG.HeightBelow, targetPos.Z)
    local startPos = hrp.Position
    local startTime = tick()
    
    while tick() - startTime < duration do
        if not CONFIG.AutoFarm then return end
        local alpha = (tick() - startTime) / duration
        LP.Character:PivotTo(CFrame.new(startPos:Lerp(underMapTarget, alpha)))
        task.wait()
    end
    task.wait(0.3) -- Даем время на Touched (подбор монеты)
end

-- 3. Основной цикл фарма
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

-- 4. Меню
local gui = Instance.new("ScreenGui")
gui.Name = "ExsutClubHub"
gui.ResetOnSpawn = false
gui.Parent = LP:WaitForChild("PlayerGui")

local main = Instance.new("Frame")
main.Size = UDim2.new(0, 300, 0, 150)
main.Position = UDim2.new(0.5, -150, 0.5, -75)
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
title.Text = "❄ EXSUT CLUB | UNDER MAP"
title.TextColor3 = Color3.fromRGB(0, 170, 255)
title.Font = Enum.Font.GothamBlack
title.TextSize = 18
title.Parent = main

local farmBtn = Instance.new("TextButton")
farmBtn.Size = UDim2.new(1, -20, 0, 40)
farmBtn.Position = UDim2.new(0, 10, 0, 50)
farmBtn.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
farmBtn.Text = "Автофарм (Под картой): ВЫКЛ"
farmBtn.TextColor3 = Color3.new(1,1,1)
farmBtn.Font = Enum.Font.GothamBold
farmBtn.Parent = main
Instance.new("UICorner", farmBtn).CornerRadius = UDim.new(0, 6)

farmBtn.MouseButton1Click:Connect(function()
    CONFIG.AutoFarm = not CONFIG.AutoFarm
    farmBtn.Text = CONFIG.AutoFarm and "Автофарм (Под картой): ВКЛ" or "Автофарм (Под картой): ВЫКЛ"
    farmBtn.BackgroundColor3 = CONFIG.AutoFarm and Color3.fromRGB(0, 100, 0) or Color3.fromRGB(40, 40, 40)
end)

print("UnderMap Farm (3 стада) загружен!")
