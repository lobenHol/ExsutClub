--============================================================
-- ExsutClub V68 | FULL FIXED
-- AutoFarm (рекурсивный, ближайшая монета, дистанция от мардера)
-- AutoDeath (улучшенный поиск 0/40 + атрибуты + правый верх)
-- Прямоугольная панель профиля внизу | UI исправлен
--============================================================
if _G.ExsutClubLoaded then return end
_G.ExsutClubLoaded = true

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local TeleportService = game:GetService("TeleportService")
local LP = Players.LocalPlayer

local CONFIG = {
    AutoFarm = false,
    Speed = 45,
    Noclip = true,
    ESP_Roles = true,
    ESP_Coins = true,
    AimbotSheriff = false,
    AimbotMurderer = false,
    GodMode = false,
    AntiAFK = true,
    AntiMurderer = true,
    Fly = false,
    SpeedHack = false,
    InfiniteJump = false,
    KillAura = false,
    BigHitbox = false,
    GunGrabber = false,
    AutoDeath = true,
}

local collected = {}
local highlights = {}
local coinHighlights = {}
local roleCache = {}
local flyVel = nil
local manualVel = nil
local currentTarget = nil
local originalSizes = {}

local coinCache = {}
local lastCoinScan = 0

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

local function refreshCoinCache()
    local now = tick()
    if now - lastCoinScan < 0.4 then return end
    lastCoinScan = now
    coinCache = {}
    for _, obj in ipairs(workspace:GetDescendants()) do
        if (obj.Name == "Coin_Server" or obj.Name == "MainCoin") and obj:IsA("BasePart") then
            if not collected[obj] then
                table.insert(coinCache, obj)
            end
        end
    end
end

local function detectRole(plr)
    if not plr.Character then return "Innocent" end
    local attrRole = plr:GetAttribute("Role") or plr.Character:GetAttribute("Role")
    if attrRole then
        local roleStr = tostring(attrRole):lower()
        if roleStr:find("murder") then return "Murderer" end
        if roleStr:find("sheriff") then return "Sheriff" end
    end
    for _, container in ipairs({plr.Character, plr:FindFirstChild("Backpack")}) do
        if container then
            for _, t in ipairs(container:GetChildren()) do
                if t:IsA("Tool") then
                    local name = t.Name:lower()
                    if name:find("knife") then return "Murderer" end
                    if name:find("gun") or name:find("revolver") then return "Sheriff" end
                end
            end
        end
    end
    return "Innocent"
end

LP.CharacterAdded:Connect(function(char)
    if flyVel then flyVel:Destroy(); flyVel = nil end
    if manualVel then manualVel:Destroy(); manualVel = nil end
    currentTarget = nil
    collected = {}
    char:WaitForChild("HumanoidRootPart", 5)
end)

task.spawn(function()
    while true do
        task.wait(0.5)
        if CONFIG.ESP_Roles then
            for _, plr in ipairs(Players:GetPlayers()) do
                if plr ~= LP and plr.Character then
                    local role = detectRole(plr)
                    roleCache[plr] = role
                    local show = (role == "Murderer" or role == "Sheriff")
                    if show then
                        if not highlights[plr] then
                            local hl = Instance.new("Highlight")
                            hl.Adornee = plr.Character
                            hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
                            hl.Parent = plr.Character
                            highlights[plr] = hl
                        end
                        local hl = highlights[plr]
                        if role == "Murderer" then hl.FillColor = Color3.fromRGB(255, 0, 0)
                        elseif role == "Sheriff" then hl.FillColor = Color3.fromRGB(0, 170, 255) end
                    else
                        if highlights[plr] then highlights[plr]:Destroy(); highlights[plr] = nil end
                    end
                end
            end
        else
            for plr, hl in pairs(highlights) do hl:Destroy(); highlights[plr] = nil end
        end
    end
end)

task.spawn(function()
    while true do
        task.wait(0.6)
        if CONFIG.ESP_Coins then
            local coins = getCoins()
            for _, coin in ipairs(coins) do
                if not coinHighlights[coin] then
                    local hl = Instance.new("Highlight")
                    hl.Adornee = coin
                    hl.FillColor = Color3.fromRGB(255, 215, 0)
                    hl.OutlineColor = Color3.fromRGB(255, 255, 255)
                    hl.FillTransparency = 0.3
                    hl.Parent = coin
                    coinHighlights[coin] = hl
                end
            end
        end
    end
end)

