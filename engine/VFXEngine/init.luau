-- VFXEngine: plays code-made stylised effects. Use it from a LocalScript.
--
--   local VFX = require(game.ReplicatedStorage.VFXEngine)
--   local fx = VFX.Play("ToonBoom", CFrame.new(0, 0, 0))
--   VFX.Play("EmberShot", hand.CFrame, { To = target.Position })
--   local aura = VFX.Play("SoulAura", feet, { Follow = root, Upright = true })
--   aura:Finish() -- fades out; fx:Stop() ends at once
--
-- Options: Scale, Speed, Loop, Follow, Upright, To, Detail, Sounds, OnCue, OnFinished, Parent,
-- plus the options a single effect reads.
local RunService = game:GetService("RunService")

local Canvas = require(script.Canvas)

local VFX = {
	Effects = {},
	ScreenEffects = 1, -- 0 turns shake, flash and zoom off, for example from a settings menu
	MaxDistance = 450, -- studs from the camera; further away nothing is drawn
	Detail = 1, -- upper limit for every effect; lower it for phones
}

local playing = {}
local free = {} -- finished canvases, kept so the next effect starts without creating parts
local bound = false
local slow = 1 / 60 -- running average of the frame time
local screen = nil

---------------------------------------------------------------- screen: shake, zoom, flash

local shaken, unshaken, addedFov, setFov = nil, nil, 0, nil

local function restoreCamera(cam)
	-- only undo our own change; a camera script may already have written a fresh one
	if shaken and cam.CFrame == shaken then
		cam.CFrame = unshaken
	end
	if addedFov ~= 0 and setFov and math.abs(cam.FieldOfView - setFov) < 1e-3 then
		cam.FieldOfView = setFov - addedFov
	end
	shaken, addedFov = nil, 0
end

local function applyScreen(cam, want)
	local power = VFX.ScreenEffects
	local calm = game:GetService("GuiService").ReducedMotionEnabled
	if want.shake > 0.004 and power > 0 and not calm then
		local n = os.clock() * 34
		local s = math.min(want.shake, 2.5) * power
		unshaken = cam.CFrame
		-- moves the camera without turning it, so it never fights the default camera
		cam.CFrame = unshaken * CFrame.new(math.noise(n, 1.3) * s, math.noise(n, 7.7) * s, 0)
		shaken = cam.CFrame
	end
	if math.abs(want.zoom) > 0.05 and power > 0 and not calm then
		addedFov = math.clamp(want.zoom, -25, 25) * power
		cam.FieldOfView += addedFov
		setFov = cam.FieldOfView
	end
	local tint = want.flash > 0.004 or want.dim > 0.004
	if tint and power > 0 and not screen then
		screen = Instance.new("ColorCorrectionEffect")
		screen.Name = "VFXScreen"
	end
	if screen then
		if tint and power > 0 then
			local dim = math.min(want.dim, 0.8) * power
			screen.Brightness = math.min(want.flash, 0.6) * power * 0.5 - dim * 0.35
			screen.TintColor = Color3.new(1, 1, 1):Lerp(want.color, math.min(want.flash + dim, 1) * 0.5 * power)
			screen.Saturation = -dim * 0.4
			if screen.Parent ~= cam then
				screen.Parent = cam
			end
			screen.Enabled = true
		else
			screen.Enabled = false
		end
	end
end

---------------------------------------------------------------- handle

local Handle = {}
Handle.__index = Handle

function Handle:Stop()
	if playing[self] then
		playing[self] = nil
		if #free < 8 and not self.options.Parent then
			self.canvas:Rest()
			table.insert(free, self.canvas)
		else
			self.canvas:Destroy()
		end
		if self.options.OnFinished then
			task.spawn(self.options.OnFinished)
		end
	end
end

-- let a looping effect fade out, then stop. Other effects simply play to their end.
function Handle:Finish()
	if self.effect.Loop then
		self.ending = self.ending or self.time
	else
		self.options.Loop = false
	end
end

function Handle:SetCFrame(cf: CFrame)
	self.cframe = cf
end

-- move the end point of a beam or projectile
function Handle:SetTarget(to)
	self.options.To = to
end

-- jump to a time in seconds
function Handle:Seek(t: number)
	self.time = t
end

