--[[
====================================================
        TSB DARK - GODMODE + AIMBOT + FLY
        Bidene / Roblox Universal
        Executor: Synapse / Krnl / Fluxus / Delta
====================================================
]]

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local CoreGui = game:GetService("CoreGui")

local LocalPlayer = Players.LocalPlayer
local Character = LocalPlayer.Character or LocalPlayer.CharacterAdded:Wait()
local HumanoidRootPart = Character:WaitForChild("HumanoidRootPart")
local Humanoid = Character:WaitForChild("Humanoid")

-- ============ AYARLAR ============
local FlyEnabled = false
local FlySpeed = 120
local GodModeEnabled = false
local AimbotEnabled = false
local AimbotFOV = 500          -- nişan radiusu (piksel)
local AimbotSmooth = 0.25      -- hamarlıq (0 = dərhal, 1 = yumşaq)
local AimPart = "Head"         -- "Head" və ya "HumanoidRootPart"
local FlyKey = Enum.KeyCode.F
local AimbotKey = Enum.KeyCode.E -- Aimbot aç/bağla
local GodKey = Enum.KeyCode.G    -- Godmode aç/bağla
local ToggleKey = Enum.KeyCode.RightShift

local BV, BG, GodConn, AimConn

-- ============ FLY ============
local function enableFly()
    if not HumanoidRootPart then return end
    BV = Instance.new("BodyVelocity")
    BV.Name = "TSB_FlyBV"
    BV.MaxForce = Vector3.new(1e9, 1e9, 1e9)
    BV.Velocity = Vector3.zero
    BV.Parent = HumanoidRootPart

    BG = Instance.new("BodyGyro")
    BG.Name = "TSB_FlyBG"
    BG.MaxTorque = Vector3.new(1e9, 1e9, 1e9)
    BG.P = 1e4
    BG.Parent = HumanoidRootPart

    Humanoid.PlatformStand = true
end

local function disableFly()
    if BV then BV:Destroy() BV = nil end
    if BG then BG:Destroy() BG = nil end
    if Humanoid then Humanoid.PlatformStand = false end
end

RunService.RenderStepped:Connect(function()
    if not FlyEnabled then return end
    if not HumanoidRootPart or not BV or not BG then return end

    local cam = workspace.CurrentCamera
    local moveDir = Vector3.zero

    if UserInputService:IsKeyDown(Enum.KeyCode.W) then moveDir = moveDir + cam.CFrame.LookVector end
    if UserInputService:IsKeyDown(Enum.KeyCode.S) then moveDir = moveDir - cam.CFrame.LookVector end
    if UserInputService:IsKeyDown(Enum.KeyCode.A) then moveDir = moveDir - cam.CFrame.RightVector end
    if UserInputService:IsKeyDown(Enum.KeyCode.D) then moveDir = moveDir + cam.CFrame.RightVector end
    if UserInputService:IsKeyDown(Enum.KeyCode.Space) then moveDir = moveDir + Vector3.new(0, 1, 0) end
    if UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) then moveDir = moveDir - Vector3.new(0, 1, 0) end

    if moveDir.Magnitude > 0 then
        BV.Velocity = moveDir.Unit * FlySpeed
    else
        BV.Velocity = Vector3.zero
    end

    BG.CFrame = cam.CFrame
    HumanoidRootPart.CFrame = CFrame.new(HumanoidRootPart.Position, HumanoidRootPart.Position + cam.CFrame.LookVector)
end)

