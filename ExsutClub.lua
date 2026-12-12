--============================================================
-- ExsutClub V53 | Shamrock UI (Full Cheat)
--============================================================
repeat task.wait() until game:IsLoaded()

local Library = loadstring(game:HttpGetAsync("https://raw.githubusercontent.com/Drifter0507/Shamrock/main/MainLibrary", true))()

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local CoreGui = game:GetService("CoreGui")
local VirtualUser = game:GetService("VirtualUser")
local LP = Players.LocalPlayer
local Camera = workspace.CurrentCamera
local Mouse = LP:GetMouse()

local CONFIG = {
    AutoFarm = false,
    FarmSpeed = 1.8,
    Fly = false,
    FlySpeed = 50,
    ESP_Roles = true,
    Aimbot_Murderer = false,
    Aimbot_Sheriff = false,
    KillAura = false,
    KnifeRange = 25,
    GodMode = false,
    AntiAFK = true,
    AntiMurderer = true,
    SpeedHack = false,
    WalkSpeed = 16,
    JumpPower = 50,
    Xray = false,
    GunESP = false,
    AutoReconnect = true,
    BigHitbox = false,
    GunGrabber = false,
}

local highlights = {}
local roleCache = {}
local flyVel, flyGyro
local currentTarget = nil
local nextTarget = nil
local collected = {}
local isUnderMap = false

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

-- 3. Поиск монет (как в твоем скрипте)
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

-- 7. Kill Aura (как в твоем скрипте)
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
        if flyGyro then flyGyro:Destroy(); flyGyro = nil end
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

-- 9. Godmode (из твоего скрипта)
local accessories = {}
local function GodMode()
    if LP.Character then
        if LP.Character:FindFirstChild("Humanoid") then
            for _, accessory in pairs(LP.Character.Humanoid:GetAccessories()) do
                table.insert(accessories, accessory:Clone())
            end
            LP.Character.Humanoid.Name = "boop"
        end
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

-- 10. Автофарм (С задержкой, как в твоем скрипте)
task.spawn(function()
    while true do
        task.wait(CONFIG.FarmSpeed)
        if CONFIG.AutoFarm then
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
                        -- Отлетаем от убийцы
                        local dirAway = (hrp.Position - murdererHrp.Position).Unit
                        hrp.CFrame = CFrame.new(hrp.Position + dirAway * 10)
                        task.wait(0.2)
                        continue
                    end
                end

                -- Поиск ближайшей монеты
                local best, dist = nil, math.huge
                for _, c in ipairs(coins) do
                    local d = (c.Position - hrp.Position).Magnitude
                    if d < dist then dist = d; best = c end
                end

                if best then
                    -- Телепорт к монете (как в твоем скрипте)
                    hrp.CFrame = CFrame.new(best.Position - Vector3.new(0, 2.5, 0)) * CFrame.Angles(0, 0, math.rad(180))
                    task.wait(0.1)
                end
            end
        end
    end
end)

-- 11. UI (Shamrock Library)
local Window = Library:CreateWindow({Title = "ExsutClub | MM2"})
local Tab1 = Window:CreateTab({Title = "Main", ScrollBar = false})
local Tab2 = Window:CreateTab({Title = "Economy", ScrollBar = false})
local Tab3 = Window:CreateTab({Title = "Roles", ScrollBar = false})

local ClientSection = Tab1:CreateSection({Title = "Client"})
local WorldSection = Tab1:CreateSection({Title = "World"})
local AutofarmSection = Tab2:CreateSection({Title = "Autofarm"})
local MurderSection = Tab3:CreateSection({Title = "Murderer"})
local SheriffSection = Tab3:CreateSection({Title = "Sheriff"})

ClientSection:CreateSlider({
    Title = "WalkSpeed",
    Min = 16,
    Max = 200,
    Default = 16,
    Callback = function(val)
        CONFIG.WalkSpeed = val
        if LP.Character and LP.Character:FindFirstChild("Humanoid") then
            LP.Character.Humanoid.WalkSpeed = val
        end
    end
})

ClientSection:CreateSlider({
    Title = "JumpPower",
    Min = 50,
    Max = 200,
    Default = 50,
    Callback = function(val)
        CONFIG.JumpPower = val
        if LP.Character and LP.Character:FindFirstChild("Humanoid") then
            LP.Character.Humanoid.JumpPower = val
        end
    end
})

ClientSection:CreateToggle({
    Title = "Fly",
    Default = false,
    Callback = function(state) CONFIG.Fly = state end
})

ClientSection:CreateSlider({
    Title = "Fly speed",
    Min = 20,
    Max = 150,
    Default = 50,
    Callback = function(val) CONFIG.FlySpeed = val end
})

ClientSection:CreateButton({
    Title = "Godmode",
    Callback = function() GodMode() end
})

WorldSection:CreateToggle({
    Title = "Player ESP",
    Default = false,
    Callback = function(state) CONFIG.ESP_Roles = state end
})

WorldSection:CreateToggle({
    Title = "Xray",
    Default = false,
    Callback = function(state)
        CONFIG.Xray = state
        for _, v in ipairs(workspace:GetDescendants()) do
            if v:IsA("BasePart") and not v.Parent:FindFirstChild("Humanoid") then
                v.LocalTransparencyModifier = state and 0.75 or 0
            end
        end
    end
})

AutofarmSection:CreateToggle({
    Title = "Autofarm",
    Default = false,
    Callback = function(state) CONFIG.AutoFarm = state end
})

AutofarmSection:CreateSlider({
    Title = "Farm Speed (Delay)",
    Min = 0.5,
    Max = 3,
    Default = 1.8,
    Callback = function(val) CONFIG.FarmSpeed = val end
})

AutofarmSection:CreateToggle({
    Title = "Anti-Murderer",
    Default = true,
    Callback = function(state) CONFIG.AntiMurderer = state end
})

SheriffSection:CreateToggle({
    Title = "Aim (Sheriff)",
    Default = false,
    Callback = function(state) CONFIG.Aimbot_Sheriff = state end
})

MurderSection:CreateToggle({
    Title = "Kill Aura",
    Default = false,
    Callback = function(state) CONFIG.KillAura = state end
})

MurderSection:CreateSlider({
    Title = "Knife Range",
    Min = 5,
    Max = 250,
    Default = 25,
    Callback = function(val) CONFIG.KnifeRange = val end
})

MurderSection:CreateToggle({
    Title = "Aim (Murderer)",
    Default = false,
    Callback = function(state) CONFIG.Aimbot_Murderer = state end
})

print("ExsutClub V53 (Shamrock) загружен!")
