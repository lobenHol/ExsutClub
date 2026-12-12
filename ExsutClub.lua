--============================================================
-- ExsutClub V52 | PULSE HUB STYLE (Anti-Murderer UnderMap)
--============================================================
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TeleportService = game:GetService("TeleportService")
local UIS = game:GetService("UserInputService")
local Lighting = game:GetService("Lighting")
local CollectionService = game:GetService("CollectionService")
local LP = Players.LocalPlayer

local CONFIG = {
    AutoFarm = false,
    Speed = 50,
    Noclip = true,
    ESP_Roles = true,
    AimbotSheriff = false,
    AimbotMurderer = false,
    GodMode = false,
    Fly = false,
    SpeedHack = false,
    AntiAFK = true,
    RoleNotifier = true,
    AutoReconnect = true,
    BigHitbox = false,
    GunGrabber = false,
    InfiniteJump = false,
    KillAura = false,
    AntiMurderer = true,
    LowGFX = false,
    HitboxDebug = false,
}

local collected = {}
local highlights = {}
local roleCache = {}
local flyVel
local currentTarget = nil
local nextTarget = nil
local originalSizes = {}
local savedEffects = {}
local debugBoxes = {}
local isUnderMap = false

-- 1. Проверка лобби
local function isInLobby()
    local gui = LP:FindFirstChild("PlayerGui")
    if not gui then return true end
    for _, v in ipairs(gui:GetDescendants()) do
        if v:IsA("TextLabel") and (v.Text:find("Игра начинается") or v.Text:find("Waiting for your turn")) then
            return true
        end
    end
    return false
end

-- 2. Поиск монет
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

-- 3. Определение роли
local function detectRole(plr)
    if not plr.Character then return "Innocent" end
    local attrRole = plr:GetAttribute("Role") or plr.Character:GetAttribute("Role")
    if attrRole then
        if tostring(attrRole):lower():find("murder") then return "Murderer" end
        if tostring(attrRole):lower():find("sheriff") then return "Sheriff" end
    end
    for _, t in ipairs(plr.Character:GetChildren()) do
        if t:IsA("Tool") then
            if t.Name:lower():find("knife") then return "Murderer" end
            if t.Name:lower():find("gun") or t.Name:lower():find("revolver") then return "Sheriff" end
        end
    end
    local bp = plr:FindFirstChild("Backpack")
    if bp then
        for _, t in ipairs(bp:GetChildren()) do
            if t:IsA("Tool") then
                if t.Name:lower():find("knife") then return "Murderer" end
                if t.Name:lower():find("gun") or t.Name:lower():find("revolver") then return "Sheriff" end
            end
        end
    end
    return "Innocent"
end

-- 4. ESP Ролей
local function updateESP()
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LP and plr.Character then
            local role = detectRole(plr)
            if roleCache[plr] ~= role then roleCache[plr] = role end
            if CONFIG.ESP_Roles then
                local show = false
                if role == "Murderer" or role == "Sheriff" then show = true
                elseif role == "Innocent" and roleCache[plr] then show = true end

                if show then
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
            else
                if highlights[plr] then highlights[plr]:Destroy(); highlights[plr] = nil end
            end
        end
    end
end
RunService.Heartbeat:Connect(updateESP)

-- 5. Уведомитель ролей
local notified = false
RunService.Heartbeat:Connect(function()
    if not CONFIG.RoleNotifier or notified then return end
    local char = LP.Character
    if char then
        local role = detectRole(LP)
        if role == "Murderer" then
            game:GetService("StarterGui"):SetCore("SendNotification", {Title="Роль", Text="Ты Убийца!", Duration=5})
            notified = true
        elseif role == "Sheriff" then
            game:GetService("StarterGui"):SetCore("SendNotification", {Title="Роль", Text="Ты Шериф!", Duration=5})
            notified = true
        end
    end
end)
LP.CharacterAdded:Connect(function() 
    notified = false; roleCache = {}; collected = {}; currentTarget = nil; nextTarget = nil; isUnderMap = false
    if flyVel then flyVel:Destroy(); flyVel = nil end
end)

