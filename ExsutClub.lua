--============================================================
-- ExsutClub V56 | FIX NOCLIP + FARM
--============================================================
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local TeleportService = game:GetService("TeleportService")
local VirtualUser = game:GetService("VirtualUser")
local LP = Players.LocalPlayer
local Camera = workspace.CurrentCamera

local CONFIG = {
    FarmMode = "None", -- "Main", "Under", "TP"
    Speed = 35,
    Noclip = true,
    AntiMurderer = true,
    AntiAFK = true,
    Aimbot_Sheriff = false,
    Aimbot_Murderer = false,
    KillAura = false,
    KnifeRange = 25,
    ESP_Roles = true,
    Xray = false,
    Fullbright = false,
    GodMode = false,
    Fly = false,
    FlySpeed = 50,
    AntiFling = true,
    Music = false,
    GunGrabber = false,
    BigHitbox = false,
    AutoReconnect = true,
}

local highlights = {}
local roleCache = {}
local flyVel
local collected = {}
local isUnderMap = false
local musicSound = nil
local originalSizes = {}

-- 1. Анти-АФК
LP.Idled:Connect(function()
    VirtualUser:ClickButton2(Vector2.new())
end)

-- 2. Проверка лобби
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

-- 3. Поиск монет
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

-- 4. Определение роли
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

-- 5. ESP Ролей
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

-- 6. Аимбот
RunService.RenderStepped:Connect(function()
    local myHrp = LP.Character and LP.Character:FindFirstChild("HumanoidRootPart")
    if not myHrp then return end
    local target = nil
    local shortestDist = 500
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LP and plr.Character then
            local role = detectRole(plr)
            local isTarget = (role == "Sheriff" and CONFIG.Aimbot_Sheriff) or (role == "Murderer" and CONFIG.Aimbot_Murderer)
            if isTarget then
                local hrp = plr.Character:FindFirstChild("HumanoidRootPart")
                if hrp and (hrp.Position - myHrp.Position).Magnitude < shortestDist then
                    shortestDist = (hrp.Position - myHrp.Position).Magnitude
                    target = hrp
                end
            end
        end
    end
    if target then Camera.CFrame = CFrame.new(Camera.CFrame.Position, target.Position) end
end)

-- 7. Kill Aura
local lastAttack = tick()
RunService.Heartbeat:Connect(function()
    if not CONFIG.KillAura then return end
    if (tick() - lastAttack) < 0.1 then return end
    pcall(function()
        local char = LP.Character
        if not char then return end
        local knife = LP.Backpack:FindFirstChild("Knife") or char:FindFirstChild("Knife")
        if knife and knife:IsA("Tool") then
            for _, plr in ipairs(Players:GetPlayers()) do
                if plr ~= LP and plr.Character then
                    local enemyRoot = plr.Character:FindFirstChild("HumanoidRootPart")
                    if enemyRoot then
                        local dist = (enemyRoot.Position - char.HumanoidRootPart.Position).Magnitude
                        if dist <= CONFIG.KnifeRange then
                            VirtualUser:ClickButton1(Vector2.new())
                            firetouchinterest(enemyRoot, knife.Handle, 1)
                            firetouchinterest(enemyRoot, knife.Handle, 0)
                            lastAttack = tick()
                        end
                    end
                end
            end
        end
    end)
end)

-- 8. Fly
RunService.RenderStepped:Connect(function()
    if not CONFIG.Fly then 
        if flyVel then flyVel:Destroy(); flyVel = nil end
        return 
    end
    local char = LP.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    if not hrp then return end
    if not flyVel then
        flyVel = Instance.new("BodyVelocity")
        flyVel.MaxForce = Vector3.new(math.huge, math.huge, math.huge)
        flyVel.Parent = hrp
    end
    local dir = Vector3.new()
    if UIS:IsKeyDown(Enum.KeyCode.W) then dir = dir + Camera.CFrame.LookVector end
    if UIS:IsKeyDown(Enum.KeyCode.S) then dir = dir - Camera.CFrame.LookVector end
    if UIS:IsKeyDown(Enum.KeyCode.A) then dir = dir - Camera.CFrame.RightVector end
    if UIS:IsKeyDown(Enum.KeyCode.D) then dir = dir + Camera.CFrame.RightVector end
    if UIS:IsKeyDown(Enum.KeyCode.Space) then dir = dir + Vector3.new(0,1,0) end
    if UIS:IsKeyDown(Enum.KeyCode.LeftControl) then dir = dir - Vector3.new(0,1,0) end
    flyVel.Velocity = dir.Magnitude > 0 and dir.Unit * CONFIG.FlySpeed or Vector3.new(0,0,0)
end)

