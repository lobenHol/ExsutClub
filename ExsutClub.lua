-- ============================================================
-- XenoCoinFarm v3.7 — плавный подлёт через AlignPosition
-- Летит ровно на монету, плавно тормозит, подбирает
-- Раунд = есть монета в радиусе 200, Лобби = нет монет
-- Ноклип на всех частях включая HumanoidRootPart
-- Анти-AFK через VirtualUser
-- ============================================================

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local VirtualUser = game:GetService("VirtualUser")

local LP = Players.LocalPlayer

-- ============================================================
-- АНТИ-AFK
-- ============================================================
LP.Idled:Connect(function()
	pcall(function()
		VirtualUser:CaptureController()
		VirtualUser:ClickButton2(Vector2.new())
	end)
end)

-- ============================================================
-- СОСТОЯНИЕ
-- ============================================================
local State = {
	Speed = 60,
	OffsetY = 2.0,
	ArriveDist = 1.5,
	Mode = "Normal",        -- "Normal" | "UnderMap"
	Noclip = true,
	Farm = true,
	Enabled = true,
	Collected = 0,
	IsLobby = true,
	Busy = false,
	CoinRadius = 200,
	CollectPause = 0.2,
}

-- ============================================================
-- УТИЛИТЫ
-- ============================================================
local function log(...)
	print("[CoinFarm]", ...)
end

local function getGuiParent()
	if gethui then
		local ok, h = pcall(gethui)
		if ok and h and h.Parent then return h end
	end
	local ok, cg = pcall(function() return game:GetService("CoreGui") end)
	if ok and cg then return cg end
	return LP:WaitForChild("PlayerGui")
end

-- ============================================================
-- ПОИСК МОНЕТ (с кэшем)
-- ============================================================
local coinCache = {}
local lastCoinScan = 0
local COIN_SCAN_INTERVAL = 0.5

local function isCoin(obj)
	if not obj:IsA("BasePart") then return false end
	local n = obj.Name
	if n == "Coin_Server" or n == "MainCoin" then return true end
	local lower = n:lower()
	if lower == "coin" or lower:find("coin") then return true end
	if obj:GetAttribute("Coin") then return true end
	return false
end

local function refreshCoinCache()
	local now = tick()
	if now - lastCoinScan < COIN_SCAN_INTERVAL then return end
	lastCoinScan = now
	coinCache = {}
	for _, obj in ipairs(Workspace:GetDescendants()) do
		if isCoin(obj) and obj:GetAttribute("CFBusy") ~= true and obj.Transparency < 1 then
			table.insert(coinCache, obj)
		end
	end
end

local function hasNearbyCoin(pos, radius)
	refreshCoinCache()
	for _, obj in ipairs(coinCache) do
		if obj.Parent and obj:GetAttribute("CFBusy") ~= true and obj.Transparency < 1 then
			if (obj.Position - pos).Magnitude <= radius then
				return true
			end
		end
	end
	return false
end

local function countNearbyCoins(pos, radius)
	refreshCoinCache()
	local count = 0
	for _, obj in ipairs(coinCache) do
		if obj.Parent and obj:GetAttribute("CFBusy") ~= true and obj.Transparency < 1 then
			if (obj.Position - pos).Magnitude <= radius then
				count = count + 1
			end
		end
	end
	return count
end

local function findNearestCoin(pos)
	refreshCoinCache()
	local best, bestDist = nil, math.huge
	for _, obj in ipairs(coinCache) do
		if obj.Parent and obj:GetAttribute("CFBusy") ~= true and obj.Transparency < 1 then
			local d = (obj.Position - pos).Magnitude
			if d < bestDist then
				bestDist = d
				best = obj
			end
		end
	end
	return best
end

