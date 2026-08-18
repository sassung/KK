--// YOUR GAME - Targeting LocalScript
--// getgenv configuration + GUI + FOV + workspace scanning

if not game:IsLoaded() then
	game.Loaded:Wait()
end

local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local RunService = game:GetService("RunService")

local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")
local Camera = workspace.CurrentCamera

--==================================================
-- GETGENV CONFIG
--==================================================

getgenv().TargetConfig = getgenv().TargetConfig or {
	Enabled = false,
	FOV = 250,
	VisibleCheck = true,
	TargetPart = "Head",
	ScanInterval = 10,
}

local Config = getgenv().TargetConfig

--==================================================
-- TARGET CACHE
--==================================================

local Targets = {}
local CurrentTarget = nil

local function scanWorkspace()
	table.clear(Targets)

	local seen = {}

	-- Players
	for _, player in ipairs(Players:GetPlayers()) do
		if player ~= LocalPlayer then
			local character = player.Character

			if character and not seen[character] then
				seen[character] = true
				table.insert(Targets, character)
			end
		end
	end

	-- NPCs / humanoid models
	for _, object in ipairs(workspace:GetDescendants()) do
		if object:IsA("Model")
			and object ~= LocalPlayer.Character
			and not seen[object] then

			local humanoid = object:FindFirstChildOfClass("Humanoid")

			if humanoid then
				seen[object] = true
				table.insert(Targets, object)
			end
		end
	end
end

scanWorkspace()

-- Rescan workspace every 10 seconds
task.spawn(function()
	while task.wait(Config.ScanInterval) do
		scanWorkspace()
	end
end)

--==================================================
-- TARGET FUNCTIONS
--==================================================

local function getTargetPart(model)
	local part = model:FindFirstChild(Config.TargetPart)

	if part and part:IsA("BasePart") then
		return part
	end

	local root = model:FindFirstChild("HumanoidRootPart")

	if root and root:IsA("BasePart") then
		return root
	end

	return model.PrimaryPart
end

local function isAlive(model)
	local humanoid = model:FindFirstChildOfClass("Humanoid")

	if humanoid then
		return humanoid.Health > 0
	end

	return true
end

local RayParams = RaycastParams.new()
RayParams.FilterType = Enum.RaycastFilterType.Exclude
RayParams.IgnoreWater = true

local function isVisible(part)
	if not Config.VisibleCheck then
		return true
	end

	local character = LocalPlayer.Character

	if not character then
		return false
	end

	RayParams.FilterDescendantsInstances = {
		character
	}

	local origin = Camera.CFrame.Position
	local direction = part.Position - origin

	local result = workspace:Raycast(
		origin,
		direction,
		RayParams
	)

	if not result then
		return true
	end

	return result.Instance:IsDescendantOf(part.Parent)
end

local function getAimPosition()
	if UIS.TouchEnabled and not UIS.MouseEnabled then
		local viewport = Camera.ViewportSize

		return Vector2.new(
			viewport.X / 2,
			viewport.Y / 2
		)
	end

	return UIS:GetMouseLocation()
end

local function getTarget()
	if not Config.Enabled then
		return nil
	end

	local aimPosition = getAimPosition()

	local closestTarget = nil
	local closestDistance = Config.FOV

	for _, model in ipairs(Targets) do
		if model
			and model.Parent
			and model ~= LocalPlayer.Character
			and isAlive(model) then

			local part = getTargetPart(model)

			if part then
				local screenPosition, onScreen =
					Camera:WorldToViewportPoint(part.Position)

				if onScreen then
					local screenPoint = Vector2.new(
						screenPosition.X,
						screenPosition.Y
					)

					local distance =
						(screenPoint - aimPosition).Magnitude

					if distance <= closestDistance
						and isVisible(part) then

						closestDistance = distance
						closestTarget = part
					end
				end
			end
		end
	end

	return closestTarget
end

--==================================================
-- GUI
--==================================================

local OldGui = PlayerGui:FindFirstChild("TargetingGUI")

if OldGui then
	OldGui:Destroy()
end

local Gui = Instance.new("ScreenGui")
Gui.Name = "TargetingGUI"
Gui.ResetOnSpawn = false
Gui.IgnoreGuiInset = true
Gui.Parent = PlayerGui

