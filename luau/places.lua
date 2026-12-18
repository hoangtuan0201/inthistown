-- Place builders with named anchors, real materials, warm practical lamps, and film-set interiors
if type(_G.ITT) ~= "table" then
	_G.ITT = {}
end

local Places = {}
_G.ITT.Places = Places

Places.anchors = {}
Places.refs = {}

local function addLamp(parent, x, y, z, warm)
	local Core = _G.ITT.Core
	Core.makePart({
		Name = "LampPost",
		Size = Vector3.new(0.45, 11, 0.45),
		Position = Vector3.new(x, y + 5.5, z),
		Color = Color3.fromRGB(48, 52, 58),
		Material = Enum.Material.Metal,
		Parent = parent,
	})
	local globe = Core.makePart({
		Name = "LampGlobe",
		Size = Vector3.new(1.2, 1.2, 1.2),
		Position = Vector3.new(x, y + 11.4, z),
		Color = warm and Color3.fromRGB(255, 224, 155) or Color3.fromRGB(220, 238, 255),
		Material = Enum.Material.Neon,
		Parent = parent,
	})
	local pl = Instance.new("PointLight")
	pl.Color = warm and Color3.fromRGB(255, 212, 145) or Color3.fromRGB(215, 235, 255)
	pl.Brightness = 1.15
	pl.Range = 26
	pl.Shadows = false
	pl.Parent = globe
end

local function makeSign(parent, name, size, pos, bgColor, text, textColor, face)
	local Core = _G.ITT.Core
	local sign = Core.makePart({
		Name = name,
		Size = size,
		Position = pos,
		Color = bgColor,
		Material = Enum.Material.SmoothPlastic,
		Parent = parent,
	})
	local sg = Instance.new("SurfaceGui")
	sg.Name = "SignGui"
	sg.Face = face or Enum.NormalId.Back
	sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	sg.PixelsPerStud = 44
	sg.LightInfluence = 0.1
	sg.Parent = sign
	local lbl = Instance.new("TextLabel")
	lbl.Name = "Label"
	lbl.BackgroundTransparency = 1
	lbl.Size = UDim2.fromScale(1, 1)
	lbl.Font = Enum.Font.GothamBlack
	lbl.TextColor3 = textColor or Color3.new(1, 1, 1)
	lbl.TextScaled = true
	lbl.Text = text
	lbl.Parent = sg
	return sign
end

local function addBuilding(parent, x, y, z, w, h, d, wallColor, material, signText, signColor, tagPrefix)
	local Core = _G.ITT.Core
	Core.makePart({
		Name = (tagPrefix or "B") .. "_Body",
		Size = Vector3.new(w, h, d),
		Position = Vector3.new(x, y + h / 2, z),
		Color = wallColor,
		Material = material or Enum.Material.Brick,
		Parent = parent,
	})
	Core.makePart({
		Name = (tagPrefix or "B") .. "_RoofTrim",
		Size = Vector3.new(w + 0.6, 0.8, d + 0.6),
		Position = Vector3.new(x, y + h + 0.4, z),
		Color = Color3.fromRGB(62, 58, 54),
		Material = Enum.Material.Concrete,
		Parent = parent,
	})
	local frontZ = z + d / 2 + 0.08
	for _, wx in ipairs({ -w * 0.28, w * 0.28 }) do
		Core.makePart({
			Name = "WindowFrame",
			Size = Vector3.new(4.4, 4.4, 0.25),
			Position = Vector3.new(x + wx, y + 4.4, frontZ),
			Color = Color3.fromRGB(54, 46, 42),
			Material = Enum.Material.Wood,
			Parent = parent,
		})
		Core.makePart({
			Name = "WindowGlass",
			Size = Vector3.new(3.8, 3.8, 0.15),
			Position = Vector3.new(x + wx, y + 4.4, frontZ + 0.08),
			Color = Color3.fromRGB(220, 192, 138),
			Material = Enum.Material.SmoothPlastic,
			Reflectance = 0.04,
			Parent = parent,
		})
		Core.makePart({
			Name = "UpperWindow",
			Size = Vector3.new(3.2, 3.4, 0.15),
			Position = Vector3.new(x + wx, y + 11.2, frontZ + 0.05),
			Color = Color3.fromRGB(200, 178, 135),
			Material = Enum.Material.SmoothPlastic,
			Parent = parent,
		})
	end
	local door = Core.makePart({
		Name = (tagPrefix or "B") .. "_Door",
		Size = Vector3.new(3.6, 6.2, 0.35),
		Position = Vector3.new(x, y + 3.1, frontZ + 0.05),
		Color = Color3.fromRGB(92, 60, 38),
		Material = Enum.Material.WoodPlanks,
		Parent = parent,
	})
	Core.makePart({
		Name = "Awning",
		Size = Vector3.new(w - 1.5, 0.5, 3.4),
		CFrame = CFrame.new(x, y + 7.2, frontZ + 1.5) * CFrame.Angles(math.rad(16), 0, 0),
		Color = signColor or Color3.fromRGB(190, 52, 48),
		Material = Enum.Material.Fabric,
		Parent = parent,
	})
	if signText then
		makeSign(parent, (tagPrefix or "B") .. "_Sign", Vector3.new(11, 2.2, 0.4), Vector3.new(x, y + 8.9, frontZ + 0.25), signColor or Color3.fromRGB(45, 52, 68), signText, Color3.new(1, 1, 1))
	end
	return door