-- ============================================================
-- ДВИЖЕНИЕ (AlignPosition — плавно тормозит у цели)
-- ============================================================
local function moveTo(targetPos, offsetY, onBack)
	local char = LP.Character
	if not char then return false end
	local root = char:FindFirstChild("HumanoidRootPart")
	local hum = char:FindFirstChildOfClass("Humanoid")
	if not root or not hum then return false end

	hum.PlatformStand = true

	local attach = Instance.new("Attachment")
	attach.Parent = root

	local align = Instance.new("AlignPosition")
	align.Attachment0 = attach
	align.Mode = Enum.PositionAlignmentMode.OneAttachment
	align.MaxForce = math.huge
	align.MaxVelocity = State.Speed
	align.Responsiveness = 25
	align.Position = targetPos - Vector3.new(0, offsetY, 0)
	align.Parent = root

	local arrived = false
	local start = os.clock()

	local conn
	conn = RunService.Heartbeat:Connect(function(dt)
		if not State.Enabled or not State.Farm then
			conn:Disconnect()
			return
		end
		if not root or not root.Parent then
			conn:Disconnect()
			return
		end

		local cur = root.Position
		local goal = targetPos - Vector3.new(0, offsetY, 0)
		local dist = (goal - cur).Magnitude

		if dist <= State.ArriveDist then
			arrived = true
			align.Enabled = false
			conn:Disconnect()
			return
		end

		if (align.Position - goal).Magnitude > 1 then
			align.Position = goal
		end

		if onBack then
			root.CFrame = CFrame.new(cur) * CFrame.Angles(math.rad(-90), 0, 0)
		end
	end)

	while conn.Connected and os.clock() - start < 12 do
		task.wait(0.05)
	end
	if conn.Connected then conn:Disconnect() end

	align:Destroy()
	attach:Destroy()

	if root.Parent then
		hum.PlatformStand = false
	end
	return arrived
end

-- ============================================================
-- СБОР
-- ============================================================
local function tryCollect(coin)
	if not coin or not coin.Parent then return false end

	task.wait(State.CollectPause)

	if not coin.Parent then return true end
	if coin.Transparency >= 1 then return true end

	task.wait(0.1)
	if not coin.Parent then return true end
	if coin.Transparency >= 1 then return true end

	return false
end

-- ============================================================
-- ОСНОВНОЙ ЦИКЛ
-- ============================================================
local lastDebug = 0

local function mainLoop()
	while State.Enabled and LP.Parent do
		local char = LP.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		local hum = char and char:FindFirstChildOfClass("Humanoid")

		if root and hum and hum.Health > 0 then
			State.IsLobby = not hasNearbyCoin(root.Position, State.CoinRadius)
		else
			State.IsLobby = true
		end

		if tick() - lastDebug > 2 then
			lastDebug = tick()
			local totalCoins = 0
			for _, obj in ipairs(Workspace:GetDescendants()) do
				if isCoin(obj) then totalCoins = totalCoins + 1 end
			end
			local pos = root and root.Position or Vector3.new(0, 0, 0)
			log("Всего монет:", totalCoins, "| Рядом:", countNearbyCoins(pos, State.CoinRadius), "| Лобби:", State.IsLobby, "| Farm:", State.Farm, "| Busy:", State.Busy)
		end

		if not State.Farm or State.IsLobby or State.Busy then
			task.wait(0.25)
			continue
		end

		if not root then
			task.wait(0.25)
			continue
		end

		local coin = findNearestCoin(root.Position)
		if not coin then
			task.wait(0.3)
			continue
		end

		State.Busy = true
		if coin.Parent then
			coin:SetAttribute("CFBusy", true)
		end

		local offsetY = (State.Mode == "UnderMap") and State.OffsetY or 0
		local onBack = (State.Mode == "UnderMap")

		local arrived = moveTo(coin.Position, offsetY, onBack)

		if arrived and coin.Parent then
			local collected = tryCollect(coin)
			if collected then
				State.Collected = State.Collected + 1
				log("Собрано:", State.Collected)
			else
				log("Не собралось")
			end
		end

		if coin.Parent then
			coin:SetAttribute("CFBusy", false)
		end
		State.Busy = false
		task.wait(0.05)
	end
	State.Busy = false
end