-- ============ GODMODE (Hasar almır) ============
local function enableGodMode()
    if GodConn then GodConn:Disconnect() end

    -- 1) Humanoid MaxHealth / Health
    if Humanoid then
        Humanoid.MaxHealth = math.huge
        Humanoid.Health = math.huge
    end

    -- 2) ForceField (hər şeydən qoruyur)
    if HumanoidRootPart and not HumanoidRootPart:FindFirstChild("TSB_GodField") then
        local ff = Instance.new("ForceField")
        ff.Name = "TSB_GodField"
        ff.Visible = false
        ff.Parent = HumanoidRootPart
    end

    -- 3) Health yenilənməsi (davamlı)
    GodConn = RunService.Heartbeat:Connect(function()
        if not GodModeEnabled then return end
        if Humanoid and Humanoid.Parent then
            Humanoid.MaxHealth = math.huge
            Humanoid.Health = math.huge
        end
        if HumanoidRootPart and not HumanoidRootPart:FindFirstChild("TSB_GodField") then
            local ff = Instance.new("ForceField")
            ff.Name = "TSB_GodField"
            ff.Visible = false
            ff.Parent = HumanoidRootPart
        end
    end)
end

local function disableGodMode()
    if GodConn then GodConn:Disconnect() GodConn = nil end
    if Humanoid then
        Humanoid.MaxHealth = 100
        Humanoid.Health = 100
    end
    if HumanoidRootPart then
        local ff = HumanoidRootPart:FindFirstChild("TSB_GodField")
        if ff then ff:Destroy() end
    end
end

-- ============ AIMBOT ============
local function getClosestEnemy()
    local cam = workspace.CurrentCamera
    local screenCenter = Vector2.new(cam.ViewportSize.X / 2, cam.ViewportSize.Y / 2)
    local closest, dist = nil, AimbotFOV

    for _, player in ipairs(Players:GetPlayers()) do
        if player ~= LocalPlayer and player.Character then
            local target = player.Character:FindFirstChild(AimPart)
                or player.Character:FindFirstChild("HumanoidRootPart")
            local hum = player.Character:FindFirstChildOfClass("Humanoid")
            if target and hum and hum.Health > 0 then
                local screenPos, onScreen = cam:WorldToViewportPoint(target.Position)
                if onScreen then
                    local d = (Vector2.new(screenPos.X, screenPos.Y) - screenCenter).Magnitude
                    if d < dist then
                        dist = d
                        closest = target
                    end
                end
            end
        end
    end
    return closest
end

local function aimAt(target)
    local cam = workspace.CurrentCamera
    local targetPos = target.Position
    -- Sürət kompensasiyası (hərəkət edən düşmən)
    local vel = target.AssemblyLinearVelocity
    targetPos = targetPos + vel * 0.02
    local newCF = CFrame.new(cam.CFrame.Position, targetPos)
    cam.CFrame = cam.CFrame:Lerp(newCF, 1 - AimbotSmooth)
end

-- Aimbot döngəsi
AimConn = RunService.RenderStepped:Connect(function()
    if not AimbotEnabled then return end
    local target = getClosestEnemy()
    if target then
        aimAt(target)
    end
end)

-- Aimbot tetikleyici (E basılı tutanda avtomatik atəş)
UserInputService.InputBegan:Connect(function(input, gp)
    if gp then return end
    if input.KeyCode == AimbotKey then
        AimbotEnabled = not AimbotEnabled
        -- Mouse1 basılı tutma simulyasiyası (auto-fire)
        if AimbotEnabled then
            task.spawn(function()
                while AimbotEnabled do
                    local target = getClosestEnemy()
                    if target then
                        -- Sol klik simulyasiya
                        local vim = game:GetService("VirtualInputManager")
                        pcall(function() vim:SendMouseButtonEvent(0, 0, 0, true, game, 0) end)
                        task.wait(0.05)
                        pcall(function() vim:SendMouseButtonEvent(0, 0, 0, false, game, 0) end)
                    end
                    task.wait(0.1)
                end
            end)
        end
    end
end)