RunService.Heartbeat:Connect(function()
    local myHrp = LP.Character and LP.Character:FindFirstChild("HumanoidRootPart")
    if not myHrp then return end
    local target = nil
    local shortestDist = 500
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LP and plr.Character then
            local role = roleCache[plr] or detectRole(plr)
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
            if thrp and (thrp.Position - myHrp.Position).Magnitude < 20 then
                local knife = nil
                for _, tool in ipairs(char:GetChildren()) do
                    if tool:IsA("Tool") and tool.Name:lower():find("knife") then knife = tool; break end
                end
                if knife then pcall(function() knife:Activate() end) end
            end
        end
    end
end)

RunService.Heartbeat:Connect(function()
    if not CONFIG.GodMode then return end
    local hum = LP.Character and LP.Character:FindFirstChildOfClass("Humanoid")
    if hum then hum.Health = hum.MaxHealth end
end)

RunService.Heartbeat:Connect(function()
    if CONFIG.BigHitbox then
        local char = LP.Character
        if char then
            for _, p in ipairs(char:GetDescendants()) do
                if p:IsA("BasePart") then
                    if not originalSizes[p] then originalSizes[p] = p.Size end
                    p.Size = Vector3.new(8, 8, 8)
                    p.Transparency = 0.3
                end
            end
        end
    end
end)

task.spawn(function()
    while true do
        task.wait(0.3)
        if CONFIG.GunGrabber then
            local hrp = LP.Character and LP.Character:FindFirstChild("HumanoidRootPart")
            if hrp then
                for _, obj in ipairs(workspace:GetDescendants()) do
                    if obj:IsA("Tool") and (obj.Name:lower():find("gun") or obj.Name:lower():find("revolver")) then
                        if obj:FindFirstChild("Handle") then
                            hrp.CFrame = obj.Handle.CFrame + Vector3.new(0, 3, 0)
                            break
                        end
                    end
                end
            end
        end
    end
end)

UIS.JumpRequest:Connect(function()
    if CONFIG.InfiniteJump then
        local char = LP.Character
        if char then
            local hum = char:FindFirstChildOfClass("Humanoid")
            if hum then hum:ChangeState(Enum.HumanoidStateType.Jumping) end
        end
    end
end)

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

