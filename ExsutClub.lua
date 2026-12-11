--============================================================
-- ExsutClub Hub | Walk Farm + ESP
-- Автор оригинала: Zynic (адаптировано)
--============================================================
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local LP = Players.LocalPlayer

-- Загружаем Octree
local Octree = loadstring(game:HttpGet("https://raw.githubusercontent.com/Sleitnick/rbxts-octo-tree/main/src/init.lua", true))()

local rt = {
    octree = Octree.new(),
    coinContainer = nil,
    Material = Enum.Material.Ice,
    radius = 200,
    walkspeed = 30,
    touchedCoins = {},
    positionChangeConnections = setmetatable({}, { __mode = "v" }),
    MainGUI = LP:WaitForChild("PlayerGui"):WaitForChild("MainGUI"),
    ESP = true,
    AutoFarm = false,
}

local function getChar() return LP.Character end
local function getHRP() local c = getChar(); return c and c:FindFirstChild("HumanoidRootPart") end

-- ==================== ESP ====================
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
            if rt.ESP then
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

-- ==================== ФАРМ (Zynic) ====================
function rt:Character() : (Model)
    return self.player.Character or self.player.CharacterAdded:Wait()
end

function rt:Map() : (Model | nil)
    for _, v in workspace:GetDescendants() do
        if v:IsA("Model") and v.Name == "Base" then
            return v.Parent
        end
    end
    return nil
end

function rt.Disconnect(connection:RBXScriptConnection)
    if typeof(connection) ~= "RBXScriptConnection" then return end
    if connection.Connected then connection:Disconnect() end
end

local function isCoinTouched(coin)
    return rt.touchedCoins[coin]
end

local function markCoinAsTouched(coin)
    rt.touchedCoins[coin] = true
    local node = rt.octree:FindFirstNode(coin)
    if node then rt.octree:RemoveNode(node) end
end

local function setupTouchTracking(coin)
    local touchInterest = coin:FindFirstChildWhichIsA("TouchTransmitter")
    if touchInterest then
        local connection
        connection = touchInterest.AncestryChanged:Connect(function(_, parent)
            if parent == nil then
                markCoinAsTouched(coin)
                rt.Disconnect(connection)
            end
        end)
        rt.positionChangeConnections[coin] = connection
    end
end

local function setupPositionTracking(coin: MeshPart, LastPositonY: number)
    local connection
    connection = coin:GetPropertyChangedSignal("Position"):Connect(function()
        local currentY = coin.Position.Y
        if LastPositonY and LastPositonY ~= currentY then
            markCoinAsTouched(coin)
            rt.Disconnect(connection)
            coin:Destroy()
            return
        end
    end)
    rt.positionChangeConnections[coin] = connection
end

local function populateOctree()
    rt.octree:ClearAllNodes()
    for _, descendant in pairs(rt.coinContainer:GetDescendants()) do
        if descendant:IsA("TouchTransmitter") then
            local parentCoin = descendant.Parent
            if not isCoinTouched(parentCoin) then
                rt.octree:CreateNode(parentCoin.Position, parentCoin)
                setupTouchTracking(parentCoin)
            end
            setupPositionTracking(parentCoin, parentCoin.Position.Y)
        end
    end
    rt.Added = rt.coinContainer.DescendantAdded:Connect(function(descendant)
        if descendant:IsA("MeshPart") and descendant.Material == rt.Material then
            local parentCoin = descendant.Parent
            if not isCoinTouched(parentCoin) then
                rt.octree:CreateNode(parentCoin.Position, parentCoin)
                setupTouchTracking(parentCoin)
                setupPositionTracking(parentCoin, parentCoin.Position.Y)
            end
        end
    end)
    rt.Removing = rt.coinContainer.DescendantRemoving:Connect(function(descendant)
        if descendant:IsA("TouchTransmitter") and descendant.Parent.Name == "Coin_Server" then
            local parentCoin = descendant.Parent
            if isCoinTouched(parentCoin) then
                markCoinAsTouched(parentCoin)
            end
        end
    end)
end

local function moveToPositionSlowly(targetPosition: Vector3, duration: number)
    rt.humanoidRootPart = rt:Character().PrimaryPart
    local startPosition = rt.humanoidRootPart.Position
    local startTime = tick()
    while true do
        local elapsedTime = tick() - startTime
        local alpha = math.min(elapsedTime / duration, 1)
        rt:Character():PivotTo(CFrame.new(startPosition:Lerp(targetPosition, alpha)))
        if alpha >= 1 then
            task.wait(0.2)
            break
        end
        task.wait()
    end
end

local function collectCoins()
    rt.coinContainer = rt:Map():FindFirstChild("CoinContainer")
    if not rt.coinContainer then
        warn("CoinContainer not found!")
        return
    end
    rt.waypoint = rt:Character():GetPivot()
    populateOctree()
    while rt.AutoFarm do
        if rt.MainGUI:WaitForChild("Game").CoinBags.Container.SnowToken.FullBagIcon.Visible then
            print("Full bag")
            break
        end
        local nearestNode = rt.octree:GetNearest(rt:Character().PrimaryPart.Position, rt.radius, 1)[1]
        if nearestNode then
            local closestCoin = nearestNode.Object
            if not isCoinTouched(closestCoin) then
                local closestCoinPosition = closestCoin.Position
                local distance = (rt:Character().PrimaryPart.Position - closestCoinPosition).Magnitude
                local duration = distance / rt.walkspeed
                moveToPositionSlowly(closestCoinPosition, duration)
                markCoinAsTouched(closestCoin)
                task.wait(0.2)
            end
        else
            task.wait(1)
        end
    end
    if rt.TpBackToStart then
        rt:Character():PivotTo(rt.waypoint)
    end
end

-- ==================== UI ====================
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
title.Text = "EXSUT CLUB | HUB"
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
    rt.AutoFarm = not rt.AutoFarm
    farmBtn.Text = rt.AutoFarm and "Фарм: ВКЛ" or "Фарм: ВЫКЛ"
    farmBtn.BackgroundColor3 = rt.AutoFarm and Color3.fromRGB(0, 100, 0) or Color3.fromRGB(40, 40, 40)
    if rt.AutoFarm then
        task.spawn(collectCoins)
    end
end)

espBtn.MouseButton1Click:Connect(function()
    rt.ESP = not rt.ESP
    espBtn.Text = rt.ESP and "ESP: ВКЛ" or "ESP: ВЫКЛ"
    espBtn.BackgroundColor3 = rt.ESP and Color3.fromRGB(0, 170, 255) or Color3.fromRGB(40, 40, 40)
end)

print("ExsutClub Hub загружен!")