-- ============ DÜYMƏLƏR ============
UserInputService.InputBegan:Connect(function(input, gp)
    if gp then return end

    if input.KeyCode == FlyKey then
        FlyEnabled = not FlyEnabled
        if FlyEnabled then enableFly() else disableFly() end
    end

    if input.KeyCode == GodKey then
        GodModeEnabled = not GodModeEnabled
        if GodModeEnabled then enableGodMode() else disableGodMode() end
    end

    if input.KeyCode == ToggleKey then
        if _G.TSB_MenuFrame then
            _G.TSB_MenuFrame.Visible = not _G.TSB_MenuFrame.Visible
        end
    end
end)

-- ============ GUI ============
local oldGui = CoreGui:FindFirstChild("TSB_DARK_GUI")
if oldGui then oldGui:Destroy() end

local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "TSB_DARK_GUI"
ScreenGui.ResetOnSpawn = false
ScreenGui.Parent = CoreGui

-- Balaca kvadrat düymə
local OpenBtn = Instance.new("TextButton")
OpenBtn.Name = "OpenButton"
OpenBtn.Size = UDim2.new(0, 48, 0, 48)
OpenBtn.Position = UDim2.new(0, 15, 0.5, -100)
OpenBtn.BackgroundColor3 = Color3.fromRGB(255, 0, 100)
OpenBtn.BorderSizePixel = 0
OpenBtn.Text = "TSB"
OpenBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
OpenBtn.TextScaled = true
OpenBtn.Font = Enum.Font.GothamBold
OpenBtn.Parent = ScreenGui

local openCorner = Instance.new("UICorner")
openCorner.CornerRadius = UDim.new(0, 12)
openCorner.Parent = OpenBtn

local openStroke = Instance.new("UIStroke")
openStroke.Color = Color3.fromRGB(255, 255, 255)
openStroke.Thickness = 2
openStroke.Parent = OpenBtn

-- ============ MENYU ============
local MenuFrame = Instance.new("Frame")
MenuFrame.Name = "MenuFrame"
MenuFrame.Size = UDim2.new(0, 260, 0, 380)
MenuFrame.Position = UDim2.new(0, 75, 0.5, -190)
MenuFrame.BackgroundColor3 = Color3.fromRGB(18, 18, 28)
MenuFrame.BorderSizePixel = 0
MenuFrame.Visible = false
MenuFrame.Parent = ScreenGui
_G.TSB_MenuFrame = MenuFrame

local menuCorner = Instance.new("UICorner")
menuCorner.CornerRadius = UDim.new(0, 14)
menuCorner.Parent = MenuFrame

local menuStroke = Instance.new("UIStroke")
menuStroke.Color = Color3.fromRGB(255, 0, 100)
menuStroke.Thickness = 2
menuStroke.Parent = MenuFrame

-- Başlıq
local Title = Instance.new("TextLabel")
Title.Size = UDim2.new(1, 0, 0, 36)
Title.BackgroundColor3 = Color3.fromRGB(255, 0, 100)
Title.BorderSizePixel = 0
Title.Text = "TSB DARK - GOD + AIMBOT"
Title.TextColor3 = Color3.fromRGB(255, 255, 255)
Title.TextScaled = true
Title.Font = Enum.Font.GothamBold
Title.Parent = MenuFrame

local titleCorner = Instance.new("UICorner")
titleCorner.CornerRadius = UDim.new(0, 14)
titleCorner.Parent = Title

-- Bağla düyməsi
local CloseBtn = Instance.new("TextButton")
CloseBtn.Size = UDim2.new(0, 28, 0, 28)
CloseBtn.Position = UDim2.new(1, -32, 0, 4)
CloseBtn.BackgroundColor3 = Color3.fromRGB(255, 50, 50)
CloseBtn.BorderSizePixel = 0
CloseBtn.Text = "X"
CloseBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
CloseBtn.TextScaled = true
CloseBtn.Font = Enum.Font.GothamBold
CloseBtn.Parent = Title

local closeCorner = Instance.new("UICorner")
closeCorner.CornerRadius = UDim.new(0, 8)
closeCorner.Parent = CloseBtn