-- 6. Аимбот
RunService.RenderStepped:Connect(function()
    local myHrp = LP.Character and LP.Character:FindFirstChild("HumanoidRootPart")
    if not myHrp then return end
    local target = nil
    local shortestDist = 500
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LP and plr.Character then
            local role = detectRole(plr)
            local isTarget = (role == "Sheriff" and CONFIG.AimbotSheriff) or (role == "Murderer" and CONFIG.AimbotMurderer)
            if isTarget then
                local hrp = plr.Character:FindFirstChild("HumanoidRootPart")
                if hrp and (hrp.Position - myHrp.Position).Magnitude < shortestDist then
                    shortestDist = (hrp.Position - myHrp.Position).Magnitude
                    target = hrp
                end
            end
        end
    end
    if target then workspace.CurrentCamera.CFrame = CFrame.new(workspace.CurrentCamera.CFrame.Position, target.Position) end
end)

-- 7. Kill Aura
RunService.Heartbeat:Connect(function()
    if not CONFIG.KillAura then return end
    local char = LP.Character
    if not char then return end
    local role = detectRole(LP)
    if role ~= "Murderer" then return end
    local myHrp = char:FindFirstChild("HumanoidRootPart")
    if not myHrp then return end
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LP and plr.Character then
            local thrp = plr.Character:FindFirstChild("HumanoidRootPart")
            if thrp and (thrp.Position - myHrp.Position).Magnitude < 15 then
                local knife = char:FindFirstChild("Knife")
                if knife then pcall(function() knife:Activate() end) end
            end
        end
    end
end)

-- 8. Режим Бога
RunService.Heartbeat:Connect(function()
    if not CONFIG.GodMode then return end
    local hum = LP.Character and LP.Character:FindFirstChildOfClass("Humanoid")
    if hum then hum.Health = hum.MaxHealth end
end)

-- 9. Big Hitbox
RunService.Heartbeat:Connect(function()
    if not CONFIG.BigHitbox then return end
    local char = LP.Character
    if not char then return end
    for _, p in ipairs(char:GetDescendants()) do
        if p:IsA("BasePart") then
            if not originalSizes[p] then originalSizes[p] = p.Size end
            p.Size = Vector3.new(6, 6, 6)
            p.Transparency = 0.5
        end
    end
end)

-- 10. Gun Grabber
task.spawn(function()
    while true do
        task.wait(0.5)
        if CONFIG.GunGrabber then
            local hrp = LP.Character and LP.Character:FindFirstChild("HumanoidRootPart")
            if hrp then
                for _, obj in ipairs(workspace:GetDescendants()) do
                    if obj:IsA("Tool") and (obj.Name:lower():find("gun") or obj.Name:lower():find("revolver")) then
                        if obj:FindFirstChild("Handle") then
                            hrp.CFrame = CFrame.new(obj.Handle.Position + Vector3.new(0, 3, 0))
                            break
                        end
                    end
                end
            end
        end
    end
end)

-- 11. Infinite Jump
UIS.JumpRequest:Connect(function()
    if CONFIG.InfiniteJump then
        local char = LP.Character
        if char then
            local hum = char:FindFirstChildOfClass("Humanoid")
            if hum then hum:ChangeState(Enum.HumanoidStateType.Jumping) end
        end
    end
end)

-- 12. Ноклип + Fly + Speed
RunService.Stepped:Connect(function()
    if not LP.Character then return end
    if CONFIG.Noclip or CONFIG.AutoFarm or CONFIG.Fly then
        for _, p in ipairs(LP.Character:GetDescendants()) do
            if p:IsA("BasePart") then p.CanCollide = false end
        end
    end
    if CONFIG.SpeedHack then
        local hum = LP.Character:FindFirstChildOfClass("Humanoid")
        if hum then hum.WalkSpeed = 50 end
    end
end)