local Main = Instance.new("Frame")
Main.Size = UDim2.fromOffset(270, 205)
Main.Position = UDim2.new(0, 30, 0.5, -100)
Main.BorderSizePixel = 0
Main.BackgroundTransparency = 0.08
Main.Parent = Gui

local MainCorner = Instance.new("UICorner")
MainCorner.CornerRadius = UDim.new(0, 10)
MainCorner.Parent = Main

--==================================================
-- TITLE / DRAG
--==================================================

local Title = Instance.new("TextLabel")
Title.Size = UDim2.new(1, -50, 0, 40)
Title.Position = UDim2.fromOffset(12, 0)
Title.BackgroundTransparency = 1
Title.Text = "Targeting"
Title.TextSize = 18
Title.Font = Enum.Font.GothamBold
Title.TextXAlignment = Enum.TextXAlignment.Left
Title.Parent = Main

local Minimize = Instance.new("TextButton")
Minimize.Size = UDim2.fromOffset(38, 35)
Minimize.Position = UDim2.new(1, -43, 0, 3)
Minimize.BackgroundTransparency = 1
Minimize.Text = "—"
Minimize.TextSize = 22
Minimize.Font = Enum.Font.GothamBold
Minimize.Parent = Main

local dragging = false
local dragStart
local startPosition

Title.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1
		or input.UserInputType == Enum.UserInputType.Touch then

		dragging = true
		dragStart = input.Position
		startPosition = Main.Position
	end
end)

UIS.InputChanged:Connect(function(input)
	if not dragging then
		return
	end

	if input.UserInputType == Enum.UserInputType.MouseMovement
		or input.UserInputType == Enum.UserInputType.Touch then

		local delta = input.Position - dragStart

		Main.Position = UDim2.new(
			startPosition.X.Scale,
			startPosition.X.Offset + delta.X,
			startPosition.Y.Scale,
			startPosition.Y.Offset + delta.Y
		)
	end
end)

UIS.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1
		or input.UserInputType == Enum.UserInputType.Touch then

		dragging = false
	end
end)

--==================================================
-- ENABLE
--==================================================

local Enable = Instance.new("TextButton")
Enable.Size = UDim2.new(1, -24, 0, 38)
Enable.Position = UDim2.fromOffset(12, 47)
Enable.TextSize = 15
Enable.Font = Enum.Font.GothamMedium
Enable.Parent = Main

local EnableCorner = Instance.new("UICorner")
EnableCorner.CornerRadius = UDim.new(0, 7)
EnableCorner.Parent = Enable

local function updateEnableText()
	Enable.Text = Config.Enabled
		and "Targeting: ON"
		or "Targeting: OFF"
end

updateEnableText()

Enable.Activated:Connect(function()
	Config.Enabled = not Config.Enabled
	updateEnableText()
end)

--==================================================
-- FOV
--==================================================

local FOVLabel = Instance.new("TextLabel")
FOVLabel.Size = UDim2.new(1, -24, 0, 25)
FOVLabel.Position = UDim2.fromOffset(12, 91)
FOVLabel.BackgroundTransparency = 1
FOVLabel.TextSize = 14
FOVLabel.Font = Enum.Font.Gotham
FOVLabel.TextXAlignment = Enum.TextXAlignment.Left
FOVLabel.Parent = Main

local Slider = Instance.new("TextButton")
Slider.Size = UDim2.new(1, -24, 0, 18)
Slider.Position = UDim2.fromOffset(12, 120)
Slider.Text = ""
Slider.AutoButtonColor = false
Slider.Parent = Main

local SliderCorner = Instance.new("UICorner")
SliderCorner.CornerRadius = UDim.new(1, 0)
SliderCorner.Parent = Slider

local Fill = Instance.new("Frame")
Fill.BorderSizePixel = 0
Fill.Parent = Slider

local FillCorner = Instance.new("UICorner")
FillCorner.CornerRadius = UDim.new(1, 0)
FillCorner.Parent = Fill

local function updateFOV(value)
	Config.FOV = math.clamp(math.floor(value), 25, 600)

	FOVLabel.Text = "FOV: " .. Config.FOV

	local percentage =
		(Config.FOV - 25) / (600 - 25)

	Fill.Size = UDim2.new(
		percentage,
		0,
		1,
		0
	)
end

updateFOV(Config.FOV)