-- 9. Godmode
local function GodMode()
    if LP.Character then
        local hum = LP.Character:FindFirstChild("Humanoid")
        if hum then
            local accessories = {}
            for _, accessory in pairs(hum:GetAccessories()) do
                table.insert(accessories, accessory:Clone())
            end
            hum.Name = "boop"
            local v = LP.Character["boop"]:Clone()
            v.Parent = LP.Character
            v.Name = "Humanoid"
            task.wait(0.1)
            LP.Character["boop"]:Destroy()
            workspace.CurrentCamera.CameraSubject = LP.Character.Humanoid
            for _, accessory in pairs(accessories) do
                LP.Character.Humanoid:AddAccessory(accessory)
            end
            LP.Character.Animate.Disabled = true
            task.wait(0.1)
            LP.Character.Animate.Disabled = false
        end
    end
end

-- 10. Анти-Флинг
RunService.Heartbeat:Connect(function()
    if not CONFIG.AntiFling then return end
    local char = LP.Character
    if not char then return end
    local hrp = char:FindFirstChild("HumanoidRootPart")
    if hrp then
        local bav = hrp:FindFirstChild("BodyAngularVelocity")
        if bav then bav:Destroy() end
    end
end)

-- 11. Xray
RunService.Heartbeat:Connect(function()
    if not CONFIG.Xray then return end
    for _, v in ipairs(workspace:GetDescendants()) do
        if v:IsA("BasePart") and not v.Parent:FindFirstChild("Humanoid") then
            v.LocalTransparencyModifier = 0.75
        end
    end
end)

-- 12. Fullbright
RunService.Heartbeat:Connect(function()
    if not CONFIG.Fullbright then return end
    game:GetService("Lighting").Ambient = Color3.fromRGB(255, 255, 255)
    game:GetService("Lighting").OutdoorAmbient = Color3.fromRGB(255, 255, 255)
end)

-- 13. Музыка
task.spawn(function()
    while true do
        task.wait(1)
        if CONFIG.Music then
            if not musicSound then
                musicSound = Instance.new("Sound")
                musicSound.SoundId = "rbxassetid://9046863579"
                musicSound.Looped = true
                musicSound.Volume = 0.5
                musicSound.Parent = workspace
                musicSound:Play()
            end
        else
            if musicSound then
                musicSound:Destroy()
                musicSound = nil
            end
        end
    end
end)

-- 14. Gun Grabber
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

-- 15. Big Hitbox
RunService.Heartbeat:Connect(function()
    if not CONFIG.BigHitbox then return end
    local char = LP.Character
    if not char then return end
    for _, p in ipairs(char:GetDescendants()) do
        if p:IsA("BasePart") then
            p.Size = Vector3.new(6, 6, 6)
            p.Transparency = 0.5
        end
    end
end)

-- 16. НОКЛИП (Добавлен)
RunService.Stepped:Connect(function()
    if not LP.Character then return end
    if CONFIG.Noclip or CONFIG.FarmMode ~= "None" then
        for _, p in ipairs(LP.Character:GetDescendants()) do
            if p:IsA("BasePart") then p.CanCollide = false end
        end
    end
end)

-- 17. АВТОФАРМ (3 РЕЖИМА)
task.spawn(function()
    while true do
        task.wait(0.5)
        if CONFIG.FarmMode ~= "None" then
            if isInLobby() then
                task.wait(1)
                continue
            end

            local char = LP.Character
            local hrp = char and char:FindFirstChild("HumanoidRootPart")
            if hrp then
                local coins = getCoins()
                if #coins == 0 then task.wait(1); continue end

                -- Анти-Мардер
                if CONFIG.AntiMurderer then
                    local murdererHrp = nil
                    for _, plr in ipairs(Players:GetPlayers()) do
                        if plr ~= LP and plr.Character and detectRole(plr) == "Murderer" then
                            murdererHrp = plr.Character:FindFirstChild("HumanoidRootPart")
                            break
                        end
                    end
                    if murdererHrp and (murdererHrp.Position - hrp.Position).Magnitude < 25 then
                        if CONFIG.FarmMode == "Main" then
                            local dirAway = (hrp.Position - murdererHrp.Position).Unit
                            hrp.CFrame = CFrame.new(hrp.Position + dirAway * 10)
                            task.wait(0.2)
                            continue
                        elseif CONFIG.FarmMode == "Under" then
                            hrp.CFrame = CFrame.new(hrp.Position.X, hrp.Position.Y - 3, hrp.Position.Z)
                            isUnderMap = true
                            task.wait(0.2)
                        end
                    elseif isUnderMap then
                        hrp.CFrame = CFrame.new(hrp.Position.X, hrp.Position.Y + 3, hrp.Position.Z)
                        isUnderMap = false
                    end
                end

                -- Поиск ближайшей монеты
                local best, dist = nil, math.huge
                for _, c in ipairs(coins) do
                    local d = (c.Position - hrp.Position).Magnitude
                    if d < dist then dist = d; best = c end
                end

                if best then
                    if CONFIG.FarmMode == "Main" then
                        -- Плавный полет
                        if not flyVel then
                            flyVel = Instance.new("BodyVelocity")
                            flyVel.MaxForce = Vector3.new(math.huge, math.huge, math.huge)
                            flyVel.Parent = hrp
                        end
                        local targetPos = best.Position
                        if isUnderMap then
                            targetPos = Vector3.new(targetPos.X, targetPos.Y - 3, targetPos.Z)
                        end
                        local dir = (targetPos - hrp.Position).Unit
                        flyVel.Velocity = dir * CONFIG.Speed
                    elseif CONFIG.FarmMode == "Under" then
                        -- Под картой
                        hrp.CFrame = CFrame.new(best.Position.X, best.Position.Y - 3, best.Position.Z)
                        task.wait(0.15)
                    elseif CONFIG.FarmMode == "TP" then
                        -- Телепорт
                        hrp.CFrame = CFrame.new(best.Position - Vector3.new(0, 2.5, 0))
                        task.wait(0.15)
                    end
                    task.wait(0.05)
                else
                    task.wait(0.2)
                end
            end
        else
            if flyVel then flyVel:Destroy(); flyVel = nil end
            task.wait(0.5)
        end
    end
end)

