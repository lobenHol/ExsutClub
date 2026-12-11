--============================================================
-- ExsutClub | Fly Farm (Флай + Ноклип + Сбор монет)
--============================================================
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local LP = Players.LocalPlayer

local isFarming = true
local speed = 50 -- Скорость полета
local collected = {}
local flyVelocity

-- 1. Ищем монеты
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

-- 2. Флай и Ноклип
RunService.Stepped:Connect(function()
    if not isFarming then return end
    local char = LP.Character
    if not char then return end
    
    -- Ноклип
    for _, p in ipairs(char:GetDescendants()) do
        if p:IsA("BasePart") and p.CanCollide then
            p.CanCollide = false
        end
    end
end)

-- 3. Основной цикл полета к монетам
task.spawn(function()
    while isFarming do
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
                -- Если долетели до монеты (ближе 3 стадов), считаем собранной
                if dist < 3 then
                    collected[best] = true
                    if flyVelocity then flyVelocity:Destroy(); flyVelocity = nil end
                    task.wait(0.1)
                else
                    -- Летим к монете
                    if not flyVelocity then
                        flyVelocity = Instance.new("BodyVelocity")
                        flyVelocity.Name = "FarmFly"
                        flyVelocity.MaxForce = Vector3.new(math.huge, math.huge, math.huge)
                        flyVelocity.Parent = hrp
                    end
                    -- Направление к монете
                    local targetPos = best.Position
                    local dir = (targetPos - hrp.Position).Unit
                    flyVelocity.Velocity = dir * speed
                    task.wait(0.1)
                end
            else
                if flyVelocity then flyVelocity:Destroy(); flyVelocity = nil end
                task.wait(0.5)
            end
        else
            task.wait(0.5)
        end
    end
end)

print("Fly Farm запущен! Летает сквозь стены к монетам.")
