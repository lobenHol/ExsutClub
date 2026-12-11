--============================================================
-- ExsutClub | Surface Fly (Защита от улёта вверх)
--============================================================
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local LP = Players.LocalPlayer

local CONFIG = {
    AutoFarm = false,
    Speed = 25,
    Noclip = true,
}

local collected = {}
local flyVel
local currentTarget = nil -- Запоминаем текущую цель

-- 1. Поиск монет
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

-- 2. Ноклип
RunService.Stepped:Connect(function()
    if not CONFIG.Noclip and not CONFIG.AutoFarm then return end
    local char = LP.Character
    if not char then return end
    for _, p in ipairs(char:GetDescendants()) do
        if p:IsA("BasePart") then p.CanCollide = false end
    end
end)

-- 3. Фарм с проверкой цели
task.spawn(function()
    while true do
        if CONFIG.AutoFarm then
            local hrp = LP.Character and LP.Character:FindFirstChild("HumanoidRootPart")
            if hrp then
                -- Если у нас есть цель, проверяем, существует ли она ещё
                if currentTarget then
                    if not currentTarget.Parent or currentTarget.Parent == nil or collected[currentTarget] then
                        -- Монета исчезла! Сбрасываем цель и останавливаемся
                        currentTarget = nil
                        if flyVel then flyVel:Destroy(); flyVel = nil end
                        task.wait(0.1)
                    end
                end

                -- Если цели нет, ищем новую
                if not currentTarget then
                    local coins = getCoins()
                    local best, dist = nil, math.huge
                    for _, c in ipairs(coins) do
                        local d = (c.Position - hrp.Position).Magnitude
                        if d < dist then dist = d; best = c end
                    end
                    if best then
                        currentTarget = best
                    end
                end

                -- Летим к цели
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
                        -- Летим ровно по координатам
                        local dir = (currentTarget.Position - hrp.Position).Unit
                        flyVel.Velocity = dir * CONFIG.Speed
                        task.wait(0.1)
                    end
                else
                    if flyVel then flyVel.Velocity = Vector3.new(0,0,0) end
                    task.wait(0.5)
                end
            else
                task.wait(0.5)
            end
        else
            if flyVel then flyVel:Destroy(); flyVel = nil end
            currentTarget = nil
            task.wait(0.5)
        end
    end
end)

-- 4. Меню
local gui = Instance.new("ScreenGui")
gui.Name = "ExsutClubUI"
gui.ResetOnSpawn = false
gui.Parent = LP:WaitForChild("PlayerGui")

local main = Instance.new("Frame")
main.Size = UDim2.new(0, 300, 0, 150)
main.Position = UDim2.new(0.5, -150, 0.5, -75)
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
title.Text = "❄ EXSUT CLUB | FLY FARM"
title.TextColor3 = Color3.fromRGB(0, 170, 255)
title.Font = Enum.Font.GothamBlack
title.TextSize = 18
title.Parent = main

local farmBtn = Instance.new("TextButton")
farmBtn.Size = UDim2.new(1, -20, 0, 40)
farmBtn.Position = UDim2.new(0, 10, 0, 50)
farmBtn.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
farmBtn.Text = "Автофарм (Поверхность): ВЫКЛ"
farmBtn.TextColor3 = Color3.new(1,1,1)
farmBtn.Font = Enum.Font.GothamBold
farmBtn.Parent = main
Instance.new("UICorner", farmBtn).CornerRadius = UDim.new(0, 6)

farmBtn.MouseButton1Click:Connect(function()
    CONFIG.AutoFarm = not CONFIG.AutoFarm
    farmBtn.Text = CONFIG.AutoFarm and "Автофарм (Поверхность): ВКЛ" or "Автофарм (Поверхность): ВЫКЛ"
    farmBtn.BackgroundColor3 = CONFIG.AutoFarm and Color3.fromRGB(0, 100, 0) or Color3.fromRGB(40, 40, 40)
end)

print("ExsutClub Surface Fly (Anti-Up) загружен!")