-- ============================================================
-- ТВОЙ ЛЮБИМЫЙ АВТОФАРМ (оставлен без изменений)
-- ============================================================
task.spawn(function()
    while true do
        if CONFIG.AutoFarm then
            if isInLobby() then
                if flyVel then flyVel:Destroy(); flyVel = nil end
                currentTarget = nil
                task.wait(0.5); continue
            end

            refreshCoinCache()
            if #coinCache == 0 then task.wait(0.3); continue end

            local hrp = LP.Character and LP.Character:FindFirstChild("HumanoidRootPart")
            if not hrp then
                if flyVel then flyVel:Destroy(); flyVel = nil end
                currentTarget = nil
                task.wait(0.2); continue
            end

            if flyVel and flyVel.Parent ~= hrp then
                flyVel:Destroy(); flyVel = nil
            end

            local hum = LP.Character:FindFirstChildOfClass("Humanoid")
            if not hum or hum.Health <= 0 then
                if flyVel then flyVel:Destroy(); flyVel = nil end
                currentTarget = nil
                task.wait(0.3); continue
            end

            local murderers = {}
            for _, plr in ipairs(Players:GetPlayers()) do
                if plr ~= LP and plr.Character then
                    local role = roleCache[plr] or detectRole(plr)
                    if role == "Murderer" then
                        local mhrp = plr.Character:FindFirstChild("HumanoidRootPart")
                        if mhrp then table.insert(murderers, mhrp.Position) end
                    end
                end
            end

            local myDistToMurderer = math.huge
            for _, mpos in ipairs(murderers) do
                local d = (mpos - hrp.Position).Magnitude
                if d < myDistToMurderer then myDistToMurderer = d end
            end

            if currentTarget and (not currentTarget.Parent or collected[currentTarget]) then
                currentTarget = nil
                if flyVel then flyVel:Destroy(); flyVel = nil end
            end

            local best, bestDist = nil, math.huge
            for _, c in ipairs(coinCache) do
                if c.Parent and not collected[c] then
                    local d = (c.Position - hrp.Position).Magnitude
                    local tooCloseToMurderer = false
                    for _, mpos in ipairs(murderers) do
                        if (c.Position - mpos).Magnitude < 18 then
                            tooCloseToMurderer = true
                            break
                        end
                    end
                    if not tooCloseToMurderer and d < bestDist then
                        bestDist = d
                        best = c
                    end
                end
            end

            if not best then
                for _, c in ipairs(coinCache) do
                    if c.Parent and not collected[c] then
                        local d = (c.Position - hrp.Position).Magnitude
                        if d < bestDist then bestDist = d; best = c end
                    end
                end
            end
            currentTarget = best

            if currentTarget then
                local dist = (currentTarget.Position - hrp.Position).Magnitude
                if dist < 3 then
                    if flyVel then flyVel:Destroy(); flyVel = nil end
                    task.wait(0.1)
                    collected[currentTarget] = true
                    currentTarget = nil
                    task.wait(0.03)
                else
                    if not flyVel then
                        flyVel = Instance.new("BodyVelocity")
                        flyVel.MaxForce = Vector3.new(math.huge, math.huge, math.huge)
                        flyVel.Parent = hrp
                    end
                    local targetVel = (currentTarget.Position - hrp.Position).Unit * CONFIG.Speed
                    if dist < 10 then targetVel = targetVel * (dist / 10) end
                    flyVel.Velocity = targetVel
                    task.wait(0.04)
                end
            else
                if flyVel then flyVel.Velocity = Vector3.new(0,0,0) end
                task.wait(0.15)
            end
        else
            if flyVel then flyVel:Destroy(); flyVel = nil end
            currentTarget = nil
            task.wait(0.5)
        end
    end
end)

-- ============================================================
-- АВТО-СМЕРТЬ (УЛУЧШЕННЫЙ ПОИСК)
-- ============================================================
task.spawn(function()
    while true do
        task.wait(0.6)
        if CONFIG.AutoDeath and CONFIG.AutoFarm and not isInLobby() then
            local char = LP.Character
            if char then
                local bagCount = 0

                -- 1) Атрибуты на игроке
                bagCount = LP:GetAttribute("BagCount") or LP:GetAttribute("Coins") or LP:GetAttribute("Bag") or LP:GetAttribute("CoinCount") or 0

                -- 2) Атрибуты на персонаже
                if bagCount == 0 and char then
                    bagCount = char:GetAttribute("BagCount") or char:GetAttribute("Coins") or char:GetAttribute("Bag") or 0
                end

                -- 3) Поиск текста 0/40 в PlayerGui (включая правый верх)
                if bagCount == 0 then
                    local gui = LP:FindFirstChild("PlayerGui")
                    if gui then
                        for _, v in ipairs(gui:GetDescendants()) do
                            if v:IsA("TextLabel") then
                                local txt = v.Text
                                -- Ищем формат "0/40" или "40/40"
                                local num = tonumber(txt:match("(%d+)%s*/%s*40"))
                                if num and num > bagCount then
                                    bagCount = num
                                end
                                -- Ищем просто число 40
                                if txt == "40" or txt == "40/40" then
                                    bagCount = 40
                                end
                                -- Ищем "Монет: 40" или "Coins: 40"
                                if txt:find("Монет") or txt:find("Coins") then
                                    local n = tonumber(txt:match("%d+"))
                                    if n and n > bagCount then bagCount = n end
                                end
                            end
                        end
                    end
                end

                -- 4) Поиск в workspace (если счётчик там)
                if bagCount == 0 then
                    for _, obj in ipairs(workspace:GetDescendants()) do
                        if obj:IsA("TextLabel") and obj.Text:find("/40") then
                            local num = tonumber(obj.Text:match("(%d+)%s*/%s*40"))
                            if num and num > bagCount then bagCount = num end
                        end
                    end
                end

                -- 5) Если мешок полон (≥40) — умираем
                if bagCount >= 40 then
                    local hum = char:FindFirstChildOfClass("Humanoid")
                    if hum then hum.Health = 0 end
                    task.wait(3)
                    collected = {}
                end
            end
        end
    end
