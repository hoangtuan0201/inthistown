-- Lighting presets & post-effect hygiene (no DepthOfField/Blur, single Atmosphere)
if type(_G.ITT) ~= "table" then
	_G.ITT = {}
end

local Light = {}
_G.ITT.Light = Light

local Lighting = game:GetService("Lighting")
local OUR_EFFECTS = {
	ITT_CC = true,
	ITT_Bloom = true,
	ITT_SunRays = true,
}

local function ensureEffect(className, name)
	local e = Lighting:FindFirstChild(name)
	if e and not e:IsA(className) then
		e:Destroy()
		e = nil
	end
	if not e then
		e = Instance.new(className)
		e.Name = name
		e.Parent = Lighting
	end
	return e
end

function Light.cleanPostEffects()
	for _, root in ipairs({ Lighting, workspace.CurrentCamera }) do
		if root then
			for _, e in ipairs(root:GetDescendants()) do
				if e:IsA("PostEffect") then
					if not OUR_EFFECTS[e.Name] or e:IsA("DepthOfFieldEffect") or e:IsA("BlurEffect") then
						e.Enabled = false
					end
				end
			end
		end
	end
	-- Keep exactly one Atmosphere
	local kept = nil
	for _, child in ipairs(Lighting:GetChildren()) do
		if child:IsA("Atmosphere") then
			if not kept and child.Name == "ITT_Atmosphere" then
				kept = child
			else
				child:Destroy()
			end
		end
	end
	if not kept then
		kept = Instance.new("Atmosphere")
		kept.Name = "ITT_Atmosphere"
		kept.Parent = Lighting
	end
	return kept
end

local PRESETS = {
	-- Three main colour looks for channel style selection
	bright_game = {
		ClockTime = 14.0,
		Brightness = 2.0,
		Ambient = Color3.fromRGB(92, 102, 118),
		OutdoorAmbient = Color3.fromRGB(110, 122, 138),
		ColorShift_Top = Color3.fromRGB(255, 248, 236),
		ShadowSoftness = 0.25,
		Exposure = -0.25,
		AtmoDensity = 0.22,
		AtmoHaze = 0.6,
		AtmoColor = Color3.fromRGB(195, 222, 255),
		CC_Sat = 0.26,
		CC_Contrast = 0.14,
		CC_Tint = Color3.fromRGB(255, 252, 246),
		BloomIntensity = 0.04,
		FillLight = false,
	},
	natural = {
		ClockTime = 16.7,
		Brightness = 1.65,
		Ambient = Color3.fromRGB(82, 78, 74),
		OutdoorAmbient = Color3.fromRGB(108, 100, 92),
		ColorShift_Top = Color3.fromRGB(255, 222, 186),
		ShadowSoftness = 0.35,
		Exposure = -0.35,
		AtmoDensity = 0.30,
		AtmoHaze = 1.3,
		AtmoColor = Color3.fromRGB(220, 202, 182),
		CC_Sat = 0.06,
		CC_Contrast = 0.10,
		CC_Tint = Color3.fromRGB(255, 244, 232),
		BloomIntensity = 0.03,
		FillLight = false,
	},
	film_mood = {
		ClockTime = 20.5,
		Brightness = 0.75,
		Ambient = Color3.fromRGB(36, 44, 66),
		OutdoorAmbient = Color3.fromRGB(44, 56, 84),
		ColorShift_Top = Color3.fromRGB(145, 175, 235),
		ShadowSoftness = 0.45,
		Exposure = -0.20,
		AtmoDensity = 0.40,
		AtmoHaze = 2.4,
		AtmoColor = Color3.fromRGB(68, 86, 130),
		CC_Sat = 0.10,
		CC_Contrast = 0.22,
		CC_Tint = Color3.fromRGB(222, 235, 255),
		BloomIntensity = 0.08,
		FillLight = true,
	},
	-- Story mood presets
	day = {
		ClockTime = 14.0,
		Brightness = 3.3,
		Ambient = Color3.fromRGB(108, 115, 128),
		OutdoorAmbient = Color3.fromRGB(125, 135, 150),
		ColorShift_Top = Color3.fromRGB(255, 246, 230),
		ShadowSoftness = 0.3,
		Exposure = 0.1,
		AtmoDensity = 0.26,
		AtmoHaze = 1.0,
		AtmoColor = Color3.fromRGB(210, 226, 248),
		CC_Sat = 0.14,
		CC_Contrast = 0.10,
		CC_Tint = Color3.fromRGB(255, 252, 246),
		BloomIntensity = 0.15,
		FillLight = false,
	},
	golden = {
		ClockTime = 17.4,
		Brightness = 2.9,
		Ambient = Color3.fromRGB(118, 95, 76),
		OutdoorAmbient = Color3.fromRGB(148, 118, 92),
		ColorShift_Top = Color3.fromRGB(255, 210, 155),
		ShadowSoftness = 0.38,
		Exposure = 0.08,
		AtmoDensity = 0.34,
		AtmoHaze = 2.1,
		AtmoColor = Color3.fromRGB(245, 198, 150),
		CC_Sat = 0.12,
		CC_Contrast = 0.12,
		CC_Tint = Color3.fromRGB(255, 238, 218),
		BloomIntensity = 0.22,
		FillLight = false,
	},
	night = {
		ClockTime = 0.5,
		Brightness = 0.35,
		Ambient = Color3.fromRGB(28, 34, 56),
		OutdoorAmbient = Color3.fromRGB(26, 34, 58),
		ColorShift_Top = Color3.fromRGB(90, 120, 185),
		ShadowSoftness = 0.5,
		Exposure = -0.35,
		AtmoDensity = 0.44,
		AtmoHaze = 2.6,
		AtmoColor = Color3.fromRGB(24, 34, 68),
		CC_Sat = 0.14,
		CC_Contrast = 0.20,
		CC_Tint = Color3.fromRGB(205, 220, 255),
		BloomIntensity = 0.16,
		FillLight = true,
	},
	warm_interior = {
		ClockTime = 15.5,
		Brightness = 2.2,
		Ambient = Color3.fromRGB(115, 102, 88),
		OutdoorAmbient = Color3.fromRGB(110, 100, 90),
		ColorShift_Top = Color3.fromRGB(255, 235, 205),
		ShadowSoftness = 0.4,
		Exposure = 0.12,
		AtmoDensity = 0.20,
		AtmoHaze = 0.8,
		AtmoColor = Color3.fromRGB(230, 215, 195),
		CC_Sat = 0.10,
		CC_Contrast = 0.08,
		CC_Tint = Color3.fromRGB(255, 245, 232),
		BloomIntensity = 0.16,
		FillLight = true,
	},
}