-- ============================================================
-- НОКЛИП (все части включая HumanoidRootPart)
-- ============================================================
RunService.Stepped:Connect(function()
	if not State.Enabled then return end
	local char = LP.Character
	if not char then return end

	local shouldNoclip = State.Noclip or (State.Farm and not State.IsLobby)
	if not shouldNoclip then return end

	for _, p in ipairs(char:GetDescendants()) do
		if p:IsA("BasePart") then
			p.CanCollide = false
		end
	end
end)

-- ============================================================
-- МЕНЮ
-- ============================================================
local function buildMenu()
	local parent = getGuiParent()
	local old = parent:FindFirstChild("CoinFarmMenu")
	if old then old:Destroy() end

	local gui = Instance.new("ScreenGui")
	gui.Name = "CoinFarmMenu"
	gui.ResetOnSpawn = false
	gui.Parent = parent

	local openBtn = Instance.new("TextButton")
	openBtn.Size = UDim2.new(0, 140, 0, 40)
	openBtn.Position = UDim2.new(0, 10, 0, 10)
	openBtn.Text = "💰 CoinFarm"
	openBtn.TextScaled = true
	openBtn.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
	openBtn.TextColor3 = Color3.new(1, 1, 1)
	openBtn.Parent = gui

	local panel = Instance.new("Frame")
	panel.Size = UDim2.new(0, 280, 0, 390)
	panel.Position = UDim2.new(0, 10, 0, 60)
	panel.BackgroundColor3 = Color3.fromRGB(25, 25, 25)
	panel.Visible = false
	panel.Parent = gui

	local function makeLabel(text, y)
		local l = Instance.new("TextLabel")
		l.Size = UDim2.new(1, -20, 0, 24)
		l.Position = UDim2.new(0, 10, 0, y)
		l.BackgroundTransparency = 1
		l.Text = text
		l.TextScaled = true
		l.TextColor3 = Color3.new(0.9, 0.9, 0.9)
		l.Parent = panel
		return l
	end

	local function makeButton(text, y, color, cb)
		local b = Instance.new("TextButton")
		b.Size = UDim2.new(1, -20, 0, 28)
		b.Position = UDim2.new(0, 10, 0, y)
		b.Text = text
		b.TextScaled = true
		b.BackgroundColor3 = color
		b.TextColor3 = Color3.new(1, 1, 1)
		b.Parent = panel
		b.MouseButton1Click:Connect(cb)
		return b
	end

	local title = Instance.new("TextLabel")
	title.Size = UDim2.new(1, 0, 0, 28)
	title.Text = "Скорость (1-100)"
	title.TextScaled = true
	title.BackgroundColor3 = Color3.fromRGB(50, 50, 50)
	title.TextColor3 = Color3.new(1, 1, 1)
	title.Parent = panel

	local speedBox = Instance.new("TextBox")
	speedBox.Size = UDim2.new(1, -20, 0, 28)
	speedBox.Position = UDim2.new(0, 10, 0, 32)
	speedBox.Text = tostring(State.Speed)
	speedBox.TextScaled = true
	speedBox.BackgroundColor3 = Color3.fromRGB(60, 60, 60)
	speedBox.TextColor3 = Color3.new(1, 1, 1)
	speedBox.Parent = panel

	local function applySpeed()
		local n = tonumber(speedBox.Text)
		if n then State.Speed = math.clamp(math.floor(n), 1, 100) end
		speedBox.Text = tostring(State.Speed)
	end
	speedBox.FocusLost:Connect(applySpeed)
	makeButton("Применить скорость", 64, Color3.fromRGB(0, 120, 200), applySpeed)

	local farmBtn
	farmBtn = makeButton("Фарм: ВКЛ", 98, Color3.fromRGB(200, 60, 60), function()
		State.Farm = not State.Farm
		farmBtn.Text = "Фарм: " .. (State.Farm and "ВКЛ" or "ВЫКЛ")
		farmBtn.BackgroundColor3 = State.Farm and Color3.fromRGB(200, 60, 60) or Color3.fromRGB(60, 180, 60)
	end)

	local modeBtn
	modeBtn = makeButton("Режим: Обычный", 132, Color3.fromRGB(60, 60, 180), function()
		if State.Mode == "Normal" then
			State.Mode = "UnderMap"
			modeBtn.Text = "Режим: Под картой (не доработан)"
			modeBtn.BackgroundColor3 = Color3.fromRGB(180, 120, 40)
		else
			State.Mode = "Normal"
			modeBtn.Text = "Режим: Обычный"
			modeBtn.BackgroundColor3 = Color3.fromRGB(60, 60, 180)
		end
	end)

	local noclipBtn
	noclipBtn = makeButton("Noclip: ВКЛ", 166, Color3.fromRGB(60, 180, 60), function()
		State.Noclip = not State.Noclip
		noclipBtn.Text = "Noclip: " .. (State.Noclip and "ВКЛ" or "ВЫКЛ")
		noclipBtn.BackgroundColor3 = State.Noclip and Color3.fromRGB(60, 180, 60) or Color3.fromRGB(200, 60, 60)
	end)

	local offsetLabel = makeLabel("Смещение вниз: " .. State.OffsetY, 200)
	local offsetBox = Instance.new("TextBox")
	offsetBox.Size = UDim2.new(1, -20, 0, 26)
	offsetBox.Position = UDim2.new(0, 10, 0, 226)
	offsetBox.Text = tostring(State.OffsetY)
	offsetBox.TextScaled = true
	offsetBox.BackgroundColor3 = Color3.fromRGB(60, 60, 60)
	offsetBox.TextColor3 = Color3.new(1, 1, 1)
	offsetBox.Parent = panel
	offsetBox.FocusLost:Connect(function()
		local n = tonumber(offsetBox.Text)
		if n then
			State.OffsetY = math.clamp(n, 0.5, 20)
			offsetLabel.Text = "Смещение вниз: " .. State.OffsetY
		end
		offsetBox.Text = tostring(State.OffsetY)
	end)

	local counter = makeLabel("Собрано: 0", 256)
	local status = makeLabel("Статус: ...", 282)
	local coinCountLbl = makeLabel("Монет рядом: 0", 308)

	local offBtn = makeButton("ВЫКЛЮЧИТЬ СКРИПТ", 338, Color3.fromRGB(180, 40, 40), function()
		State.Enabled = false
		State.Farm = false
		State.Noclip = false
		State.Busy = false

		local char = LP.Character
		if char then
			local root = char:FindFirstChild("HumanoidRootPart")
			if root then root.Anchored = false end
			local hum = char:FindFirstChildOfClass("Humanoid")
			if hum then hum.PlatformStand = false end
			for _, p in ipairs(char:GetDescendants()) do
				if p:IsA("BasePart") then p.CanCollide = true end
			end
		end

		offBtn.Text = "ВЫКЛЮЧЕНО"
		offBtn.BackgroundColor3 = Color3.fromRGB(80, 80, 80)
		offBtn.Active = false
		farmBtn.Text = "Фарм: ВЫКЛ"
		noclipBtn.Text = "Noclip: ВЫКЛ"
	end)

	openBtn.MouseButton1Click:Connect(function()
		panel.Visible = not panel.Visible
	end)

	task.spawn(function()
		while gui.Parent do
			pcall(function()
				counter.Text = "Собрано: " .. State.Collected
				if State.Enabled then
					status.Text = State.IsLobby and "Статус: Лобби" or "Статус: Раунд"
					local char = LP.Character
					local root = char and char:FindFirstChild("HumanoidRootPart")
					local nearby = 0
					if root then
						nearby = countNearbyCoins(root.Position, State.CoinRadius)
					end
					coinCountLbl.Text = "Монет рядом: " .. nearby
				else
					status.Text = "Статус: ВЫКЛ"
					coinCountLbl.Text = "Монет рядом: —"
				end
			end)
			task.wait(0.3)
		end
	end)
end

-- ============================================================
-- ЗАПУСК
-- ============================================================
buildMenu()
task.spawn(mainLoop)