local function sound(handle, name)
	local s = (handle.options.Sounds or handle.effect.Sounds or {})[name]
	if not s then
		return
	end
	s = if type(s) == "table" then s else { Id = s }
	local at = Instance.new("Attachment")
	at.Name = "VFXSound"
	at.WorldPosition = handle.canvas.origin.Position
	at.Parent = workspace.Terrain
	local snd = Instance.new("Sound")
	snd.SoundId = if type(s.Id) == "table" then s.Id[math.random(#s.Id)] else s.Id
	snd.Volume = s.Volume or 0.7
	snd.PlaybackSpeed = (s.Pitch or 1) * (0.95 + math.random() * 0.1)
	snd.RollOffMaxDistance = s.Distance or 250
	snd.Parent = at
	snd:Play()
	game:GetService("Debris"):AddItem(at, s.Life or 10)
end

local function place(handle)
	local follow = handle.options.Follow
	if follow then
		if not follow:IsDescendantOf(workspace) then
			return false
		end
		local cf = if follow:IsA("Attachment") then follow.WorldCFrame else follow.CFrame
		if handle.options.Upright then
			local flat = cf.LookVector * Vector3.new(1, 0, 1)
			cf = if flat.Magnitude > 0.01 then CFrame.lookAt(cf.Position, cf.Position + flat) else CFrame.new(cf.Position)
		end
		handle.offset = handle.offset or cf:ToObjectSpace(handle.cframe)
		handle.cframe = cf * handle.offset
	end
	handle.canvas.origin = handle.cframe
	local to = handle.options.To
	if to and typeof(to) == "Instance" then
		to = if to:IsA("Attachment") then to.WorldPosition else to.Position
	end
	handle.canvas.target = to and handle.cframe:PointToObjectSpace(to) / handle.canvas.scale
	return true
end

-- advances time; the picture freezes for a moment at every Hold (hit-stop)
local function advance(handle, dt)
	local effect = handle.effect
	if handle.hold > 0 then
		handle.hold -= dt
		return
	end
	local before = handle.time
	local after = before + dt * handle.speed
	for _, h in effect.Hold or {} do
		if h[1] > before and h[1] <= after then
			after = h[1]
			handle.hold = h[2]
		end
	end
	handle.time = after
	for name, at in effect.Cues or {} do
		if (at > before or (at == 0 and before == 0)) and at <= after then
			sound(handle, name)
			if handle.options.OnCue then
				task.spawn(handle.options.OnCue, name)
			end
		end
	end
end

local function step(dt: number)
	slow += (math.min(dt, 0.1) - slow) * 0.05
	local cam = workspace.CurrentCamera
	restoreCamera(cam)
	local eye = cam.CFrame.Position
	local want = { shake = 0, zoom = 0, flash = 0, dim = 0, color = Color3.new(1, 1, 1) }
	for handle in table.clone(playing) do
		if not playing[handle] then
			continue
		end
		local effect, canvas = handle.effect, handle.canvas
		advance(handle, dt)
		canvas.life = 1
		if effect.Loop then
			local out = effect.FadeOut or 0.4
			canvas.life = math.clamp(handle.time / (effect.FadeIn or 0.35), 0, 1)
			if handle.ending then
				canvas.life *= 1 - (handle.time - handle.ending) / out
				if canvas.life <= 0 then
					handle:Stop()
					continue
				end
			end
		elseif handle.time >= effect.Duration then
			if handle.options.Loop then
				handle.time %= effect.Duration
			else
				handle:Stop()
				continue
			end
		end
		if not place(handle) then
			handle:Stop()
			continue
		end
		local away = (handle.cframe.Position - eye).Magnitude
		canvas:Begin(eye, want, math.clamp(1.3 - away / 160, 0, 1))
		local ok, err = true, nil
		if away <= VFX.MaxDistance then
			ok, err = pcall(effect.Draw, canvas, handle.time, handle.options)
		end
		canvas:Finish()
		if not ok then
			warn(`[VFXEngine] {handle.name}: {err}`)
			handle:Stop()
		end
	end
	applyScreen(cam, want)
	if next(playing) == nil and bound then
		bound = false
		RunService:UnbindFromRenderStep("VFXEngine")
		restoreCamera(cam)
		if screen then
			screen.Enabled = false
		end
	end
end

---------------------------------------------------------------- public

function VFX.Register(name: string, effect)
	assert(type(effect.Duration) == "number" and type(effect.Draw) == "function", "effect needs Duration and Draw")
	VFX.Effects[name] = effect
end

local function find(name)
	return VFX.Effects[name] or error(`[VFXEngine] there is no effect called "{name}"`, 3)
end

-- fewer pieces when the game runs slowly or the effect is far away; fixed for one play, so nothing pops
local function detailFor(cf, options)
	if options.Detail then
		return math.clamp(options.Detail, 0.25, 1)
	end
	local detail = VFX.Detail
	if slow > 1 / 27 then
		detail *= 0.6
	end
	if (workspace.CurrentCamera.CFrame.Position - cf.Position).Magnitude > 160 then
		detail *= 0.6
	end
	return math.clamp(detail, 0.25, 1)
end

function VFX.Play(name: string, cf: CFrame, options)
	assert(RunService:IsClient(), "VFXEngine runs on the client. Fire a RemoteEvent and call Play in a LocalScript.")
	local effect = find(name)
	options = if options then table.clone(options) else {}
	local canvas = table.remove(free) or Canvas.new()
	canvas:Wake(cf, options.Scale or 1, options.Parent or workspace, detailFor(cf, options))
	local handle = setmetatable({
		name = name,
		effect = effect,
		options = options,
		speed = options.Speed or 1,
		time = 0,
		hold = 0,
		cframe = cf,
		canvas = canvas,
	}, Handle)
	place(handle) -- measures the offset to Follow now, before it moves on
	playing[handle] = true
	if not bound then
		bound = true
		-- after the camera has moved, so everything faces it exactly
		RunService:BindToRenderStep("VFXEngine", Enum.RenderPriority.Camera.Value + 5, step)
	end
	return handle
end

-- build the parts an effect needs ahead of time, a little every frame. Call while loading.
function VFX.Preload(name: string)
	local effect = find(name)
	local canvas = Canvas.new()
	canvas:Wake(CFrame.new(0, 1e5, 0), 1, workspace, VFX.Detail)
	for i = 0, 15 do
		canvas:Begin(Vector3.new(0, 1e5 + 8, 40), nil, 0)
		pcall(effect.Draw, canvas, effect.Duration * i / 15, {})
		canvas:Finish()
		task.wait()
	end
	canvas:Rest()
	table.insert(free, canvas)
end

-- seconds until a cue, for example to time damage on the server: task.wait(VFX.CueTime("StormStrike", "Hit"))
function VFX.CueTime(name: string, cue: string, speed: number?): number
	local at = (find(name).Cues or {})[cue] or 0
	return at / (speed or 1)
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