-- Köməkçi: düymə yaratma
local function makeButton(text, yPos, color)
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(1, -20, 0, 40)
    btn.Position = UDim2.new(0, 10, 0, yPos)
    btn.BackgroundColor3 = color or Color3.fromRGB(40, 40, 58)
    btn.BorderSizePixel = 0
    btn.Text = text
    btn.TextColor3 = Color3.fromRGB(255, 255, 255)
    btn.TextScaled = true
    btn.Font = Enum.Font.GothamBold
    btn.Parent = MenuFrame
    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, 8)
    c.Parent = btn
    return btn
end

-- Fly
local FlyBtn = makeButton("🪽 Fly: OFF (F)", 46)
FlyBtn.MouseButton1Click:Connect(function()
    FlyEnabled = not FlyEnabled
    if FlyEnabled then
        enableFly()
        FlyBtn.Text = "🪽 Fly: ON (F)"
        FlyBtn.BackgroundColor3 = Color3.fromRGB(0, 200, 100)
    else
        disableFly()
        FlyBtn.Text = "🪽 Fly: OFF (F)"
        FlyBtn.BackgroundColor3 = Color3.fromRGB(40, 40, 58)
    end
end)

-- Godmode
local GodBtn = makeButton("🛡️ Godmode: OFF (G)", 92)
GodBtn.MouseButton1Click:Connect(function()
    GodModeEnabled = not GodModeEnabled
    if GodModeEnabled then
        enableGodMode()
        GodBtn.Text = "🛡️ Godmode: ON (G)"
        GodBtn.BackgroundColor3 = Color3.fromRGB(0, 200, 100)
    else
        disableGodMode()
        GodBtn.Text = "🛡️ Godmode: OFF (G)"
        GodBtn.BackgroundColor3 = Color3.fromRGB(40, 40, 58)
    end
end)

-- Aimbot
local AimBtn = makeButton("🎯 Aimbot: OFF (E)", 138)
AimBtn.MouseButton1Click:Connect(function()
    AimbotEnabled = not AimbotEnabled
    if AimbotEnabled then
        AimBtn.Text = "🎯 Aimbot: ON (E)"
        AimBtn.BackgroundColor3 = Color3.fromRGB(0, 200, 100)
    else
        AimBtn.Text = "🎯 Aimbot: OFF (E)"
        AimBtn.BackgroundColor3 = Color3.fromRGB(40, 40, 58)
    end
end)

-- Aimbot FOV
local FOVLabel = Instance.new("TextLabel")
FOVLabel.Size = UDim2.new(1, -20, 0, 22)
FOVLabel.Position = UDim2.new(0, 10, 0, 186)
FOVLabel.BackgroundTransparency = 1
FOVLabel.Text = "Aimbot FOV: 500"
FOVLabel.TextColor3 = Color3.fromRGB(200, 200, 220)
FOVLabel.TextScaled = true
FOVLabel.Font = Enum.Font.GothamBold
FOVLabel.Parent = MenuFrame

local FOVBox = Instance.new("TextBox")
FOVBox.Size = UDim2.new(1, -20, 0, 32)
FOVBox.Position = UDim2.new(0, 10, 0, 210)
FOVBox.BackgroundColor3 = Color3.fromRGB(40, 40, 58)
FOVBox.BorderSizePixel = 0
FOVBox.Text = "500"
FOVBox.TextColor3 = Color3.fromRGB(255, 255, 255)
FOVBox.TextScaled = true
FOVBox.Font = Enum.Font.GothamBold
FOVBox.Parent = MenuFrame
local fovCorner = Instance.new("UICorner")
fovCorner.CornerRadius = UDim.new(0, 8)
fovCorner.Parent = FOVBox
FOVBox.FocusLost:Connect(function()
    local n = tonumber(FOVBox.Text)
    if n and n > 0 then
        AimbotFOV = n
        FOVLabel.Text = "Aimbot FOV: " .. AimbotFOV
    end
end)

