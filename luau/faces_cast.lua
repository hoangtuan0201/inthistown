-- R6 character builder + sharp SurfaceGui face card (classic Weld, never WeldConstraint)
if type(_G.ITT) ~= "table" then
	_G.ITT = {}
end

local Cast = {}
_G.ITT.Cast = Cast

local Players = game:GetService("Players")
local ContentProvider = game:GetService("ContentProvider")

local FACE_ROOT = "rbxasset://textures/itt_faces/"
local FACE_NAMES = {
	"neutral", "talk_a", "talk_b", "talk_c", "blink", "smile", "grin", "laugh",
	"happy", "smug", "side_eye", "bored", "worried", "sad", "cry", "angry",
	"furious", "shocked", "scared", "surprised", "suspicious", "determined",
	"nervous", "sleepy", "evil", "confused", "embarrassed", "love", "dead",
}

Cast.models = {}

function Cast.preloadFaces()
	local assets = {}
	for _, n in ipairs(FACE_NAMES) do
		table.insert(assets, FACE_ROOT .. n .. ".png")
		table.insert(assets, FACE_ROOT .. n .. "_f.png")
	end
	pcall(function()
		ContentProvider:PreloadAsync(assets)
	end)
end

local function attachFaceCard(head, defaultFace, isFemale)
	-- Hide original Roblox face decal
	for _, d in ipairs(head:GetChildren()) do
		if d:IsA("Decal") and d.Name == "face" then
			d.Transparency = 1
		end
	end
	local old = head:FindFirstChild("ITT_FaceCard")
	if old then
		old:Destroy()
	end
	local card = Instance.new("Part")
	card.Name = "ITT_FaceCard"
	card.Size = Vector3.new(1.22, 1.22, 0.05)
	card.Transparency = 1
	card.CanCollide = false
	card.Massless = true
	card.Anchored = false

	-- Classic Weld avoids the green WeldConstraint square in Studio captures
	local w = Instance.new("Weld")
	w.Part0 = head
	w.Part1 = card
	w.C0 = CFrame.new(0, 0, -0.62)
	w.Parent = card
	card.Parent = head

	local sg = Instance.new("SurfaceGui")
	sg.Name = "FaceGui"
	sg.Face = Enum.NormalId.Front
	sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	sg.PixelsPerStud = 400
	sg.LightInfluence = 0.25
	sg.Parent = card

	local im = Instance.new("ImageLabel")
	im.Name = "FaceImage"
	im.BackgroundTransparency = 1
	im.Size = UDim2.fromScale(1, 1)
	local suffix = isFemale and "_f.png" or ".png"
	im.Image = FACE_ROOT .. (defaultFace or "neutral") .. suffix
	im.Parent = sg
	return im
end

local function addSimpleCap(head, color)
	local cap = Instance.new("Part")
	cap.Name = "ITT_Cap"
	cap.Size = Vector3.new(1.38, 0.42, 1.38)
	cap.Color = color
	cap.Material = Enum.Material.Fabric
	cap.CanCollide = false
	cap.Massless = true
	local w1 = Instance.new("Weld")
	w1.Part0 = head
	w1.Part1 = cap
	w1.C0 = CFrame.new(0, 0.56, 0)
	w1.Parent = cap
	cap.Parent = head

	local brim = Instance.new("Part")
	brim.Name = "ITT_CapBrim"
	brim.Size = Vector3.new(1.34, 0.10, 0.72)
	brim.Color = color
	brim.Material = Enum.Material.Fabric
	brim.CanCollide = false
	brim.Massless = true
	local w2 = Instance.new("Weld")
	w2.Part0 = head
	w2.Part1 = brim
	w2.C0 = CFrame.new(0, 0.39, -0.78)
	w2.Parent = brim
	brim.Parent = head
end

local function addSimpleHair(head, color, style)
	local top = Instance.new("Part")
	top.Name = "ITT_HairTop"
	top.Size = Vector3.new(1.36, 0.44, 1.36)
	top.Color = color
	top.Material = Enum.Material.SmoothPlastic
	top.CanCollide = false
	top.Massless = true
	local w = Instance.new("Weld")
	w.Part0 = head
	w.Part1 = top
	w.C0 = CFrame.new(0, 0.54, 0.05)
	w.Parent = top
	top.Parent = head

	if style == "long" then
		local back = Instance.new("Part")
		back.Name = "ITT_HairBack"
		back.Size = Vector3.new(1.38, 1.45, 0.42)
		back.Color = color
		back.Material = Enum.Material.SmoothPlastic
		back.CanCollide = false
		back.Massless = true
		local wb = Instance.new("Weld")
		wb.Part0 = head
		wb.Part1 = back
		wb.C0 = CFrame.new(0, -0.10, 0.58)
		wb.Parent = back
		back.Parent = head
	end
