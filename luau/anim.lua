-- Deterministic R6 animation stepper, Motor6D.C0 poses, and flicker-free vanish effects
if type(_G.ITT) ~= "table" then
	_G.ITT = {}
end

local Anim = {}
_G.ITT.Anim = Anim

local R6_ANIM_IDS = {
	walk = "rbxassetid://180426354",
	idle = "rbxassetid://180435571",
	idle2 = "rbxassetid://180435792",
	wave = "rbxassetid://128777973",
	point = "rbxassetid://128853357",
	laugh = "rbxassetid://129423131",
	cheer = "rbxassetid://129423030",
	dance = "rbxassetid://182435998",
	jump = "rbxassetid://125750702",
	sit = "rbxassetid://178130996",
}

-- Fixed R6 rest Motor6D.C0 table (never read rest C0 back from a posed model!)
local REST_C0 = {
	Neck = CFrame.new(0, 1, 0, -1, 0, 0, 0, 0, 1, 0, 1, 0),
	["Right Shoulder"] = CFrame.new(1, 0.5, 0, 0, 0, 1, 0, 1, 0, -1, 0, 0),
	["Left Shoulder"] = CFrame.new(-1, 0.5, 0, 0, 0, -1, 0, 1, 0, 1, 0, 0),
	["Right Hip"] = CFrame.new(1, -1, 0, 0, 0, 1, 0, 1, 0, -1, 0, 0),
	["Left Hip"] = CFrame.new(-1, -1, 0, 0, 0, -1, 0, 1, 0, 1, 0, 0),
}

local POSES = {
	none = {},
	shock = {
		["Right Shoulder"] = CFrame.Angles(0, 0, math.rad(130)) * CFrame.Angles(math.rad(-25), 0, 0),
		["Left Shoulder"] = CFrame.Angles(0, 0, math.rad(-130)) * CFrame.Angles(math.rad(-25), 0, 0),
	},
	arms_up = {
		["Right Shoulder"] = CFrame.Angles(0, 0, math.rad(165)),
		["Left Shoulder"] = CFrame.Angles(0, 0, math.rad(-165)),
	},
	point = {
		["Right Shoulder"] = CFrame.Angles(0, 0, math.rad(92)),
	},
	shrug = {
		["Right Shoulder"] = CFrame.Angles(0, 0, math.rad(55)) * CFrame.Angles(math.rad(-35), 0, 0),
		["Left Shoulder"] = CFrame.Angles(0, 0, math.rad(-55)) * CFrame.Angles(math.rad(-35), 0, 0),
	},
	hand_mouth = {
		["Right Shoulder"] = CFrame.Angles(0, 0, math.rad(115)) * CFrame.Angles(math.rad(35), 0, 0),
	},
	head_down = {
		Neck = CFrame.Angles(math.rad(-14), 0, 0),
	},
	look_up = {
		Neck = CFrame.Angles(math.rad(16), 0, 0),
	},
}

Anim.trackCache = {}

local function getTracks(model)
	local cached = Anim.trackCache[model]
	if cached then
		return cached
	end
	local hum = model:FindFirstChildOfClass("Humanoid")
	if not hum then
		return {}
	end
	local animator = hum:FindFirstChildOfClass("Animator")
	if not animator then
		animator = Instance.new("Animator")
		animator.Parent = hum
	end
	local map = {}
	for name, id in pairs(R6_ANIM_IDS) do
		local animObj = Instance.new("Animation")
		animObj.AnimationId = id
		local ok, tr = pcall(function()
			return animator:LoadAnimation(animObj)
		end)
		if ok and tr then
			tr.Looped = true
			map[name] = tr
		end
	end
	Anim.trackCache[model] = map
	return map
end

function Anim.resetJoints(model)
	local torso = model:FindFirstChild("Torso")
	if not torso then
		return
	end
	for jname, rest in pairs(REST_C0) do
		local j = torso:FindFirstChild(jname)
		if j and j:IsA("Motor6D") then
			j.C0 = rest
		end
	end
end

function Anim.step(model, animName, animTime, poseName, lookYawDeg, lookPitchDeg)
	local hum = model:FindFirstChildOfClass("Humanoid")
	local animator = hum and hum:FindFirstChildOfClass("Animator")
	local tracks = getTracks(model)

	-- Stop every foreign / unused track so nothing bleeds across frames
	if animator then
		for _, playing in ipairs(animator:GetPlayingAnimationTracks()) do
			if playing ~= tracks[animName] then
				playing:Stop(0)
			end
		end
	end

	local tr = tracks[animName or "idle"]
	if tr then
		if not tr.IsPlaying then
			tr:Play(0, 1, 0)
		end
		tr:AdjustSpeed(0)
		local len = tr.Length
		if len and len > 0.01 then
			tr.TimePosition = animTime % len
		else
			tr.TimePosition = animTime
		end
	end
	if animator then
		animator:StepAnimations(0)
	end

	Anim.resetJoints(model)
	local torso = model:FindFirstChild("Torso")
	if not torso then
		return
	end

	-- Apply pose on Motor6D.C0 (skip arm poses during walk so they never fight)
	if poseName and POSES[poseName] then
		for jname, offset in pairs(POSES[poseName]) do
			if not (animName == "walk" and (jname == "Right Shoulder" or jname == "Left Shoulder")) then
				local j = torso:FindFirstChild(jname)
				if j and j:IsA("Motor6D") then
					j.C0 = REST_C0[jname] * offset
				end
			end
		end
	end

	-- Clamp head look within +-35 deg so the face never turns away into a blank profile
	if (lookYawDeg and math.abs(lookYawDeg) > 0.1) or (lookPitchDeg and math.abs(lookPitchDeg) > 0.1) then
		local neck = torso:FindFirstChild("Neck")
		if neck and neck:IsA("Motor6D") then
			local cy = math.clamp(lookYawDeg or 0, -35, 35)
			local cp = math.clamp(lookPitchDeg or 0, -25, 25)
			neck.C0 = neck.C0 * CFrame.Angles(math.rad(cp), 0, math.rad(cy))
		end
	end
end

function Anim.applyVanish(model, t, vanishAt, parkPos)
	local hl = model:FindFirstChild("ITT_VanishHL")
	if not vanishAt or t < vanishAt - 0.8 then
		if hl then
			hl.Enabled = false
		end
		return false
	end
	if t < vanishAt then
		if not hl then
			hl = Instance.new("Highlight")
			hl.Name = "ITT_VanishHL"
			hl.FillColor = Color3.new(1, 1, 1)
			hl.OutlineColor = Color3.new(1, 1, 1)
			hl.Parent = model
		end
		local dt = vanishAt - t
		if dt <= 0.2 then
			hl.Enabled = true
			hl.FillTransparency = 0
		else
			local blink = math.floor(t * 18) % 3 == 0
			hl.Enabled = blink
			hl.FillTransparency = 0.15
		end
		return false
	else
		if hl then
			hl.Enabled = false
		end
		-- Park vanished character far away (never partial transparency on body!)
		model:PivotTo(CFrame.new(parkPos or Vector3.new(0, -400, 0)))
		return true
	end
end

return "Anim loaded"