Light.PRESETS = PRESETS
Light.needsFillLight = false

function Light.apply(presetName)
	local p = PRESETS[presetName] or PRESETS.natural
	local atmo = Light.cleanPostEffects()

	Lighting.ClockTime = p.ClockTime
	Lighting.Brightness = p.Brightness
	Lighting.Ambient = p.Ambient
	Lighting.OutdoorAmbient = p.OutdoorAmbient
	Lighting.ColorShift_Top = p.ColorShift_Top
	Lighting.ShadowSoftness = p.ShadowSoftness
	Lighting.ExposureCompensation = p.Exposure
	Lighting.GlobalShadows = true

	atmo.Density = p.AtmoDensity
	atmo.Haze = p.AtmoHaze
	atmo.Color = p.AtmoColor
	atmo.Offset = 0.25

	local cc = ensureEffect("ColorCorrectionEffect", "ITT_CC")
	cc.Enabled = true
	cc.Saturation = p.CC_Sat
	cc.Contrast = p.CC_Contrast
	cc.TintColor = p.CC_Tint

	local bloom = ensureEffect("BloomEffect", "ITT_Bloom")
	bloom.Enabled = true
	bloom.Intensity = p.BloomIntensity
	bloom.Size = 20
	bloom.Threshold = 1.6

	local rays = ensureEffect("SunRaysEffect", "ITT_SunRays")
	rays.Enabled = true
	rays.Intensity = 0.08
	rays.Spread = 0.65

	-- Ensure lush volumetric Clouds under Terrain for modern Roblox game sky
	local terrain = workspace:FindFirstChildOfClass("Terrain")
	if terrain then
		local clouds = terrain:FindFirstChild("ITT_Clouds")
		if not clouds then
			clouds = Instance.new("Clouds")
			clouds.Name = "ITT_Clouds"
			clouds.Parent = terrain
		end
		clouds.Enabled = true
		clouds.Cover = 0.56
		clouds.Density = 0.65
		clouds.Color = (presetName == "night" or presetName == "film_mood") and Color3.fromRGB(85, 102, 145) or Color3.fromRGB(255, 255, 255)
	end

	Light.needsFillLight = p.FillLight == true
	return presetName
end

function Light.updateCameraFill(camPos, lookAt)
	local fx = _G.ITT.Core.getEffectsFolder()
	local part = fx:FindFirstChild("ITT_CamFill")
	if not Light.needsFillLight then
		if part then
			part:Destroy()
		end
		return
	end
	if not part then
		part = Instance.new("Part")
		part.Name = "ITT_CamFill"
		part.Size = Vector3.new(0.4, 0.4, 0.4)
		part.Transparency = 1
		part.CanCollide = false
		part.Anchored = true
		local pl = Instance.new("PointLight")
		pl.Name = "Fill"
		pl.Shadows = false
		pl.Range = 20
		pl.Brightness = 0.55
		pl.Color = Color3.fromRGB(235, 242, 255)
		pl.Parent = part
		part.Parent = fx
	end
	local dir = (lookAt - camPos)
	local unit = dir.Magnitude > 0.01 and dir.Unit or Vector3.new(0, 0, -1)
	part.Position = camPos + unit * 3.5
end

return "Light loaded"