local manualVel
RunService.RenderStepped:Connect(function()
    if not CONFIG.Fly then 
        if manualVel then manualVel:Destroy(); manualVel = nil end
        return 
    end
    local hrp = LP.Character and LP.Character:FindFirstChild("HumanoidRootPart")
    if not hrp then return end
    if not manualVel then
        manualVel = Instance.new("BodyVelocity")
        manualVel.MaxForce = Vector3.new(math.huge, math.huge, math.huge)
        manualVel.Parent = hrp
    end
    local camera = workspace.CurrentCamera
    local dir = Vector3.new()
    if UIS:IsKeyDown(Enum.KeyCode.W) then dir = dir + camera.CFrame.LookVector end
    if UIS:IsKeyDown(Enum.KeyCode.S) then dir = dir - camera.CFrame.LookVector end
    if UIS:IsKeyDown(Enum.KeyCode.A) then dir = dir - camera.CFrame.RightVector end
    if UIS:IsKeyDown(Enum.KeyCode.D) then dir = dir + camera.CFrame.RightVector end
    if UIS:IsKeyDown(Enum.KeyCode.Space) then dir = dir + Vector3.new(0,1,0) end
    if UIS:IsKeyDown(Enum.KeyCode.LeftControl) then dir = dir - Vector3.new(0,1,0) end
    manualVel.Velocity = dir.Magnitude > 0 and dir.Unit * 50 or Vector3.new(0,0,0)
end)

-- 13. Low GFX
local function setLowEffects(enabled)
    for _, instance in ipairs(game:GetDescendants()) do
        if instance:IsA("ParticleEmitter") or instance:IsA("Trail") or instance:IsA("Beam") 
        or instance:IsA("BloomEffect") or instance:IsA("BlurEffect") or instance:IsA("ColorCorrectionEffect") 
        or instance:IsA("DepthOfFieldEffect") or instance:IsA("SunRaysEffect") then
            if enabled then
                if savedEffects[instance] == nil then savedEffects[instance] = instance.Enabled end
                instance.Enabled = false
            else
                if savedEffects[instance] ~= nil then
                    instance.Enabled = savedEffects[instance]
                    savedEffects[instance] = nil
                end
            end
        end
    end
end

-- 14. Hitbox Debug
local function setHitboxDebug(enabled)
    if enabled then
        for _, instance in ipairs(CollectionService:GetTagged("DebugHitbox")) do
            if instance:IsA("BasePart") and not debugBoxes[instance] then
                local box = Instance.new("SelectionBox")
                box.Adornee = instance
                box.Color3 = Color3.fromRGB(80, 220, 255)
                box.LineThickness = 0.04
                box.SurfaceTransparency = 0.85
                box.Parent = instance
                debugBoxes[instance] = box
            end
        end
    else
        for part, box in pairs(debugBoxes) do
            box:Destroy()
            debugBoxes[part] = nil
        end
    end
end