end)

task.spawn(function()
    while true do
        task.wait(60)
        if CONFIG.AntiAFK then
            local hum = LP.Character and LP.Character:FindFirstChildOfClass("Humanoid")
            if hum then hum:Move(Vector3.new(math.random(-1,1), 0, math.random(-1,1)), Vector3.new(0,0,0)) end
        end
    end
end)

RunService.Heartbeat:Connect(function()
    if not CONFIG.AntiMurderer then return end
    local myRole = detectRole(LP)
    if myRole == "Innocent" then
        for _, plr in ipairs(Players:GetPlayers()) do
            if plr ~= LP and plr.Character then
                local role = roleCache[plr] or detectRole(plr)
                if role == "Murderer" then
                    local myHrp = LP.Character and LP.Character:FindFirstChild("HumanoidRootPart")
                    local murderHrp = plr.Character:FindFirstChild("HumanoidRootPart")
                    if myHrp and murderHrp then
                        local dist = (myHrp.Position - murderHrp.Position).Magnitude
                        if dist < 15 then
                            local escapeDir = (myHrp.Position - murderHrp.Position).Unit
                            myHrp.CFrame = myHrp.CFrame + escapeDir * 8
                            currentTarget = nil
                            if flyVel then flyVel:Destroy(); flyVel = nil end
                        end
                    end
                end
            end
        end
    end
end)

--============================================================
-- UI
--============================================================
local gui = Instance.new("ScreenGui")
gui.Name = "ExsutClubUI"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.Parent = LP:WaitForChild("PlayerGui")

local openBtn = Instance.new("TextButton")
openBtn.Name = "OpenBtn"
openBtn.Size = UDim2.new(0, 50, 0, 50)
openBtn.Position = UDim2.new(0.5, -25, 0.5, -25)
openBtn.BackgroundColor3 = Color3.fromRGB(0, 170, 255)
openBtn.Text = "❄"
openBtn.TextColor3 = Color3.new(1,1,1)
openBtn.Font = Enum.Font.GothamBlack
openBtn.TextSize = 24
openBtn.Visible = false
openBtn.Parent = gui
Instance.new("UICorner", openBtn).CornerRadius = UDim.new(1, 0)

local main = Instance.new("Frame")
main.Size = UDim2.new(0, 500, 0, 680)
main.Position = UDim2.new(0.5, -250, 0.5, -340)
main.BackgroundColor3 = Color3.fromRGB(15, 15, 25)
main.BackgroundTransparency = 0.1
main.Active = true
main.Draggable = true
main.ClipsDescendants = true
main.Parent = gui
Instance.new("UICorner", main).CornerRadius = UDim.new(0, 15)
local mainStroke = Instance.new("UIStroke", main)
mainStroke.Color = Color3.fromRGB(0, 170, 255)
mainStroke.Thickness = 2

local bgImage = Instance.new("ImageLabel")
bgImage.Size = UDim2.new(1, 0, 1, 0)
bgImage.BackgroundTransparency = 1
bgImage.Image = "rbxassetid://137540618822053"
bgImage.ImageTransparency = 0.3
bgImage.ScaleType = Enum.ScaleType.Crop
bgImage.Parent = main

local bgDark = Instance.new("Frame")
bgDark.Size = UDim2.new(1, 0, 1, 0)
bgDark.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
bgDark.BackgroundTransparency = 0.4
bgDark.Parent = main

local topBar = Instance.new("Frame")
topBar.Size = UDim2.new(1, 0, 0, 50)
topBar.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
topBar.BackgroundTransparency = 0.5
topBar.Parent = main
Instance.new("UICorner", topBar).CornerRadius = UDim.new(0, 15)

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, -80, 1, 0)
title.BackgroundTransparency = 1
title.Text = "❄ EXSUT CLUB | V68"
title.TextColor3 = Color3.fromRGB(0, 170, 255)
title.Font = Enum.Font.GothamBlack
title.TextSize = 20
title.TextXAlignment = Enum.TextXAlignment.Left
title.Position = UDim2.new(0, 15, 0, 0)
title.Parent = topBar