-- Fly sürəti
local SpeedLabel = Instance.new("TextLabel")
SpeedLabel.Size = UDim2.new(1, -20, 0, 22)
SpeedLabel.Position = UDim2.new(0, 10, 0, 252)
SpeedLabel.BackgroundTransparency = 1
SpeedLabel.Text = "Fly Sürəti: 120"
SpeedLabel.TextColor3 = Color3.fromRGB(200, 200, 220)
SpeedLabel.TextScaled = true
SpeedLabel.Font = Enum.Font.GothamBold
SpeedLabel.Parent = MenuFrame

local SpeedBox = Instance.new("TextBox")
SpeedBox.Size = UDim2.new(1, -20, 0, 32)
SpeedBox.Position = UDim2.new(0, 10, 0, 276)
SpeedBox.BackgroundColor3 = Color3.fromRGB(40, 40, 58)
SpeedBox.BorderSizePixel = 0
SpeedBox.Text = "120"
SpeedBox.TextColor3 = Color3.fromRGB(255, 255, 255)
SpeedBox.TextScaled = true
SpeedBox.Font = Enum.Font.GothamBold
SpeedBox.Parent = MenuFrame
local speedCorner = Instance.new("UICorner")
speedCorner.CornerRadius = UDim.new(0, 8)
speedCorner.Parent = SpeedBox
SpeedBox.FocusLost:Connect(function()
    local n = tonumber(SpeedBox.Text)
    if n and n > 0 then
        FlySpeed = n
        SpeedLabel.Text = "Fly Sürəti: " .. FlySpeed
    end
end)

-- Info
local InfoLabel = Instance.new("TextLabel")
InfoLabel.Size = UDim2.new(1, -20, 0, 50)
InfoLabel.Position = UDim2.new(0, 10, 0, 320)
InfoLabel.BackgroundTransparency = 1
InfoLabel.Text = "F=Fly | G=God | E=Aimbot\nWASD+Space/Ctrl | RightShift=Menyu"
InfoLabel.TextColor3 = Color3.fromRGB(150, 150, 180)
InfoLabel.TextScaled = true
InfoLabel.Font = Enum.Font.Gotham
InfoLabel.TextWrapped = true
InfoLabel.Parent = MenuFrame

-- ============ MENYU FUNKSİYALARI ============
OpenBtn.MouseButton1Click:Connect(function()
    MenuFrame.Visible = not MenuFrame.Visible
end)
CloseBtn.MouseButton1Click:Connect(function()
    MenuFrame.Visible = false
end)

-- Drag
local dragging, dragInput, dragStart, startPos
Title.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 then
        dragging = true
        dragStart = input.Position
        startPos = MenuFrame.Position
        input.Changed:Connect(function()
            if input.UserInputState == Enum.UserInputState.End then dragging = false end
        end)
    end
end)
Title.InputChanged:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseMovement then dragInput = input end
end)
UserInputService.InputChanged:Connect(function(input)
    if input == dragInput and dragging then
        local delta = input.Position - dragStart
        MenuFrame.Position = UDim2.new(
            startPos.X.Scale, startPos.X.Offset + delta.X,
            startPos.Y.Scale, startPos.Y.Offset + delta.Y
        )
    end
end)

-- ============ RESPAWN ============
LocalPlayer.CharacterAdded:Connect(function(char)
    Character = char
    HumanoidRootPart = char:WaitForChild("HumanoidRootPart")
    Humanoid = char:WaitForChild("Humanoid")
    task.wait(0.5)
    if FlyEnabled then enableFly() end
    if GodModeEnabled then enableGodMode() end
end)

print("[TSB DARK] GODMODE + AIMBOT + FLY yükləndi!")
print("F=Fly | G=Godmode | E=Aimbot | RightShift=Menyu")