end

local function hideSpawnLocation()
	local sp = workspace:FindFirstChild("SpawnLocation")
	if sp and sp:IsA("BasePart") then
		sp.Transparency = 1
		sp.CanCollide = false
		for _, d in ipairs(sp:GetDescendants()) do
			if d:IsA("Decal") or d:IsA("Texture") then
				d.Transparency = 1
			end
		end
	end
end

function Places.buildSampleCorner()
	return Places.buildEp01World()
end

function Places.buildEp01World()
	local Core = _G.ITT.Core
	local root = Core.clearFolder(workspace, "ITT_World")
	local buildings = Core.getOrCreateFolder(root, "Buildings")
	local props = Core.getOrCreateFolder(root, "Props")
	local ground = Core.getOrCreateFolder(root, "Ground")
	Places.refs = {}

	hideSpawnLocation()

	-- ===== PLACE 1: MAIN TOWN STREET + CLOCK TOWER (X around 0) =====
	Core.makePart({
		Name = "SidewalkNorth",
		Size = Vector3.new(140, 1, 18),
		Position = Vector3.new(0, 0.0, -7),
		Color = Color3.fromRGB(168, 160, 148),
		Material = Enum.Material.Cobblestone,
		Parent = ground,
	})
	Core.makePart({
		Name = "Road",
		Size = Vector3.new(140, 0.5, 22),
		Position = Vector3.new(0, -0.25, 13),
		Color = Color3.fromRGB(64, 66, 72),
		Material = Enum.Material.Asphalt,
		Parent = ground,
	})
	for dx = -56, 56, 10 do
		Core.makePart({
			Name = "LaneDash",
			Size = Vector3.new(4.5, 0.08, 0.45),
			Position = Vector3.new(dx, 0.04, 13),
			Color = Color3.fromRGB(238, 198, 62),
			Material = Enum.Material.SmoothPlastic,
			Parent = ground,
		})
	end
	-- Crosswalk near x = +20 for helping grandma cross the street
	for cz = 4, 22, 3.2 do
		Core.makePart({
			Name = "CrosswalkStripe",
			Size = Vector3.new(5.5, 0.07, 1.5),
			Position = Vector3.new(19, 0.04, cz),
			Color = Color3.fromRGB(238, 238, 232),
			Material = Enum.Material.SmoothPlastic,
			Parent = ground,
		})
	end
	Core.makePart({
		Name = "SidewalkSouth",
		Size = Vector3.new(140, 1, 20),
		Position = Vector3.new(0, 0.0, 34),
		Color = Color3.fromRGB(168, 160, 148),
		Material = Enum.Material.Cobblestone,
		Parent = ground,
	})

	-- Three signature shops along the north sidewalk
	local bakeryDoor = addBuilding(buildings, -22, 0.5, -22, 18, 16, 16, Color3.fromRGB(178, 102, 78), Enum.Material.Brick, "BANH MI BAC HUNG", Color3.fromRGB(185, 58, 46), "Bakery")
	local cafeDoor = addBuilding(buildings, 0, 0.5, -22, 20, 18, 16, Color3.fromRGB(218, 196, 158), Enum.Material.Concrete, "CA PHE PHO", Color3.fromRGB(48, 118, 86), "Cafe")
	local lottoDoor = addBuilding(buildings, 22, 0.5, -22, 18, 15, 16, Color3.fromRGB(132, 156, 178), Enum.Material.WoodPlanks, "VE SO 24H", Color3.fromRGB(52, 84, 152), "Lotto")
	Places.refs.bakeryDoor = bakeryDoor
	Places.refs.cafeDoor = cafeDoor
	Places.refs.lottoDoor = lottoDoor

	-- Giant Town Clock Tower rising behind Cafe Pho (landmark visible in wide shots + midnight climax!)
	Core.makePart({
		Name = "ClockTowerBody",
		Size = Vector3.new(10, 36, 10),
		Position = Vector3.new(0, 18.5, -35),
		Color = Color3.fromRGB(152, 138, 122),
		Material = Enum.Material.Cobblestone,
		Parent = buildings,
	})
	Core.makePart({
		Name = "ClockTowerRoof",
		Size = Vector3.new(11.6, 3.2, 11.6),
		Position = Vector3.new(0, 38.0, -35),
		Color = Color3.fromRGB(54, 62, 74),
		Material = Enum.Material.Slate,
		Parent = buildings,
	})
	local clockFace = makeSign(buildings, "ClockFace", Vector3.new(6.8, 6.8, 0.4), Vector3.new(0, 30.5, -29.8), Color3.fromRGB(248, 244, 228), "12:00", Color3.fromRGB(28, 28, 34))
	Places.refs.clockFace = clockFace

	-- Toggleable Cafe Shutter (drops shut when hero walks past)
	local shutter = Core.makePart({
		Name = "CafeShutter",
		Size = Vector3.new(4.2, 6.6, 0.45),
		Position = Vector3.new(0, 3.8, -13.6),
		Color = Color3.fromRGB(82, 86, 94),
		Material = Enum.Material.Metal,
		Parent = props,
	})
	Places.refs.cafeShutter = shutter

	-- Toggleable "HET HANG" red sign on Bakery
	local soldOutSign = makeSign(props, "BakerySoldOut", Vector3.new(4.8, 1.8, 0.35), Vector3.new(-22, 4.6, -13.4), Color3.fromRGB(205, 36, 36), "HET HANG!", Color3.new(1, 1, 1))
	Places.refs.soldOutSign = soldOutSign

	-- VIP Red Carpet in front of Cafe for Anh Nam (+10 TY)
	local vipCarpet = Core.makePart({
		Name = "VipCarpet",
		Size = Vector3.new(4.2, 0.08, 7.5),
		Position = Vector3.new(0, 0.54, -10.2),
		Color = Color3.fromRGB(178, 30, 38),
		Material = Enum.Material.Fabric,
		Parent = props,
	})
	Places.refs.vipCarpet = vipCarpet

	-- Street Lamps (warm glow, clear of main camera corridors)
	addLamp(props, -12, 0.5, 0.8, true)
	addLamp(props, 12, 0.5, 0.8, true)
	addLamp(props, -32, 0.5, 0.8, true)
	addLamp(props, 32, 0.5, 0.8, true)

	-- Cafe outdoor table & bench
	Core.makePart({
		Name = "CafeTableTop",
		Size = Vector3.new(3.2, 0.3, 3.2),
		Position = Vector3.new(6.8, 2.7, -10.8),
		Color = Color3.fromRGB(135, 88, 52),
		Material = Enum.Material.WoodPlanks,
		Parent = props,
	})
	Core.makePart({
		Name = "CafeTableLeg",
		Size = Vector3.new(0.45, 2.2, 0.45),
		Position = Vector3.new(6.8, 1.6, -10.8),
		Color = Color3.fromRGB(48, 48, 52),
		Material = Enum.Material.Metal,
		Parent = props,
	})
	Core.makePart({
		Name = "BenchSeat",
		Size = Vector3.new(5.5, 0.4, 1.8),
		Position = Vector3.new(-7.5, 2.0, -10.8),
		Color = Color3.fromRGB(122, 78, 46),
		Material = Enum.Material.WoodPlanks,
		Parent = props,
	})

	-- Parked glossy town car on far side of road (adds life, far from camera lines)
	local carZ = 18.5
	Core.makePart({
		Name = "CarBody",
		Size = Vector3.new(10.5, 2.2, 4.6),
		Position = Vector3.new(-16, 1.8, carZ),
		Color = Color3.fromRGB(46, 102, 168),
		Material = Enum.Material.SmoothPlastic,
		Reflectance = 0.08,
		Parent = props,
	})
	Core.makePart({
		Name = "CarCabin",
		Size = Vector3.new(5.4, 1.8, 4.2),
		Position = Vector3.new(-15.5, 3.6, carZ),
		Color = Color3.fromRGB(185, 212, 232),
		Material = Enum.Material.Glass,
		Reflectance = 0.05,
		Parent = props,
	})

	-- ===== PLACE 2: HERO'S BEDROOM (Film set with open +Z wall at X = 200) =====
	local bx, by, bz = 200, 0, 0
	-- Floor + apron extending forward so wide shots never see void
	Core.makePart({
		Name = "Bed_Floor",
		Size = Vector3.new(34, 1, 34),
		Position = Vector3.new(bx, by, bz + 4),
		Color = Color3.fromRGB(132, 96, 66),
		Material = Enum.Material.WoodPlanks,
		Parent = ground,
	})
	-- Back wall (-Z), Left wall (-X), Right wall (+X), Ceiling (open +Z for cameras!)
	Core.makePart({
		Name = "Bed_BackWall",
		Size = Vector3.new(22, 14, 1),
		Position = Vector3.new(bx, by + 7.5, bz - 9),
		Color = Color3.fromRGB(218, 206, 188),
		Material = Enum.Material.Plaster,
		Parent = buildings,
	})
	Core.makePart({
		Name = "Bed_LeftWall",
		Size = Vector3.new(1, 14, 20),
		Position = Vector3.new(bx - 11, by + 7.5, bz + 0.5),
		Color = Color3.fromRGB(210, 198, 180),
		Material = Enum.Material.Plaster,
		Parent = buildings,
	})
	Core.makePart({
		Name = "Bed_RightWall",
		Size = Vector3.new(1, 14, 20),
		Position = Vector3.new(bx + 11, by + 7.5, bz + 0.5),
		Color = Color3.fromRGB(210, 198, 180),
		Material = Enum.Material.Plaster,
		Parent = buildings,
	})
	Core.makePart({
		Name = "Bed_Ceiling",
		Size = Vector3.new(24, 1, 22),
		Position = Vector3.new(bx, by + 14.5, bz + 0.5),
		Color = Color3.fromRGB(198, 190, 178),
		Material = Enum.Material.SmoothPlastic,
		Parent = buildings,
	})
	-- Dark night window pane (covers global daytime sky!) + tiny glowing star/city dots
	Core.makePart({
		Name = "Bed_WindowFrame",
		Size = Vector3.new(6.8, 5.2, 0.4),
		Position = Vector3.new(bx - 3.5, by + 8.0, bz - 8.35),
		Color = Color3.fromRGB(78, 54, 36),
		Material = Enum.Material.Wood,
		Parent = props,
	})
	Core.makePart({
		Name = "Bed_NightPane",
		Size = Vector3.new(6.0, 4.4, 0.25),
		Position = Vector3.new(bx - 3.5, by + 8.0, bz - 8.2),
		Color = Color3.fromRGB(18, 24, 48),
		Material = Enum.Material.SmoothPlastic,
		Reflectance = 0.02,
		Parent = props,
	})
	for idx, pt in ipairs({ {-5.2, 9.2}, {-3.8, 8.6}, {-2.0, 9.4}, {-4.4, 7.0}, {-1.8, 7.2} }) do
		Core.makePart({
			Name = "NightStar_" .. idx,
			Size = Vector3.new(0.28, 0.28, 0.15),
			Position = Vector3.new(bx + pt[1], by + pt[2], bz - 8.05),
			Color = Color3.fromRGB(255, 242, 185),
			Material = Enum.Material.Neon,
			Parent = props,
		})
	end
	-- Bed on left side
	Core.makePart({
		Name = "Bed_Frame",
		Size = Vector3.new(6.0, 1.4, 8.8),
		Position = Vector3.new(bx - 6.8, by + 1.2, bz - 3.6),
		Color = Color3.fromRGB(108, 72, 46),
		Material = Enum.Material.Wood,
		Parent = props,
	})
	Core.makePart({
		Name = "Bed_Blanket",
		Size = Vector3.new(5.7, 0.9, 6.2),
		Position = Vector3.new(bx - 6.8, by + 2.2, bz - 2.3),
		Color = Color3.fromRGB(64, 96, 148),
		Material = Enum.Material.Fabric,
		Parent = props,
	})
	Core.makePart({
		Name = "Bed_Pillow",
		Size = Vector3.new(4.2, 0.8, 1.8),
		Position = Vector3.new(bx - 6.8, by + 2.3, bz - 6.8),
		Color = Color3.fromRGB(238, 234, 224),
		Material = Enum.Material.Fabric,
		Parent = props,
	})
	-- Wooden desk + warm desk lamp + calendar "SINH NHAT 18"
	Core.makePart({
		Name = "Desk_Top",
		Size = Vector3.new(6.8, 0.4, 3.6),
		Position = Vector3.new(bx + 3.6, by + 3.4, bz - 6.4),
		Color = Color3.fromRGB(118, 78, 48),
		Material = Enum.Material.WoodPlanks,
		Parent = props,
	})
	Core.makePart({
		Name = "Desk_LegL",
		Size = Vector3.new(0.4, 2.9, 3.2),
		Position = Vector3.new(bx + 0.5, by + 1.95, bz - 6.4),
		Color = Color3.fromRGB(98, 64, 40),
		Material = Enum.Material.Wood,
		Parent = props,
	})
	Core.makePart({
		Name = "Desk_LegR",
		Size = Vector3.new(0.4, 2.9, 3.2),
		Position = Vector3.new(bx + 6.7, by + 1.95, bz - 6.4),
		Color = Color3.fromRGB(98, 64, 40),
		Material = Enum.Material.Wood,
		Parent = props,
	})
	local lampBulb = Core.makePart({
		Name = "DeskLampShade",
		Size = Vector3.new(1.5, 1.3, 1.5),
		Position = Vector3.new(bx + 5.8, by + 4.9, bz - 6.8),
		Color = Color3.fromRGB(255, 214, 138),
		Material = Enum.Material.Neon,
		Parent = props,
	})
	local dpl = Instance.new("PointLight")
	dpl.Color = Color3.fromRGB(255, 206, 132)
	dpl.Brightness = 1.4
	dpl.Range = 22
	dpl.Shadows = false
	dpl.Parent = lampBulb
	makeSign(props, "BirthdayCal", Vector3.new(3.4, 2.4, 0.2), Vector3.new(bx + 3.6, by + 8.4, bz - 8.3), Color3.fromRGB(242, 236, 224), "SINH NHAT 18", Color3.fromRGB(192, 42, 42))

	-- Named anchors across BOTH places (street Y=0.5, bedroom Y=0.5)
	Places.anchors = {
		cafe_front = { pos = Vector3.new(0, 0.5, -5.0), yaw = 180 },
		cafe_left = { pos = Vector3.new(-3.8, 0.5, -6.2), yaw = 165 },
		cafe_right = { pos = Vector3.new(3.8, 0.5, -6.2), yaw = -165 },
		cafe_far_left = { pos = Vector3.new(-8.5, 0.5, -5.0), yaw = 145 },
		cafe_far_right = { pos = Vector3.new(8.5, 0.5, -5.0), yaw = -145 },
		bakery_front = { pos = Vector3.new(-22, 0.5, -5.8), yaw = 180 },
		bakery_side = { pos = Vector3.new(-17.5, 0.5, -6.4), yaw = 150 },
		bakery_doorstep = { pos = Vector3.new(-22, 0.5, -10.0), yaw = 180 },
		dishes_spot = { pos = Vector3.new(-13.5, 0.5, -6.2), yaw = 180 },
		lotto_front = { pos = Vector3.new(22, 0.5, -5.8), yaw = 180 },
		crosswalk_start = { pos = Vector3.new(18, 0.5, 2.0), yaw = 180 },
		crosswalk_mid = { pos = Vector3.new(18, 0.0, 12.0), yaw = 180 },
		square_center = { pos = Vector3.new(0, 0.5, -2.0), yaw = 180 },
		square_hung = { pos = Vector3.new(-4.0, 0.5, -3.5), yaw = 145 },
		square_nam = { pos = Vector3.new(4.8, 0.5, -3.5), yaw = -145 },
		crowd_1 = { pos = Vector3.new(-9.0, 0.5, -6.8), yaw = 135 },
		crowd_2 = { pos = Vector3.new(-5.5, 0.5, -8.5), yaw = 160 },
		crowd_3 = { pos = Vector3.new(5.5, 0.5, -8.5), yaw = -160 },
		crowd_4 = { pos = Vector3.new(9.5, 0.5, -6.8), yaw = -135 },
		bedroom_center = { pos = Vector3.new(bx + 1.2, 0.5, bz - 3.2), yaw = 180 },
		bedroom_desk = { pos = Vector3.new(bx + 3.2, 0.5, bz - 3.6), yaw = 180 },
	}
	return "ep01_world built"
end

return "Places loaded"