local closeBtn = Instance.new("TextButton")
closeBtn.Size = UDim2.new(0, 35, 0, 35)
closeBtn.Position = UDim2.new(1, -45, 0, 7)
closeBtn.BackgroundColor3 = Color3.fromRGB(255, 50, 50)
closeBtn.Text = "✕"
closeBtn.TextColor3 = Color3.new(1,1,1)
closeBtn.Font = Enum.Font.GothamBold
closeBtn.TextSize = 18
closeBtn.Parent = topBar
Instance.new("UICorner", closeBtn).CornerRadius = UDim.new(0, 8)

closeBtn.MouseButton1Click:Connect(function() 
    main.Visible = false
    openBtn.Visible = true
end)

openBtn.MouseButton1Click:Connect(function()
    main.Visible = true
    openBtn.Visible = false
end)

local content = Instance.new("Frame", main)
content.Size = UDim2.new(1, -20, 1, -150)
content.Position = UDim2.new(0, 10, 0, 55)
content.BackgroundTransparency = 1
local layout = Instance.new("UIListLayout", content)
layout.Padding = UDim.new(0, 6)
layout.SortOrder = Enum.SortOrder.LayoutOrder

local function createToggle(text, defaultState, callback)
    local frame = Instance.new("Frame", content)
    frame.Size = UDim2.new(1, 0, 0, 35)
    frame.BackgroundColor3 = Color3.fromRGB(30, 30, 45)
    frame.BackgroundTransparency = 0.3
    Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 8)

    local lbl = Instance.new("TextLabel", frame)
    lbl.Size = UDim2.new(0, 250, 1, 0)
    lbl.BackgroundTransparency = 1
    lbl.Text = text
    lbl.TextColor3 = Color3.fromRGB(220, 220, 220)
    lbl.Font = Enum.Font.Gotham
    lbl.TextSize = 14
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.Position = UDim2.new(0, 10, 0, 0)

    local btn = Instance.new("TextButton", frame)
    btn.Size = UDim2.new(0, 60, 0, 25)
    btn.Position = UDim2.new(1, -70, 0.5, -12)
    btn.BackgroundColor3 = defaultState and Color3.fromRGB(0, 170, 255) or Color3.fromRGB(60, 60, 60)
    btn.Text = defaultState and "ВКЛ" or "ВЫКЛ"
    btn.TextColor3 = Color3.new(1,1,1)
    btn.Font = Enum.Font.GothamBold
    btn.TextSize = 12
    Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 6)

    btn.MouseButton1Click:Connect(function()
        defaultState = not defaultState
        btn.BackgroundColor3 = defaultState and Color3.fromRGB(0, 170, 255) or Color3.fromRGB(60, 60, 60)
        btn.Text = defaultState and "ВКЛ" or "ВЫКЛ"
        callback(defaultState)
    end)
end

