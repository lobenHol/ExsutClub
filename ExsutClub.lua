--============================================================
-- ExsutClub | UnderMap + Big Hitbox (Y = -8)
--============================================================
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local LP = Players.LocalPlayer

local CONFIG = {
    AutoFarm = false,
    Speed = 50,
    UnderMapY = -8, -- Высота под картой
    HitboxSize = 6, -- Размер хитбокса (чем больше, тем проще задеть монету)
}

local collected = {}
local flyVel
local originalSizes = {} -- Запоминаем оригинальные размеры частей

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

-- 2. Увеличение хитбокса
local function setHitbox(state)
    local char = LP.Character
    if not char then return end
    for _, p in ipairs(char:GetDescendants()) do
        if p:IsA("BasePart") then
            if state then
                if not originalSizes[p] then
                    originalSizes[p] = p.Size
                end
                p.Size = Vector3.new(CONFIG.HitboxSize, CONFIG.HitboxSize, CONFIG.HitboxSize)
                p.Transparency = 0.5 -- Делаем полупрозрачным, чтобы видеть
            else
                if originalSizes[p] then
                    p.Size = originalSizes[p]
                    p.Transparency = 0
                end
            end
        end
    end
end

-- 3. Ноклип
RunService.Stepped:Connect(function()
    if not CONFIG.AutoFarm then return end
    local char = LP.Character
    if not char then return end
    for _, p in ipairs(char:GetDescendants()) do
        if p:IsA("BasePart") then p.CanCollide = false end
    end
end)

-- 4. Фарм под картой
task.spawn(function()
    while true do
        if CONFIG.AutoFarm then
            local hrp = LP.Character and LP.Character:FindFirstChild("HumanoidRootPart")
            if hrp then
                -- Держим высоту
                if math.abs(hrp.Position.Y - CONFIG.UnderMapY) > 5 then
                    hrp.CFrame = CFrame.new(hrp.Position.X, CONFIG.UnderMapY, hrp.Position.Z)
                end

                local coins = getCoins()
                local best, dist = nil, math.huge
                for _, c in ipairs(coins) do
                    local dx = c.Position.X - hrp.Position.X
                    local dz = c.Position.Z - hrp.Position.Z
                    local d = math.sqrt(dx*dx + dz*dz)
                    if d < dist then dist = d; best = c end
                end

                if best then
                    if dist < 3 then
                        collected[best] = true
                        if flyVel then flyVel:Destroy(); flyVel = nil end
                        task.wait(0.1)
                    else
                        if not flyVel then
                            flyVel = Instance.new("BodyVelocity")
                            flyVel.MaxForce = Vector3.new(math.huge, math.huge, math.huge)
                            flyVel.Parent = hrp
                        end
                        local targetPos = Vector3.new(best.Position.X, CONFIG.UnderMapY, best.Position.Z)
                        local dir = (targetPos - hrp.Position).Unit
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
            task.wait(0.5)
        end
    end
end)

-- 5. Меню
local gui = Instance.new("ScreenGui")
gui.Name = "ExsutClubUI"
gui.ResetOnSpawn = false
gui.Parent = LP:WaitForChild("PlayerGui")

local main = Instance.new("Frame")
main.Size = UDim2.new(0, 300, 0, 200)
main.Position = UDim2.new(0.5, -150, 0.5, -100)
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
title.Text = "❄ EXSUT CLUB | BIG HITBOX"
title.TextColor3 = Color3.fromRGB(0, 170, 255)
title.Font = Enum.Font.GothamBlack
title.TextSize = 16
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

local hitboxBtn = Instance.new("TextButton")
hitboxBtn.Size = UDim2.new(1, -20, 0, 40)
hitboxBtn.Position = UDim2.new(0, 10, 0, 100)
hitboxBtn.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
hitboxBtn.Text = "Большой хитбокс: ВЫКЛ"
hitboxBtn.TextColor3 = Color3.new(1,1,1)
hitboxBtn.Font = Enum.Font.GothamBold
hitboxBtn.Parent = main
Instance.new("UICorner", hitboxBtn).CornerRadius = UDim.new(0, 6)

-- Обработчики
farmBtn.MouseButton1Click:Connect(function()
    CONFIG.AutoFarm = not CONFIG.AutoFarm
    farmBtn.Text = CONFIG.AutoFarm and "Автофарм (Под картой): ВКЛ" or "Автофарм (Под картой): ВЫКЛ"
    farmBtn.BackgroundColor3 = CONFIG.AutoFarm and Color3.fromRGB(0, 100, 0) or Color3.fromRGB(40, 40, 40)
    if CONFIG.AutoFarm then
        local hrp = LP.Character and LP.Character:FindFirstChild("HumanoidRootPart")
        if hrp then
            hrp.CFrame = CFrame.new(hrp.Position.X, CONFIG.UnderMapY, hrp.Position.Z)
        end
    end
end)

hitboxBtn.MouseButton1Click:Connect(function()
    CONFIG.HitboxEnabled = not CONFIG.HitboxEnabled
    hitboxBtn.Text = CONFIG.HitboxEnabled and "Большой хитбокс: ВКЛ" or "Большой хитбокс: ВЫКЛ"
    hitboxBtn.BackgroundColor3 = CONFIG.HitboxEnabled and Color3.fromRGB(0, 100, 0) or Color3.fromRGB(40, 40, 40)
    setHitbox(CONFIG.HitboxEnabled)
end)

print("ExsutClub Big Hitbox Farm загружен! Y = -8, Hitbox = 6.")