-- 15. СМАРТ-АВТОФАРМ (С обходом убийцы под картой)
task.spawn(function()
    while true do
        if CONFIG.AutoFarm then
            if isInLobby() then
                task.wait(1)
                continue
            end

            local bagCount = LP:GetAttribute("BagCount") or 0
            if bagCount >= 40 then
                task.wait(2)
                continue
            end

            local coins = getCoins()
            if #coins == 0 then
                task.wait(1)
                continue
            end

            local hrp = LP.Character and LP.Character:FindFirstChild("HumanoidRootPart")
            if hrp then
                -- Логика Анти-Мардера
                local murdererHrp = nil
                if CONFIG.AntiMurderer then
                    for _, plr in ipairs(Players:GetPlayers()) do
                        if plr ~= LP and plr.Character and detectRole(plr) == "Murderer" then
                            murdererHrp = plr.Character:FindFirstChild("HumanoidRootPart")
                            break
                        end
                    end
                end

                local needUnderMap = false
                if murdererHrp and (murdererHrp.Position - hrp.Position).Magnitude < 25 then
                    needUnderMap = true
                end

                if needUnderMap and not isUnderMap then
                    -- Опускаемся под карту
                    isUnderMap = true
                    hrp.CFrame = CFrame.new(hrp.Position.X, hrp.Position.Y - 3, hrp.Position.Z)
                elseif not needUnderMap and isUnderMap then
                    -- Возвращаемся наверх
                    isUnderMap = false
                    hrp.CFrame = CFrame.new(hrp.Position.X, hrp.Position.Y + 3, hrp.Position.Z)
                end

                if currentTarget and (not currentTarget.Parent or collected[currentTarget]) then
                    currentTarget = nextTarget
                    nextTarget = nil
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

                if currentTarget and not nextTarget then
                    for _, c in ipairs(coins) do
                        if c ~= currentTarget and not collected[c] then
                            nextTarget = c
                            break
                        end
                    end
                end

                if currentTarget then
                    local targetPos = currentTarget.Position
                    -- Если под картой, корректируем высоту
                    if isUnderMap then
                        targetPos = Vector3.new(targetPos.X, targetPos.Y - 3, targetPos.Z)
                    end
                    
                    local dist = (targetPos - hrp.Position).Magnitude
                    if dist < 3 then
                        if flyVel then flyVel:Destroy(); flyVel = nil end
                        task.wait(0.15)
                        collected[currentTarget] = true
                        currentTarget = nextTarget
                        nextTarget = nil
                        task.wait(0.05)
                    else
                        if not flyVel then
                            flyVel = Instance.new("BodyVelocity")
                            flyVel.MaxForce = Vector3.new(math.huge, math.huge, math.huge)
                            flyVel.Parent = hrp
                        end
                        local targetVel = (targetPos - hrp.Position).Unit * CONFIG.Speed
                        if dist < 10 then
                            targetVel = targetVel * (dist / 10)
                        end
                        flyVel.Velocity = targetVel
                        task.wait(0.05)
                    end
                else
                    if flyVel then flyVel.Velocity = Vector3.new(0,0,0) end
                    task.wait(0.2)
                end
            else task.wait(0.2) end
        else
            if flyVel then flyVel:Destroy(); flyVel = nil end
            task.wait(0.5)
        end
    end
end)

-- 16. Анти-АФК
task.spawn(function()
    while true do
        task.wait(60)
        if CONFIG.AntiAFK then
            local hum = LP.Character and LP.Character:FindFirstChildOfClass("Humanoid")
            if hum then hum:Move(Vector3.new(math.random(-1,1), 0, math.random(-1,1)), Vector3.new(0,0,0)) end
        end
    end
end)

-- 17. АВТО-РЕКОННЕКТ
LP.OnTeleport:Connect(function()
    if CONFIG.AutoFarm and CONFIG.AutoReconnect then
        task.wait(5)
        pcall(function() TeleportService:Teleport(game.PlaceId, LP) end)
    end
end)

-- 18. UI (Pulse Hub Style)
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
main.Size = UDim2.new(0, 520, 0, 420)
main.Position = UDim2.new(0.5, -260, 0.5, -210)
main.BackgroundColor3 = Color3.fromRGB(10, 10, 15)
main.BackgroundTransparency = 0.2
main.Active = true
main.Draggable = true
main.ClipsDescendants = true
main.Parent = gui
Instance.new("UICorner", main).CornerRadius = UDim.new(0, 10)
local stroke = Instance.new("UIStroke", main)
stroke.Color = Color3.fromRGB(0, 170, 255)
stroke.Thickness = 2