local function createSlider(text, min, max, default, callback)
    local frame = Instance.new("Frame", content)
    frame.Size = UDim2.new(1, 0, 0, 50)
    frame.BackgroundColor3 = Color3.fromRGB(30, 30, 45)
    frame.BackgroundTransparency = 0.3
    Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 8)

    local lbl = Instance.new("TextLabel", frame)
    lbl.Size = UDim2.new(1, -20, 0, 20)
    lbl.Position = UDim2.new(0, 10, 0, 5)
    lbl.BackgroundTransparency = 1
    lbl.Text = text..": "..default
    lbl.TextColor3 = Color3.fromRGB(220, 220, 220)
    lbl.Font = Enum.Font.Gotham
    lbl.TextSize = 13
    lbl.TextXAlignment = Enum.TextXAlignment.Left

    local bar = Instance.new("Frame", frame)
    bar.Size = UDim2.new(1, -20, 0, 6)
    bar.Position = UDim2.new(0, 10, 0, 30)
    bar.BackgroundColor3 = Color3.fromRGB(60, 60, 60)
    Instance.new("UICorner", bar).CornerRadius = UDim.new(1, 0)

    local fill = Instance.new("Frame", bar)
    fill.Size = UDim2.new((default - min)/(max - min), 0, 1, 0)
    fill.BackgroundColor3 = Color3.fromRGB(0, 170, 255)
    Instance.new("UICorner", fill).CornerRadius = UDim.new(1, 0)

    local knob = Instance.new("Frame", bar)
    knob.Size = UDim2.new(0, 16, 0, 16)
    knob.Position = UDim2.new((default - min)/(max - min), -8, 0.5, -8)
    knob.BackgroundColor3 = Color3.new(1,1,1)
    Instance.new("UICorner", knob).CornerRadius = UDim.new(1, 0)

    local dragging = false
    bar.InputBegan:Connect(function(input) 
        if input.UserInputType == Enum.UserInputType.MouseButton1 then 
            dragging = true 
            main.Active = false 
        end 
    end)
    UIS.InputEnded:Connect(function(input) 
        if input.UserInputType == Enum.UserInputType.MouseButton1 then 
            dragging = false 
            main.Active = true 
        end 
    end)
    UIS.InputChanged:Connect(function(input)
        if dragging and input.UserInputType == Enum.UserInputType.MouseMovement then
            local mouseX = UIS:GetMouseLocation().X
            local barAbsX = bar.AbsolutePosition.X
            local barAbsW = bar.AbsoluteSize.X
            local pct = math.clamp((mouseX - barAbsX) / barAbsW, 0, 1)
            fill.Size = UDim2.new(pct, 0, 1, 0)
            knob.Position = UDim2.new(pct, -8, 0.5, -8)
            local val = math.floor(min + (max - min) * pct)
            lbl.Text = text..": "..val
            callback(val)
        end
    end)
end

createToggle("💰 Авто Фарм", false, function(s) CONFIG.AutoFarm = s end)
createSlider("⚡ Скорость", 10, 100, 45, function(val) CONFIG.Speed = val end)
createToggle("🛡️ Анти-АФК", true, function(s) CONFIG.AntiAFK = s end)
createToggle("🛡️ Анти-Мардер", true, function(s) CONFIG.AntiMurderer = s end)
createToggle("💀 Авто-Смерть (40)", true, function(s) CONFIG.AutoDeath = s end)
createToggle("👁️ Роль ESP", true, function(s) CONFIG.ESP_Roles = s end)
createToggle("💰 Монеты ESP", true, function(s) CONFIG.ESP_Coins = s end)
createToggle("🎯 Аим (Убийца)", false, function(s) CONFIG.AimbotMurderer = s end)
createToggle("🎯 Аим (Шериф)", false, function(s) CONFIG.AimbotSheriff = s end)
createToggle("🌀 Fly + Noclip", false, function(s) CONFIG.Fly = s end)
createToggle("🛡️ Режим Бога", false, function(s) CONFIG.GodMode = s end)
createToggle("🏃 Speed Hack", false, function(s) CONFIG.SpeedHack = s end)
createToggle("📦 Большой Хитбокс", false, function(s) CONFIG.BigHitbox = s end)
createToggle("🔫 Gun Grabber", false, function(s) CONFIG.GunGrabber = s end)
createToggle("🦘 Бесконечный прыжок", false, function(s) CONFIG.InfiniteJump = s end)
createToggle("🔪 Kill Aura", false, function(s) CONFIG.KillAura = s end)

local hopBtn = Instance.new("TextButton", content)
hopBtn.Size = UDim2.new(1, 0, 0, 35)
hopBtn.BackgroundColor3 = Color3.fromRGB(0, 170, 255)
hopBtn.Text = "🌐 Сменить сервер"
hopBtn.TextColor3 = Color3.new(1,1,1)
hopBtn.Font = Enum.Font.GothamBold
hopBtn.TextSize = 14
Instance.new("UICorner", hopBtn).CornerRadius = UDim.new(0, 8)
hopBtn.MouseButton1Click:Connect(function()
    pcall(function() TeleportService:Teleport(game.PlaceId, LP) end)
end)

