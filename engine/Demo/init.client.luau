-- Demo: plays every effect in a loop. Click a button or press 1-9 to pick one, 0 for all.
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local VFX = require(game:GetService("ReplicatedStorage"):WaitForChild("VFXEngine"))
local Stages = require(script:WaitForChild("Stages"))

local Order = {}
for name in VFX.Effects do
	table.insert(Order, name)
end
table.sort(Order)

local AT = CFrame.new(0, 200, 0)
local playAll, index, current, stageFolder = true, 0, nil, nil
local buttons = {}

local bloom = Instance.new("BloomEffect")
bloom.Intensity = 0.55
bloom.Size = 28
bloom.Threshold = 1.1
bloom.Parent = Lighting
Lighting.ClockTime = 14
Lighting.GlobalShadows = false
Lighting.EnvironmentDiffuseScale = 0
Lighting.EnvironmentSpecularScale = 0

local view = nil
RunService:BindToRenderStep("VFXDemoCamera", Enum.RenderPriority.Camera.Value + 1, function()
	if view then
		local cam = workspace.CurrentCamera
		cam.CameraType = Enum.CameraType.Scriptable
		cam.FieldOfView = 40
		cam.CFrame = view
	end
end)

local function show(i)
	index = i
	local name = Order[i]
	local stage = Stages.Get(name, VFX.Effects[name])
	if current then
		local old = current
		current = nil
		old:Stop()
	end
	if stageFolder then
		stageFolder:Destroy()
	end
	stageFolder = Instance.new("Folder")
	stageFolder.Name = "VFXStage"
	stage.build(stageFolder)
	for _, p in stageFolder:GetChildren() do
		p.CFrame = AT * p.CFrame
	end
	stageFolder.Parent = workspace
	Lighting.Ambient = stage.ambient
	Lighting.OutdoorAmbient = stage.ambient
	Lighting.Brightness = stage.sun
	local offset = stage.at or Vector3.zero
	view = AT * CFrame.lookAt(stage.eye, stage.look)
	for j, b in buttons do
		b.BackgroundColor3 = if j == i then Color3.fromRGB(255, 70, 160) else Color3.fromRGB(35, 36, 48)
	end
	local handle
	handle = VFX.Play(name, AT * CFrame.new(offset), {
		OnFinished = function()
			if current == handle then
				task.wait(0.35)
				if current == handle then
					show(if playAll then index % #Order + 1 else index)
				end
			end
		end,
	})
	current = handle
	if VFX.Effects[name].Loop then
		task.delay(VFX.Effects[name].Duration, function()
			handle:Finish()
		end)
	end
end

local gui = Instance.new("ScreenGui")
gui.Name = "VFXDemo"
gui.ResetOnSpawn = false
local bar = Instance.new("Frame")
bar.AnchorPoint = Vector2.new(0.5, 1)
bar.Position = UDim2.new(0.5, 0, 1, -16)
bar.Size = UDim2.new(0.94, 0, 0, 38)
bar.BackgroundTransparency = 1
bar.Parent = gui
local layout = Instance.new("UIListLayout")
layout.FillDirection = Enum.FillDirection.Horizontal
layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
layout.SortOrder = Enum.SortOrder.LayoutOrder
layout.Padding = UDim.new(0, 6)
layout.Parent = bar

local function pick(i)
	playAll = i > #Order
	show(if playAll then 1 else i)
end

for i = 1, #Order + 1 do
	local b = Instance.new("TextButton")
	b.LayoutOrder = i
	b.Size = UDim2.new(1 / (#Order + 1), -6, 1, 0)
	b.BackgroundColor3 = Color3.fromRGB(35, 36, 48)
	b.TextColor3 = Color3.new(1, 1, 1)
	b.Font = Enum.Font.GothamBold
	b.TextScaled = true
	b.Text = if i > #Order then "0  Play all" else `{i}  {Order[i]}`
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 8)
	corner.Parent = b
	local pad = Instance.new("UIPadding")
	pad.PaddingTop = UDim.new(0.28, 0)
	pad.PaddingBottom = UDim.new(0.28, 0)
	pad.Parent = b
	b.Activated:Connect(function()
		pick(i)
	end)
	b.Parent = bar
	if i <= #Order then
		buttons[i] = b
	end
end
gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

UserInputService.InputBegan:Connect(function(input, processed)
	local n = input.KeyCode.Value - Enum.KeyCode.Zero.Value
	if processed or n < 0 or n > 9 then
		return
	end
	if n == 0 then
		pick(#Order + 1)
	elseif n <= #Order then
		pick(n)
	end
end)

show(1)