local bgImage = Instance.new("ImageLabel")
bgImage.Size = UDim2.new(1, 0, 1, 0)
bgImage.BackgroundTransparency = 1
bgImage.Image = "rbxassetid://137540618822053"
bgImage.ImageTransparency = 0.4
bgImage.ScaleType = Enum.ScaleType.Crop
bgImage.Parent = main

local topBar = Instance.new("Frame")
topBar.Size = UDim2.new(1, 0, 0, 45)
topBar.BackgroundTransparency = 0.4
topBar.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
topBar.Parent = main
Instance.new("UICorner", topBar).CornerRadius = UDim.new(0, 10)

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, -80, 1, 0)
title.BackgroundTransparency = 1
title.Text = "❄ EXSUT CLUB | V52"
title.TextColor3 = Color3.fromRGB(0, 170, 255)
title.Font = Enum.Font.GothamBlack
title.TextSize = 18
title.TextXAlignment = Enum.TextXAlignment.Left
title.Position = UDim2.new(0, 15, 0, 0)
title.Parent = topBar

local closeBtn = Instance.new("TextButton")
closeBtn.Size = UDim2.new(0, 30, 0, 30)
closeBtn.Position = UDim2.new(1, -40, 0, 7)
closeBtn.BackgroundColor3 = Color3.fromRGB(200, 30, 30)
closeBtn.Text = "X"
closeBtn.TextColor3 = Color3.new(1,1,1)
closeBtn.Parent = topBar
Instance.new("UICorner", closeBtn).CornerRadius = UDim.new(0, 6)

closeBtn.MouseButton1Click:Connect(function() main.Visible = false; openBtn.Visible = true end)
openBtn.MouseButton1Click:Connect(function() main.Visible = true; openBtn.Visible = false end)

local sideBar = Instance.new("Frame")
sideBar.Size = UDim2.new(0, 140, 1, -80)
sideBar.Position = UDim2.new(0, 10, 0, 50)
sideBar.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
sideBar.BackgroundTransparency = 0.5
sideBar.Parent = main
Instance.new("UICorner", sideBar).CornerRadius = UDim.new(0, 6)

local sideList = Instance.new("UIListLayout", sideBar)
sideList.Padding = UDim.new(0, 8)
sideList.HorizontalAlignment = Enum.HorizontalAlignment.Center

local content = Instance.new("Frame")
content.Size = UDim2.new(1, -160, 1, -85)
content.Position = UDim2.new(0, 155, 0, 50)
content.BackgroundTransparency = 1
content.Parent = main

local function createToggle(parent, text, defaultState, callback)
    local frame = Instance.new("Frame")
    frame.Size = UDim2.new(1, 0, 0, 35)
    frame.BackgroundTransparency = 1
    frame.Parent = parent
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
    btn.BackgroundTransparency = 0.5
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