-- ============================================================
-- ПРЯМОУГОЛЬНАЯ ПАНЕЛЬ ПРОФИЛЯ ВНИЗУ ОСНОВНОЙ ПАНЕЛИ
-- ============================================================
local profilePanel = Instance.new("Frame", main)
profilePanel.Name = "ProfilePanel"
profilePanel.Size = UDim2.new(1, 0, 0, 80)
profilePanel.Position = UDim2.new(0, 0, 1, -80)
profilePanel.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
profilePanel.BackgroundTransparency = 0.35
profilePanel.Parent = main
Instance.new("UICorner", profilePanel).CornerRadius = UDim.new(0, 15)

local profileStroke = Instance.new("UIStroke", profilePanel)
profileStroke.Color = Color3.fromRGB(0, 170, 255)
profileStroke.Thickness = 1.5

local avatarFrame = Instance.new("Frame", profilePanel)
avatarFrame.Size = UDim2.new(0, 56, 0, 56)
avatarFrame.Position = UDim2.new(0, 12, 0.5, -28)
avatarFrame.BackgroundColor3 = Color3.fromRGB(30, 30, 45)
avatarFrame.BackgroundTransparency = 0.1
Instance.new("UICorner", avatarFrame).CornerRadius = UDim.new(1, 0)
local avatarStroke = Instance.new("UIStroke", avatarFrame)
avatarStroke.Color = Color3.fromRGB(0, 170, 255)
avatarStroke.Thickness = 2

local avatarImg = Instance.new("ImageLabel", avatarFrame)
avatarImg.Size = UDim2.new(1, -6, 1, -6)
avatarImg.Position = UDim2.new(0, 3, 0, 3)
avatarImg.BackgroundTransparency = 1
avatarImg.Image = "rbxassetid://137540618822053"
Instance.new("UICorner", avatarImg).CornerRadius = UDim.new(1, 0)

task.spawn(function()
    local ok, thumb = pcall(function()
        return Players:GetUserThumbnailAsync(LP.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size150x150)
    end)
    if ok and thumb then
        avatarImg.Image = thumb
    end
end)

local nameLabel = Instance.new("TextLabel", profilePanel)
nameLabel.Size = UDim2.new(1, -160, 0, 28)
nameLabel.Position = UDim2.new(0, 80, 0, 10)
nameLabel.BackgroundTransparency = 1
nameLabel.Text = LP.DisplayName .. " (@" .. LP.Name .. ")"
nameLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
nameLabel.Font = Enum.Font.GothamBold
nameLabel.TextSize = 16
nameLabel.TextXAlignment = Enum.TextXAlignment.Left

local statusLabel = Instance.new("TextLabel", profilePanel)
statusLabel.Size = UDim2.new(1, -160, 0, 18)
statusLabel.Position = UDim2.new(0, 80, 0, 38)
statusLabel.BackgroundTransparency = 1
statusLabel.Text = "● ONLINE"
statusLabel.TextColor3 = Color3.fromRGB(0, 255, 128)
statusLabel.Font = Enum.Font.Gotham
statusLabel.TextSize = 13
statusLabel.TextXAlignment = Enum.TextXAlignment.Left

local tgLabel = Instance.new("TextLabel", profilePanel)
tgLabel.Size = UDim2.new(0, 120, 0, 24)
tgLabel.Position = UDim2.new(1, -130, 0.5, -12)
tgLabel.BackgroundTransparency = 1
tgLabel.Text = "📱 @ExsutClub"
tgLabel.TextColor3 = Color3.fromRGB(0, 170, 255)
tgLabel.Font = Enum.Font.GothamBold
tgLabel.TextSize = 13
tgLabel.TextXAlignment = Enum.TextXAlignment.Right
tgLabel.MouseButton1Click:Connect(function()
    pcall(function() setclipboard("@ExsutClub") end)
end)

LP:GetPropertyChangedSignal("DisplayName"):Connect(function()
    nameLabel.Text = LP.DisplayName .. " (@" .. LP.Name .. ")"
end)

print("✅ ExsutClub V68 загружен! Авто-смерть улучшена (поиск 0/40 + атрибуты + правый верх).")