local function setSlider(inputX)
	local relative =
		(inputX - Slider.AbsolutePosition.X)
		/ Slider.AbsoluteSize.X

	relative = math.clamp(relative, 0, 1)

	local value =
		25 + relative * (600 - 25)

	updateFOV(value)
end

Slider.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1
		or input.UserInputType == Enum.UserInputType.Touch then

		setSlider(input.Position.X)
	end
end)

Slider.InputChanged:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseMovement
		or input.UserInputType == Enum.UserInputType.Touch then

		if UIS:IsMouseButtonPressed(Enum.UserInputType.MouseButton1)
			or input.UserInputType == Enum.UserInputType.Touch then

			setSlider(input.Position.X)
		end
	end
end)

--==================================================
-- VISIBILITY
--==================================================

local Visibility = Instance.new("TextButton")
Visibility.Size = UDim2.new(1, -24, 0, 32)
Visibility.Position = UDim2.fromOffset(12, 145)
Visibility.BackgroundTransparency = 1
Visibility.TextSize = 13
Visibility.Font = Enum.Font.Gotham
Visibility.TextXAlignment = Enum.TextXAlignment.Left
Visibility.Parent = Main

local function updateVisibilityText()
	Visibility.Text = Config.VisibleCheck
		and "Visibility check: ON"
		or "Visibility check: OFF"
end

updateVisibilityText()

Visibility.Activated:Connect(function()
	Config.VisibleCheck = not Config.VisibleCheck
	updateVisibilityText()
end)

--==================================================
-- RESCAN BUTTON
--==================================================

local ScanButton = Instance.new("TextButton")
ScanButton.Size = UDim2.new(1, -24, 0, 28)
ScanButton.Position = UDim2.fromOffset(12, 175)
ScanButton.Text = "Rescan Workspace"
ScanButton.TextSize = 12
ScanButton.Font = Enum.Font.GothamMedium
ScanButton.Parent = Main

local ScanCorner = Instance.new("UICorner")
ScanCorner.CornerRadius = UDim.new(0, 6)
ScanCorner.Parent = ScanButton

ScanButton.Activated:Connect(function()
	scanWorkspace()
end)

--==================================================
-- FOV CIRCLE
--==================================================

local Circle = Instance.new("Frame")
Circle.Name = "FOVCircle"
Circle.AnchorPoint = Vector2.new(0.5, 0.5)
Circle.BackgroundTransparency = 1
Circle.BorderSizePixel = 0
Circle.Parent = Gui

local CircleCorner = Instance.new("UICorner")
CircleCorner.CornerRadius = UDim.new(1, 0)
CircleCorner.Parent = Circle

local CircleStroke = Instance.new("UIStroke")
CircleStroke.Thickness = 2
CircleStroke.Transparency = 0.15
CircleStroke.Parent = Circle

--==================================================
-- MINIMIZE
--==================================================

local minimized = false

Minimize.Activated:Connect(function()
	minimized = not minimized

	for _, object in ipairs(Main:GetChildren()) do
		if object ~= Title
			and object ~= Minimize
			and object:IsA("GuiObject") then

			object.Visible = not minimized
		end
	end

	Main.Size = minimized
		and UDim2.fromOffset(270, 45)
		or UDim2.fromOffset(270, 205)

	Minimize.Text = minimized and "+" or "—"
end)

--==================================================
-- TARGET UPDATE
--==================================================

RunService.RenderStepped:Connect(function()
	local aimPosition = getAimPosition()

	Circle.Position = UDim2.fromOffset(
		aimPosition.X,
		aimPosition.Y
	)

	Circle.Size = UDim2.fromOffset(
		Config.FOV * 2,
		Config.FOV * 2
	)

	Circle.Visible = Config.Enabled

	CurrentTarget = getTarget()
end)

--==================================================
-- GLOBAL ACCESS
--==================================================

getgenv().GetCurrentTarget = function()
	return CurrentTarget
end

getgenv().GetTargetPosition = function()
	if CurrentTarget then
		return CurrentTarget.Position
	end

	return nil
end

getgenv().RescanTargets = function()
	scanWorkspace()
end

print("[Targeting] Loaded")
print("[Targeting] getgenv configuration initialized")
print("[Targeting] Workspace scan interval:", Config.ScanInterval)