local function createSlider(parent, text, min, max, default, callback)
    local frame = Instance.new("Frame")
    frame.Size = UDim2.new(1, 0, 0, 50)
    frame.BackgroundTransparency = 1
    frame.Parent = parent

    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(1, 0, 0, 20)
    lbl.BackgroundTransparency = 1
    lbl.Text = text..": "..default
    lbl.TextColor3 = Color3.fromRGB(220, 220, 220)
    lbl.Font = Enum.Font.Gotham
    lbl.TextSize = 13
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.Parent = frame

    local bar = Instance.new("Frame")
    bar.Size = UDim2.new(1, 0, 0, 6)
    bar.Position = UDim2.new(0, 0, 0, 25)
    bar.BackgroundColor3 = Color3.fromRGB(60, 60, 60)
    bar.Parent = frame
    Instance.new("UICorner", bar).CornerRadius = UDim.new(1, 0)

    local fill = Instance.new("Frame")
    fill.Size = UDim2.new((default - min)/(max - min), 0, 1, 0)
    fill.BackgroundColor3 = Color3.fromRGB(0, 170, 255)
    fill.Parent = bar
    Instance.new("UICorner", fill).CornerRadius = UDim.new(1, 0)

    local knob = Instance.new("Frame")
    knob.Size = UDim2.new(0, 14, 0, 14)
    knob.Position = UDim2.new((default - min)/(max - min), -7, 0.5, -7)
    knob.BackgroundColor3 = Color3.new(1,1,1)
    knob.Parent = bar
    Instance.new("UICorner", knob).CornerRadius = UDim.new(1, 0)

    local dragging = false
    bar.InputBegan:Connect(function(input) if input.UserInputType == Enum.UserInputType.MouseButton1 then dragging = true; main.Active = false end end)
    UIS.InputEnded:Connect(function(input) if input.UserInputType == Enum.UserInputType.MouseButton1 then dragging = false; main.Active = true end end)
    UIS.InputChanged:Connect(function(input)
        if dragging and input.UserInputType == Enum.UserInputType.MouseMovement then
            local mouseX = UIS:GetMouseLocation().X
            local barAbsX = bar.AbsolutePosition.X
            local barAbsW = bar.AbsoluteSize.X
            local pct = math.clamp((mouseX - barAbsX) / barAbsW, 0, 1)
            fill.Size = UDim2.new(pct, 0, 1, 0)
            knob.Position = UDim2.new(pct, -7, 0.5, -7)
            local val = math.floor(min + (max - min) * pct)
            lbl.Text = text..": "..val
            callback(val)
        end
    end)
end

local tabFarm = Instance.new("Frame", content)
tabFarm.Size = UDim2.new(1, 0, 1, 0)
tabFarm.BackgroundTransparency = 1
Instance.new("UIListLayout", tabFarm).Padding = UDim.new(0, 8)

local tabVisual = Instance.new("Frame", content)
tabVisual.Size = UDim2.new(1, 0, 1, 0)
tabVisual.BackgroundTransparency = 1
tabVisual.Visible = false
Instance.new("UIListLayout", tabVisual).Padding = UDim.new(0, 8)

local tabMisc = Instance.new("Frame", content)
tabMisc.Size = UDim2.new(1, 0, 1, 0)
tabMisc.BackgroundTransparency = 1
tabMisc.Visible = false
Instance.new("UIListLayout", tabMisc).Padding = UDim.new(0, 8)

createToggle(tabFarm, "💰 Монеты Auto Farm", false, function(s) CONFIG.AutoFarm = s end)
createSlider(tabFarm, "Скорость фарма", 10, 100, 50, function(val) CONFIG.Speed = val end)
createToggle(tabFarm, "🛡️ Анти-АФК", true, function(s) CONFIG.AntiAFK = s end)
createToggle(tabFarm, "🛡️ Анти-Мардер (Убегать)", true, function(s) CONFIG.AntiMurderer = s end)

createToggle(tabVisual, "👁️ Роль ESP", true, function(s) CONFIG.ESP_Roles = s end)
createToggle(tabVisual, "🎯 Аим (Убийца)", false, function(s) CONFIG.AimbotMurderer = s end)
createToggle(tabVisual, "🎯 Аим (Шериф)", false, function(s) CONFIG.AimbotSheriff = s end)
createToggle(tabVisual, "🌀 Fly + Noclip", false, function(s) CONFIG.Fly = s end)
createToggle(tabVisual, "⚙️ Low GFX (Оптимизация)", false, function(s) CONFIG.LowGFX = s; setLowEffects(s) end)
createToggle(tabVisual, "📏 Отладка Хитбоксов", false, function(s) CONFIG.HitboxDebug = s; setHitboxDebug(s) end)

