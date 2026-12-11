--============================================================
-- ExsutClub | Fly Farm + UI
--============================================================
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local LP = Players.LocalPlayer

local CONFIG = {
    AutoFarm = false,
    Noclip = true,
    ManualFly = false,
    Speed = 50,
}

local collected = {}
local flyVelocity
local manualFlyVel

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

-- 2. Ноклип
RunService.Stepped:Connect(function()
    if not CONFIG.Noclip and not CONFIG.AutoFarm and not CONFIG.ManualFly then return end
    local char = LP.Character
    if not char then return end
    for _, p in ipairs(char:GetDescendants()) do
        if p:IsA("BasePart") and p.CanCollide then
            p.CanCollide = false
        end
    end
end)

-- 3. Ручной Флай (на WASD)
RunService.RenderStepped:Connect(function()
    if not CONFIG.ManualFly then 
        if manualFlyVel then manualFlyVel:Destroy(); manualFlyVel = nil end
        return 
    end
    local char = LP.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    if not hrp then return end
    
    if not manualFlyVel then
        manualFlyVel = Instance.new("BodyVelocity")
        manualFlyVel.MaxForce = Vector3.new(math.huge, math.huge, math.huge)
        manualFlyVel.Parent = hrp
    end
    
    local camera = workspace.CurrentCamera
    local moveDir = Vector3.new()
    if UIS:IsKeyDown(Enum.KeyCode.W) then moveDir = moveDir + camera.CFrame.LookVector end
    if UIS:IsKeyDown(Enum.KeyCode.S) then moveDir = moveDir - camera.CFrame.LookVector end
    if UIS:IsKeyDown(Enum.KeyCode.A) then moveDir = moveDir - camera.CFrame.RightVector end
    if UIS:IsKeyDown(Enum.KeyCode.D) then moveDir = moveDir + camera.CFrame.RightVector end
    if UIS:IsKeyDown(Enum.KeyCode.Space) then moveDir = moveDir + Vector3.new(0,1,0) end
    if UIS:IsKeyDown(Enum.KeyCode.LeftControl) then moveDir = moveDir - Vector3.new(0,1,0) end
    
    if moveDir.Magnitude > 0 then
        manualFlyVel.Velocity = moveDir.Unit * CONFIG.Speed
    else
        manualFlyVel.Velocity = Vector3.new(0,0,0)
    end
end)

-- 4. Автофарм (Летит к монетам)
task.spawn(function()
    while true do
        if CONFIG.AutoFarm then
            local char = LP.Character
            local hrp = char and char:FindFirstChild("HumanoidRootPart")
            if hrp then
                local coins = getCoins()
                local best, dist = nil, math.huge
                for _, c in ipairs(coins) do
                    local d = (c.Position - hrp.Position).Magnitude
                    if d < dist then dist = d; best = c end
                end

                if best then
                    if dist < 3 then
                        collected[best] = true
                        if flyVelocity then flyVelocity:Destroy(); flyVelocity = nil end
                        task.wait(0.1)
                    else
                        if not flyVelocity then
                            flyVelocity = Instance.new("BodyVelocity")
                            flyVelocity.Name = "FarmFly"
                            flyVelocity.MaxForce = Vector3.new(math.huge, math.huge, math.huge)
                            flyVelocity.Parent = hrp
                        end
                        local dir = (best.Position - hrp.Position).Unit
                        flyVelocity.Velocity = dir * CONFIG.Speed
                        task.wait(0.1)
                    end
                else
                    if flyVelocity then flyVelocity:Destroy(); flyVelocity = nil end
                    task.wait(0.5)
                end
            else
                task.wait(0.5)
            end
        else
            if flyVelocity then flyVelocity:Destroy(); flyVelocity = nil end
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
main.Size = UDim2.new(0, 300, 0, 240)
main.Position = UDim2.new(0.5, -150, 0.5, -120)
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
title.Text = "❄ EXSUT CLUB | FLY FARM"
title.TextColor3 = Color3.fromRGB(0, 170, 255)
title.Font = Enum.Font.GothamBlack
title.TextSize = 16
title.Parent = main

-- Кнопка Фарм
local farmBtn = Instance.new("TextButton")
farmBtn.Size = UDim2.new(1, -20, 0, 40)
farmBtn.Position = UDim2.new(0, 10, 0, 50)
farmBtn.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
farmBtn.Text = "Автофарм: ВЫКЛ"
farmBtn.TextColor3 = Color3.new(1,1,1)
farmBtn.Font = Enum.Font.GothamBold
farmBtn.Parent = main
Instance.new("UICorner", farmBtn).CornerRadius = UDim.new(0, 6)

-- Кнопка Ноклип
local noclipBtn = Instance.new("TextButton")
noclipBtn.Size = UDim2.new(1, -20, 0, 40)
noclipBtn.Position = UDim2.new(0, 10, 0, 100)
noclipBtn.BackgroundColor3 = Color3.fromRGB(0, 170, 255)
noclipBtn.Text = "Ноклип: ВКЛ"
noclipBtn.TextColor3 = Color3.new(1,1,1)
noclipBtn.Font = Enum.Font.GothamBold
noclipBtn.Parent = main
Instance.new("UICorner", noclipBtn).CornerRadius = UDim.new(0, 6)

-- Кнопка Ручной Флай
local manualFlyBtn = Instance.new("TextButton")
manualFlyBtn.Size = UDim2.new(1, -20, 0, 40)
manualFlyBtn.Position = UDim2.new(0, 10, 0, 150)
manualFlyBtn.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
manualFlyBtn.Text = "Ручной Флай: ВЫКЛ"
manualFlyBtn.TextColor3 = Color3.new(1,1,1)
manualFlyBtn.Font = Enum.Font.GothamBold
manualFlyBtn.Parent = main
Instance.new("UICorner", manualFlyBtn).CornerRadius = UDim.new(0, 6)

-- Обработчики кнопок
farmBtn.MouseButton1Click:Connect(function()
    CONFIG.AutoFarm = not CONFIG.AutoFarm
    farmBtn.Text = CONFIG.AutoFarm and "Автофарм: ВКЛ" or "Автофарм: ВЫКЛ"
    farmBtn.BackgroundColor3 = CONFIG.AutoFarm and Color3.fromRGB(0, 100, 0) or Color3.fromRGB(40, 40, 40)
end)

noclipBtn.MouseButton1Click:Connect(function()
    CONFIG.Noclip = not CONFIG.Noclip
    noclipBtn.Text = CONFIG.Noclip and "Ноклип: ВКЛ" or "Ноклип: ВЫКЛ"
    noclipBtn.BackgroundColor3 = CONFIG.Noclip and Color3.fromRGB(0, 170, 255) or Color3.fromRGB(40, 40, 40)
end)

manualFlyBtn.MouseButton1Click:Connect(function()
    CONFIG.ManualFly = not CONFIG.ManualFly
    manualFlyBtn.Text = CONFIG.ManualFly and "Ручной Флай: ВКЛ" or "Ручной Флай: ВЫКЛ"
    manualFlyBtn.BackgroundColor3 = CONFIG.ManualFly and Color3.fromRGB(0, 100, 0) or Color3.fromRGB(40, 40, 40)
end)

print("ExsutClub Hub загружен! Флай и Ноклип доступны в меню.")