-- 18. АВТО-РЕКОННЕКТ
LP.OnTeleport:Connect(function()
    if CONFIG.FarmMode ~= "None" and CONFIG.AutoReconnect then
        task.wait(5)
        pcall(function() TeleportService:Teleport(game.PlaceId, LP) end)
    end
end)

-- 19. UI (Панель)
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
title.Text = "❄ EXSUT CLUB | V56"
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

local function createFarmModeBtn(parent, text, mode)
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
    btn.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
    btn.Text = "ВЫКЛ"
    btn.TextColor3 = Color3.new(1,1,1)
    btn.Font = Enum.Font.GothamBold
    btn.TextSize = 12
    Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 4)
    btn.MouseButton1Click:Connect(function()
        if CONFIG.FarmMode == mode then
            CONFIG.FarmMode = "None"
            btn.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
            btn.Text = "ВЫКЛ"
        else
            CONFIG.FarmMode = mode
            btn.BackgroundColor3 = Color3.fromRGB(0, 170, 255)
            btn.Text = "ВКЛ"
            for _, child in ipairs(parent:GetChildren()) do
                if child:IsA("Frame") then
                    local b = child:FindFirstChildWhichIsA("TextButton")
                    if b and b ~= btn then
                        b.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
                        b.Text = "ВЫКЛ"
                    end
                end
            end
        end
    end)
end

createFarmModeBtn(tabFarm, "💰 Фарм (Основной)", "Main")
createFarmModeBtn(tabFarm, "🗺️ Фарм (Под картой)", "Under")
createFarmModeBtn(tabFarm, "⚡ Фарм (Телепорт)", "TP")
createSlider(tabFarm, "Скорость фарма", 10, 100, 35, function(val) CONFIG.Speed = val end)
createToggle(tabFarm, "🛡️ Анти-АФК", true, function(s) CONFIG.AntiAFK = s end)
createToggle(tabFarm, "🛡️ Анти-Мардер", true, function(s) CONFIG.AntiMurderer = s end)

createToggle(tabVisual, "👁️ Роль ESP", true, function(s) CONFIG.ESP_Roles = s end)
createToggle(tabVisual, "🎯 Аим (Убийца)", false, function(s) CONFIG.Aimbot_Murderer = s end)
createToggle(tabVisual, "🎯 Аим (Шериф)", false, function(s) CONFIG.Aimbot_Sheriff = s end)
createToggle(tabVisual, "🌀 Fly + Noclip", false, function(s) CONFIG.Fly = s end)
createToggle(tabVisual, "📡 X-Ray", false, function(s) CONFIG.Xray = s end)
createToggle(tabVisual, "💡 Fullbright", false, function(s) CONFIG.Fullbright = s end)

createToggle(tabMisc, "🛡️ Режим Бога", false, function(s) CONFIG.GodMode = s end)
createToggle(tabMisc, "🏃 Speed Hack", false, function(s) CONFIG.SpeedHack = s end)
createToggle(tabMisc, "🎵 Музыка", false, function(s) CONFIG.Music = s end)
createToggle(tabMisc, "🔫 Gun Grabber", false, function(s) CONFIG.GunGrabber = s end)
createToggle(tabMisc, "📦 Большой Хитбокс", false, function(s) CONFIG.BigHitbox = s end)
createToggle(tabMisc, "🛡️ Анти-Флинг", true, function(s) CONFIG.AntiFling = s end)
createToggle(tabMisc, "🔄 Авто-Реконнект", true, function(s) CONFIG.AutoReconnect = s end)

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

print("ExsutClub V56 загружен! Ноклип + Все режимы фарма.")
