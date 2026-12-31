-- VFXEngine: plays code-made stylised effects. Use it from a LocalScript.
--
--   local VFX = require(game.ReplicatedStorage.VFXEngine)
--   local fx = VFX.Play("ToonBoom", CFrame.new(0, 0, 0))
--   VFX.Play("VoidBeam", root.CFrame, { Scale = 0.5, Speed = 1.2, Length = 60 })
--   fx:Stop()
--
-- Options: Scale, Speed, Loop, Parent, OnFinished, plus the options a single effect reads.
local RunService = game:GetService("RunService")

local Canvas = require(script.Canvas)

local VFX = { Effects = {} }
local playing = {}
local connection = nil

local Handle = {}
Handle.__index = Handle

function Handle:Stop()
	if playing[self] then
		playing[self] = nil
		self.canvas:Destroy()
		if self.options.OnFinished then
			task.spawn(self.options.OnFinished)
		end
	end
end

-- move a running effect, for example to follow a character
function Handle:SetCFrame(cf: CFrame)
	self.canvas.origin = cf
end

-- jump to a time in seconds
function Handle:Seek(t: number)
	self.time = t
end

local function step(dt: number)
	local cam = workspace.CurrentCamera.CFrame.Position
	for handle in table.clone(playing) do
		if playing[handle] then
			handle.time += dt * handle.speed
			if handle.time >= handle.effect.Duration then
				if handle.options.Loop then
					handle.time %= handle.effect.Duration
				else
					handle:Stop()
					continue
				end
			end
			local canvas = handle.canvas
			canvas:Begin(cam)
			local ok, err = pcall(handle.effect.Draw, canvas, handle.time, handle.options)
			canvas:Finish()
			if not ok then
				warn(`[VFXEngine] {handle.name}: {err}`)
				handle:Stop()
			end
		end
	end
	if next(playing) == nil and connection then
		connection:Disconnect()
		connection = nil
	end
end

function VFX.Register(name: string, effect)
	assert(type(effect.Duration) == "number" and type(effect.Draw) == "function", "effect needs Duration and Draw")
	VFX.Effects[name] = effect
end

function VFX.Play(name: string, cf: CFrame, options)
	assert(RunService:IsClient(), "VFXEngine runs on the client. Fire a RemoteEvent and call Play in a LocalScript.")
	local effect = VFX.Effects[name]
	if not effect then
		error(`[VFXEngine] there is no effect called "{name}"`, 2)
	end
	options = options or {}
	local handle = setmetatable({
		name = name,
		effect = effect,
		options = options,
		speed = options.Speed or 1,
		time = 0,
		canvas = Canvas.new(cf, options.Scale or 1, options.Parent or workspace),
	}, Handle)
	playing[handle] = true
	if not connection then
		connection = RunService.RenderStepped:Connect(step)
	end
	return handle
end

function VFX.StopAll()
	for handle in table.clone(playing) do
		handle:Stop()
	end
end

for _, module in script.Effects:GetChildren() do
	VFX.Register(module.Name, require(module))
end

return VFX
