--============================================================
-- ExsutClub v13 (УНИВЕРСАЛЬНЫЙ ФАРМ ДЛЯ ВСЕХ КАРТ)
--============================================================
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local LP = Players.LocalPlayer

local SCRIPT_RUNNING = false
local CONFIG = {
    AutoFarm = false,
    Speed = 30, -- Скорость ходьбы (30 - безопасно, чтобы не спалиться)
    ESP = true,
}

--==================== ПОИСК МОНЕТ НА ЛЮБОЙ КАРТЕ ====================
local function getCoins()
    local list = {}
    -- 1. Ищем все объекты с именем Coin_Server или MainCoin во всей игре
    for _, obj in ipairs(workspace:GetDescendants()) do
        if (obj.Name == "Coin_Server" or obj.Name == "MainCoin") and (obj:IsA("BasePart") or obj:IsA("MeshPart")) then
            -- Проверяем, что монета не подобрана (она должна быть видимой)
            if obj.Parent and obj.Parent.Name ~= "nil" then
                table.insert(list, obj)
            end
        end
    end
    return list
end

--==================== ФУНКЦИИ ====================
local function getHRP() local c = LP.Character; return c and c:FindFirstChild("HumanoidRootPart") end
local function getHum() local c = LP.Character; return c and c:FindFirstChildOfClass("Humanoid") end

--==================== ESP ====================
local highlights = {}
local function updateESP()
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LP and plr.Character then
            local role = "Innocent"
            for _, t in ipairs(plr.Character:GetChildren()) do
                if t:IsA("Tool") then
                    if t.Name:lower():find("knife") then role = "Murderer" end
                    if t.Name:lower():find("gun") then role = "Sheriff" end
                end
            end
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

RunService.Heartbeat:Connect(updateESP)

--==================== ФАРМ (ПЛАВНАЯ ХОДЬБА) ====================
local function moveToPositionSlowly(targetPosition, duration)
    local char = LP.Character
    local hrp = getHRP()
    if not hrp then return end
    local startPosition = hrp.Position
    local startTime = tick()
    
    while true do
        if not CONFIG.AutoFarm then break end
        local elapsedTime = tick() - startTime
        local alpha = math.min(elapsedTime / duration, 1)
        char:PivotTo(CFrame.new(startPosition:Lerp(targetPosition, alpha)))
        if alpha >= 1 then
            task.wait(0.2)
            break
        end
        task.wait()
    end
end

local function collectCoins()
    local waypoint = getHRP() and getHRP().CFrame
    while CONFIG.AutoFarm do
        local coins = getCoins()
        local best, dist = nil, math.huge
        local hrp = getHRP()
        if hrp then
            for _, c in ipairs(coins) do
                local d = (c.Position - hrp.Position).Magnitude
                if d < dist then dist = d; best = c end
            end
        end

        if best and hrp then
            -- Если монета близко, идем к ней
            local duration = math.max(dist / CONFIG.Speed, 0.1)
            moveToPositionSlowly(best.Position, duration)
            task.wait(0.2)
        else
            task.wait(0.5)
        end
    end
    if waypoint then
        local hrp = getHRP()
        if hrp then hrp.CFrame = waypoint end
    end
end

--==================== UI ====================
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
title.Text = "❄ EXSUT CLUB | FARM"
title.TextColor3 = Color3.fromRGB(0, 170, 255)
title.Font = Enum.Font.GothamBlack
title.TextSize = 18
title.Parent = main

local farmBtn = Instance.new("TextButton")
farmBtn.Size = UDim2.new(1, -20, 0, 40)
farmBtn.Position = UDim2.new(0, 10, 0, 50)
farmBtn.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
farmBtn.Text = "Фарм: ВЫКЛ"
farmBtn.TextColor3 = Color3.new(1,1,1)
farmBtn.Font = Enum.Font.GothamBold
farmBtn.Parent = main
Instance.new("UICorner", farmBtn).CornerRadius = UDim.new(0, 6)

local espBtn = Instance.new("TextButton")
espBtn.Size = UDim2.new(1, -20, 0, 40)
espBtn.Position = UDim2.new(0, 10, 0, 100)
espBtn.BackgroundColor3 = Color3.fromRGB(0, 170, 255)
espBtn.Text = "ESP: ВКЛ"
espBtn.TextColor3 = Color3.new(1,1,1)
espBtn.Font = Enum.Font.GothamBold
espBtn.Parent = main
Instance.new("UICorner", espBtn).CornerRadius = UDim.new(0, 6)

farmBtn.MouseButton1Click:Connect(function()
    CONFIG.AutoFarm = not CONFIG.AutoFarm
    SCRIPT_RUNNING = true
    farmBtn.Text = CONFIG.AutoFarm and "Фарм: ВКЛ" or "Фарм: ВЫКЛ"
    farmBtn.BackgroundColor3 = CONFIG.AutoFarm and Color3.fromRGB(0, 100, 0) or Color3.fromRGB(40, 40, 40)
    if CONFIG.AutoFarm then
        task.spawn(collectCoins)
    end
end)

espBtn.MouseButton1Click:Connect(function()
    CONFIG.ESP = not CONFIG.ESP
    espBtn.Text = CONFIG.ESP and "ESP: ВКЛ" or "ESP: ВЫКЛ"
    espBtn.BackgroundColor3 = CONFIG.ESP and Color3.fromRGB(0, 170, 255) or Color3.fromRGB(40, 40, 40)
end)

print("ExsutClub V13 загружен! Ищет монеты на любых картах.")
