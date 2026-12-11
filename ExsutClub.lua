-- ExsutClub Lite (100% Инжект)
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local LP = Players.LocalPlayer

local gui = Instance.new("ScreenGui")
gui.Parent = LP:WaitForChild("PlayerGui")

local btn = Instance.new("TextButton")
btn.Size = UDim2.new(0, 200, 0, 50)
btn.Position = UDim2.new(0.5, -100, 0, 20)
btn.BackgroundColor3 = Color3.fromRGB(10, 10, 15)
btn.Text = "❄ ExsutClub ❄"
btn.TextColor3 = Color3.fromRGB(0, 170, 255)
btn.Font = Enum.Font.GothamBlack
btn.TextSize = 18
btn.Parent = gui

local frame = Instance.new("Frame")
frame.Size = UDim2.new(0, 300, 0, 200)
frame.Position = UDim2.new(0.5, -150, 0.5, -100)
frame.BackgroundColor3 = Color3.fromRGB(10, 10, 15)
frame.Visible = false
frame.Parent = gui

local toggle = Instance.new("TextButton")
toggle.Size = UDim2.new(1, -20, 0, 40)
toggle.Position = UDim2.new(0, 10, 0, 10)
toggle.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
toggle.Text = "Фарм: ВЫКЛ"
toggle.TextColor3 = Color3.new(1,1,1)
toggle.Parent = frame

local isFarming = false
toggle.MouseButton1Click:Connect(function()
    isFarming = not isFarming
    toggle.Text = "Фарм: " .. (isFarming and "ВКЛ" or "ВЫКЛ")
    toggle.BackgroundColor3 = isFarming and Color3.fromRGB(0, 170, 255) or Color3.fromRGB(40, 40, 40)
end)

btn.MouseButton1Click:Connect(function()
    frame.Visible = not frame.Visible
end)

RunService.Heartbeat:Connect(function()
    if isFarming then
        local hrp = LP.Character and LP.Character:FindFirstChild("HumanoidRootPart")
        if hrp then
            for _, obj in ipairs(workspace:GetDescendants()) do
                if obj.Name:lower():find("coin") then
                    local part = obj:IsA("BasePart") and obj or obj:FindFirstChildWhichIsA("BasePart")
                    if part then
                        hrp.CFrame = CFrame.new(part.Position + Vector3.new(0, 3, 0))
                        break
                    end
                end
            end
        end
    end
end)