createToggle(tabMisc, "🛡️ Режим Бога", false, function(s) CONFIG.GodMode = s end)
createToggle(tabMisc, "🏃 Speed Hack", false, function(s) CONFIG.SpeedHack = s end)
createToggle(tabMisc, "🔔 Уведомитель роли", true, function(s) CONFIG.RoleNotifier = s end)
createToggle(tabMisc, "🔄 Авто-Реконнект", true, function(s) CONFIG.AutoReconnect = s end)
createToggle(tabMisc, "📦 Большой Хитбокс", false, function(s) CONFIG.BigHitbox = s end)
createToggle(tabMisc, "🔫 Gun Grabber", false, function(s) CONFIG.GunGrabber = s end)
createToggle(tabMisc, "🦘 Бесконечный прыжок", false, function(s) CONFIG.InfiniteJump = s end)
createToggle(tabMisc, "🔪 Авто-Убийство (Kill Aura)", false, function(s) CONFIG.KillAura = s end)

local hopBtn = Instance.new("TextButton", tabMisc)
hopBtn.Size = UDim2.new(1, 0, 0, 35)
hopBtn.BackgroundColor3 = Color3.fromRGB(0, 170, 255)
hopBtn.BackgroundTransparency = 0.5
hopBtn.Text = "🌐 Сменить сервер (Server Hop)"
hopBtn.TextColor3 = Color3.new(1,1,1)
hopBtn.Font = Enum.Font.GothamBold
hopBtn.TextSize = 13
hopBtn.Parent = tabMisc
Instance.new("UICorner", hopBtn).CornerRadius = UDim.new(0, 4)
hopBtn.MouseButton1Click:Connect(function()
    pcall(function() TeleportService:Teleport(game.PlaceId, LP) end)
end)

local bottomFrame = Instance.new("Frame", main)
bottomFrame.Size = UDim2.new(1, 0, 0, 50)
bottomFrame.Position = UDim2.new(0, 0, 1, -50)
bottomFrame.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
bottomFrame.BackgroundTransparency = 0.5
bottomFrame.Parent = main

local avatar = Instance.new("ImageLabel", bottomFrame)
avatar.Size = UDim2.new(0, 36, 0, 36)
avatar.Position = UDim2.new(0, 10, 0.5, -18)
avatar.BackgroundTransparency = 1
avatar.Image = "rbxassetid://137540618822053"
avatar.Parent = bottomFrame
Instance.new("UICorner", avatar).CornerRadius = UDim.new(1, 0)

local tgText = Instance.new("TextLabel", bottomFrame)
tgText.Size = UDim2.new(1, -60, 1, 0)
tgText.Position = UDim2.new(0, 55, 0, 0)
tgText.BackgroundTransparency = 1
tgText.Text = "Telegram: @ExsutClub"
tgText.TextColor3 = Color3.fromRGB(0, 170, 255)
tgText.Font = Enum.Font.GothamBold
tgText.TextSize = 14
tgText.TextXAlignment = Enum.TextXAlignment.Left
tgText.Parent = bottomFrame
tgText.MouseButton1Click:Connect(function() 
    pcall(function() setclipboard("@ExsutClub") end) 
end)

local function addSideBtn(text, frameToOpen)
    local b = Instance.new("TextButton", sideBar)
    b.Size = UDim2.new(0, 120, 0, 30)
    b.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
    b.BackgroundTransparency = 0.5
    b.Text = text
    b.TextColor3 = Color3.fromRGB(0, 170, 255)
    b.Font = Enum.Font.GothamBold
    b.TextSize = 13
    Instance.new("UICorner", b).CornerRadius = UDim.new(0, 4)
    b.MouseButton1Click:Connect(function()
        tabFarm.Visible = false
        tabVisual.Visible = false
        tabMisc.Visible = false
        frameToOpen.Visible = true
    end)
end

addSideBtn("💰 Автофарм", tabFarm)
addSideBtn("👁️ Визуал", tabVisual)
addSideBtn("⚙️ Миск", tabMisc)

print("ExsutClub V52 загружен! Anti-Murderer UnderMap + Speed Slider.")
