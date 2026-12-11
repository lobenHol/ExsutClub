-- WalkTo Farm (Без зависаний на собранных монетах)
local Players = game:GetService("Players")
local LP = Players.LocalPlayer

local isFarming = true
local speed = 40
local collected = {} -- Таблица для запоминания собранных монет

local function getCoins()
    local list = {}
    for _, obj in ipairs(workspace:GetDescendants()) do
        if (obj.Name == "Coin_Server" or obj.Name == "MainCoin") and obj:IsA("BasePart") then
            -- Если мы уже собирали эту монету, пропускаем её
            if not collected[obj] then
                table.insert(list, obj)
            end
        end
    end
    return list
end

task.spawn(function()
    while isFarming do
        local coins = getCoins()
        local hrp = LP.Character and LP.Character:FindFirstChild("HumanoidRootPart")
        local hum = LP.Character and LP.Character:FindFirstChildOfClass("Humanoid")
        
        if hrp and hum and #coins > 0 then
            hum.WalkSpeed = speed
            
            local best, dist = nil, math.huge
            for _, c in ipairs(coins) do
                local d = (c.Position - hrp.Position).Magnitude
                if d < dist then dist = d; best = c end
            end
            
            if best then
                -- Если монета очень близко (меньше 2 стадов), считаем её собранной
                if dist < 2 then
                    collected[best] = true
                    task.wait(0.1)
                else
                    hum:MoveTo(best.Position)
                    task.wait(0.3)
                end
            else
                task.wait(0.1)
            end
        else
            task.wait(0.1)
        end
    end
end)

print("WalkTo Farm запущен! Больше не зависает на монетах.")