end

local function colorFromSpec(val, fallback)
	if type(val) == "table" and #val >= 3 then
		return Color3.fromRGB(val[1], val[2], val[3])
	end
	return fallback
end

function Cast.buildCharacter(spec)
	local folder = _G.ITT.Core.getCastFolder()
	local old = folder:FindFirstChild(spec.id)
	if old then
		old:Destroy()
	end

	local desc = Instance.new("HumanoidDescription")
	local skin = colorFromSpec(spec.skin, Color3.fromRGB(242, 200, 162))
	local shirtCol = colorFromSpec(spec.shirtColor, Color3.fromRGB(220, 55, 55))
	local pantsCol = colorFromSpec(spec.pantsColor, Color3.fromRGB(44, 56, 82))

	desc.HeadColor = skin
	desc.LeftArmColor = spec.sleeves and shirtCol or skin
	desc.RightArmColor = spec.sleeves and shirtCol or skin
	desc.TorsoColor = shirtCol
	desc.LeftLegColor = pantsCol
	desc.RightLegColor = pantsCol

	if spec.shirtId then
		desc.Shirt = tonumber(spec.shirtId)
	end
	if spec.pantsId then
		desc.Pants = tonumber(spec.pantsId)
	end
	if spec.hairAccessory then
		desc.HairAccessory = tostring(spec.hairAccessory)
	end
	if spec.hatAccessory then
		desc.HatAccessory = tostring(spec.hatAccessory)
	end

	local model = Players:CreateHumanoidModelFromDescription(desc, Enum.HumanoidRigType.R6)
	model.Name = spec.id

	-- Remove Animate script so our deterministic stepper has full control
	local animScript = model:FindFirstChild("Animate")
	if animScript then
		animScript:Destroy()
	end

	local hrp = model:FindFirstChild("HumanoidRootPart")
	if hrp then
		hrp.Anchored = true
		model.PrimaryPart = hrp
	end

	local head = model:FindFirstChild("Head")
	if head then
		attachFaceCard(head, spec.defaultFace or "neutral", spec.female == true)
		if spec.capColor and not spec.hatAccessory then
			addSimpleCap(head, colorFromSpec(spec.capColor, Color3.fromRGB(210, 42, 42)))
		elseif spec.hairColor and not spec.hairAccessory then
			addSimpleHair(head, colorFromSpec(spec.hairColor, Color3.fromRGB(48, 34, 24)), spec.hairStyle or "short")
		end
	end

	-- Optional accessory dye (e.g., silver-white hair for Grandma / Baker)
	if spec.hairDye then
		local dye = colorFromSpec(spec.hairDye, Color3.fromRGB(225, 225, 232))
		for _, acc in ipairs(model:GetChildren()) do
			if acc:IsA("Accessory") then
				for _, d in ipairs(acc:GetDescendants()) do
					if d:IsA("SpecialMesh") then
						d.TextureId = ""
					elseif d:IsA("MeshPart") then
						d.TextureID = ""
						d.Color = dye
					elseif d:IsA("BasePart") then
						d.Color = dye
					end
				end
			end
		end
	end

	model:SetAttribute("Female", spec.female == true)
	model:SetAttribute("DefaultFace", spec.defaultFace or "neutral")
	model.Parent = folder
	Cast.models[spec.id] = model
	return model
end

function Cast.setFace(model, faceName)
	local head = model:FindFirstChild("Head")
	if not head then
		return
	end
	local card = head:FindFirstChild("ITT_FaceCard")
	if not card then
		return
	end
	local sg = card:FindFirstChild("FaceGui")
	local im = sg and sg:FindFirstChild("FaceImage")
	if im then
		local suffix = model:GetAttribute("Female") and "_f.png" or ".png"
		local target = FACE_ROOT .. (faceName or model:GetAttribute("DefaultFace") or "neutral") .. suffix
		if im.Image ~= target then
			im.Image = target
		end
	end
end

function Cast.clearAll()
	_G.ITT.Core.clearFolder(workspace, "ITT_Cast")
	Cast.models = {}
end

return "Cast loaded"
