-- Upgraded Pro Town builder using real Creator Store 3D kits + stylized trees/lamps/benches + bedroom
if type(_G.ITT) ~= "table" then
	_G.ITT = {}
end

local ProWorld = {}
_G.ITT.ProWorld = ProWorld

local function placeKitGrounded(assetId, name, parent, targetX, groundY, targetZ, rotYDeg, scale)
	local m = _G.ITT.Core.loadKit(assetId, "Kit_" .. tostring(assetId))
	m.Name = name
	if scale and math.abs(scale - 1.0) > 0.01 then
		pcall(function()
			m:ScaleTo(scale)
		end)
	end
	m.Parent = parent
	local cf, sz = m:GetBoundingBox()
	-- Compute offset so bottom of bounding box rests exactly at groundY
	local bottomY = cf.Position.Y - sz.Y / 2
	local curPivot = m:GetPivot()
	local offsetToCenter = Vector3.new(targetX - cf.Position.X, groundY - bottomY, targetZ - cf.Position.Z)
	m:PivotTo(CFrame.new(curPivot.Position + offsetToCenter) * (curPivot - curPivot.Position))
	if rotYDeg and math.abs(rotYDeg) > 0.1 then
		local cf2 = m:GetBoundingBox()
		local rotCF = CFrame.new(cf2.Position) * CFrame.Angles(0, math.rad(rotYDeg), 0) * CFrame.new(-cf2.Position)
		m:PivotTo(rotCF * m:GetPivot())
	end
	-- Re-ground cleanly after rotation
	local cf3, sz3 = m:GetBoundingBox()
	local dy = groundY - (cf3.Position.Y - sz3.Y / 2)
	if math.abs(dy) > 0.01 then
		local p3 = m:GetPivot()
		m:PivotTo(CFrame.new(p3.Position + Vector3.new(0, dy, 0)) * (p3 - p3.Position))
	end
	return m, sz3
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
	sg.LightInfluence = 0.05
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

function ProWorld.build()
	local Core = _G.ITT.Core
	local Places = _G.ITT.Places
	local root = Core.clearFolder(workspace, "ITT_World")
	local buildings = Core.getOrCreateFolder(root, "Buildings")
	local props = Core.getOrCreateFolder(root, "Props")
	local ground = Core.getOrCreateFolder(root, "Ground")
	Places.refs = {}

	-- Hide default SpawnLocation & Baseplate clutter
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
	local bp = workspace:FindFirstChild("Baseplate")
	if bp and bp:IsA("BasePart") then
		bp.Color = Color3.fromRGB(96, 152, 74)
		bp.Material = Enum.Material.Grass
	end

	-- ===== LUSH STYLIZED TOWN STREET (Creator Store Buildings + Grass Lawns + Stylized Trees & Lamps) =====
	-- Grass park backdrop & lawns
	Core.makePart({
		Name = "NorthLawn",
		Size = Vector3.new(260, 0.9, 120),
		Position = Vector3.new(0, 0.0, -72),
		Color = Color3.fromRGB(94, 156, 72),
		Material = Enum.Material.Grass,
		Parent = ground,
	})
	Core.makePart({
		Name = "SouthLawn",
		Size = Vector3.new(260, 0.9, 100),
		Position = Vector3.new(0, 0.0, 82),
		Color = Color3.fromRGB(94, 156, 72),
		Material = Enum.Material.Grass,
		Parent = ground,
	})
	-- Clean modern town sidewalks with curb trim
	Core.makePart({
		Name = "SidewalkNorth",
		Size = Vector3.new(200, 1.0, 22),
		Position = Vector3.new(0, 0.0, -9),
		Color = Color3.fromRGB(196, 192, 184),
		Material = Enum.Material.Concrete,
		Parent = ground,
	})
	Core.makePart({
		Name = "CurbNorth",
		Size = Vector3.new(200, 1.06, 0.9),
		Position = Vector3.new(0, 0.02, 2.0),
		Color = Color3.fromRGB(162, 158, 152),
		Material = Enum.Material.Concrete,
		Parent = ground,
	})
	Core.makePart({
		Name = "Road",
		Size = Vector3.new(200, 0.5, 22),
		Position = Vector3.new(0, -0.25, 13.5),
		Color = Color3.fromRGB(58, 60, 68),
		Material = Enum.Material.Asphalt,
		Parent = ground,
	})
	for dx = -72, 72, 10 do
		Core.makePart({
			Name = "LaneDash",
			Size = Vector3.new(4.6, 0.08, 0.45),
			Position = Vector3.new(dx, 0.04, 13.5),
			Color = Color3.fromRGB(246, 206, 68),
			Material = Enum.Material.SmoothPlastic,
			Parent = ground,
		})
	end
	for cz = 4.2, 22.8, 3.0 do
		Core.makePart({
			Name = "CrosswalkStripe",
			Size = Vector3.new(5.6, 0.07, 1.5),
			Position = Vector3.new(19, 0.04, cz),
			Color = Color3.fromRGB(244, 244, 240),
			Material = Enum.Material.SmoothPlastic,
			Parent = ground,
		})
	end
	Core.makePart({
		Name = "SidewalkSouth",
		Size = Vector3.new(200, 1.0, 16),
		Position = Vector3.new(0, 0.0, 32.5),
		Color = Color3.fromRGB(196, 192, 184),
		Material = Enum.Material.Concrete,
		Parent = ground,
	})

	-- REAL CREATOR STORE 3D BUILDINGS (sanitized & grounded!)
	-- Center Bistro Cafe (971210121 - 908 parts detailed brick & blue corner cafe!)
	placeKitGrounded(971210121, "MainCafe", buildings, 0, 0.5, -21, 0, 1.15)
	-- Left Stylized Bakery / Patisserie (74947053884873 - cute croissant bakery facing +Z!)
	placeKitGrounded(74947053884873, "BakeryShop", buildings, -24, 0.5, -21, 180, 1.65)
	-- Right Modern Town Cafe / Lotto Plaza (3518333037 - 1220 parts stone & glass storefront!)
	placeKitGrounded(3518333037, "RightPlaza", buildings, 29, 0.5, -25, 0, 0.50)
	-- Far-Left Sweet Shop (137407103151490) for lush background skyline
	placeKitGrounded(137407103151490, "FarLeftShop", buildings, -48, 0.5, -21, 0, 1.55)
	-- Background Town Houses across street / far right so horizon is full of town life
	placeKitGrounded(971210121, "FarRightBistro", buildings, 56, 0.5, -22, 90, 1.1)

	-- Extract Stylized Street Props (Trees, Modern Street Lamps, Wooden Benches) from 84519876372111
	local propKit = Core.loadKit(84519876372111, "Kit_84519876372111")
	local treeTpl = propKit:FindFirstChild("StreetTree", true)
	local lampTpl = propKit:FindFirstChild("StreetLamp", true)
	local benchTpl = propKit:FindFirstChild("StreetBench", true)

	local function cloneProp(tpl, name, x, y, z, rotY, sc)
		if not tpl then
			return nil
		end
		local c = tpl:Clone()
		c.Name = name
		if sc and c:IsA("Model") then
			pcall(function()
				c:ScaleTo(sc)
			end)
		end
		c.Parent = props
		if c:IsA("Model") then
			local cf, sz = c:GetBoundingBox()
			local dy = y - (cf.Position.Y - sz.Y / 2)
			local piv = c:GetPivot()
			c:PivotTo(CFrame.new(x, piv.Position.Y + dy, z) * CFrame.Angles(0, math.rad(rotY or 0), 0))
		elseif c:IsA("BasePart") then
			c.Position = Vector3.new(x, y + c.Size.Y / 2, z)
			c.Orientation = Vector3.new(0, rotY or 0, 0)
		end
		return c
	end

	-- Lush stylized trees framing the town (carefully placed behind/flanking so they NEVER block cameras!)
	for idx, pt in ipairs({
		{-36, -15, 1.15}, {-13, -24, 1.25}, {13, -24, 1.2}, {44, -18, 1.25},
		{-28, 36, 1.3}, {-6, 38, 1.2}, {26, 37, 1.3}, {48, 35, 1.2},
	}) do
		cloneProp(treeTpl, "Tree_" .. idx, pt[1], 0.5, pt[2], idx * 55, pt[3])
	end

	-- Sleek modern street lamps along the curb (with warm PointLight, Shadows = false)
	for idx, lx in ipairs({ -33, -12, 12, 36 }) do
		local l = cloneProp(lampTpl, "Lamp_" .. idx, lx, 0.5, 1.2, 0, 0.85)
		local glow = Core.makePart({
			Name = "LampGlow_" .. idx,
			Size = Vector3.new(1.0, 1.0, 1.0),
			Position = Vector3.new(lx, 12.0, 1.2),
			Color = Color3.fromRGB(255, 234, 175),
			Material = Enum.Material.Neon,
			Transparency = 0.15,
			CanCollide = false,
			Parent = props,
		})
		glow.Shape = Enum.PartType.Ball
		local pl = Instance.new("PointLight")
		pl.Color = Color3.fromRGB(255, 224, 165)
		pl.Brightness = 1.2
		pl.Range = 28
		pl.Shadows = false
		pl.Parent = glow
	end

	-- Wooden benches on sidewalk
	cloneProp(benchTpl, "Bench_1", -9.5, 0.5, -10.5, 0, 0.9)
	cloneProp(benchTpl, "Bench_2", 12.0, 0.5, -10.5, 0, 0.9)

	-- ===== PLACE 3: HIGH SCHOOL CLASSROOM AT X = -200, Z = 0 =====
	local sx, sy, sz = -200, 0, 0
	Core.makePart({ Name = "School_Floor", Size = Vector3.new(38, 1, 36), Position = Vector3.new(sx, sy, sz + 4), Color = Color3.fromRGB(168, 134, 96), Material = Enum.Material.WoodPlanks, Parent = ground })
	Core.makePart({ Name = "School_BackWall", Size = Vector3.new(32, 14, 1), Position = Vector3.new(sx, sy + 7.5, sz - 10), Color = Color3.fromRGB(234, 228, 214), Material = Enum.Material.Plaster, Parent = buildings })
	Core.makePart({ Name = "School_LeftWall", Size = Vector3.new(1, 14, 26), Position = Vector3.new(sx - 16, sy + 7.5, sz + 2), Color = Color3.fromRGB(224, 218, 204), Material = Enum.Material.Plaster, Parent = buildings })
	Core.makePart({ Name = "School_RightWall", Size = Vector3.new(1, 14, 26), Position = Vector3.new(sx + 16, sy + 7.5, sz + 2), Color = Color3.fromRGB(224, 218, 204), Material = Enum.Material.Plaster, Parent = buildings })
	Core.makePart({ Name = "School_Ceiling", Size = Vector3.new(34, 1, 28), Position = Vector3.new(sx, sy + 14.5, sz + 2), Color = Color3.fromRGB(242, 240, 236), Material = Enum.Material.SmoothPlastic, Parent = buildings })
	-- Chalkboard on back wall (sized cleanly for 9:16 framing)
	Core.makePart({ Name = "ChalkboardFrame", Size = Vector3.new(11.6, 4.8, 0.35), Position = Vector3.new(sx, sy + 7.2, sz - 9.35), Color = Color3.fromRGB(112, 74, 42), Material = Enum.Material.Wood, Parent = props })
	makeSign(props, "Chalkboard", Vector3.new(10.8, 4.0, 0.25), Vector3.new(sx, sy + 7.2, sz - 9.2), Color3.fromRGB(34, 78, 52), "LIFE VALUE = FUTURE", Color3.fromRGB(245, 248, 240))
	-- Classroom sunlit windows on left wall
	for _, wz in ipairs({ -4.5, 2.5 }) do
		Core.makePart({ Name = "SchoolWin_" .. tostring(wz), Size = Vector3.new(0.3, 4.8, 5.2), Position = Vector3.new(sx - 15.35, sy + 7.6, sz + wz), Color = Color3.fromRGB(165, 214, 255), Material = Enum.Material.Neon, Parent = props })
	end
	-- Warm ceiling light panels (gentle fill so faces stay crisp and never wash out)
	for _, lx in ipairs({ -6, 6 }) do
		local cLamp = Core.makePart({ Name = "SchoolLight_" .. tostring(lx), Size = Vector3.new(4.2, 0.3, 1.6), Position = Vector3.new(sx + lx, sy + 13.8, sz - 1.5), Color = Color3.fromRGB(255, 248, 232), Material = Enum.Material.Neon, Parent = props })
		local spl = Instance.new("PointLight")
		spl.Color = Color3.fromRGB(255, 246, 228)
		spl.Brightness = 0.45
		spl.Range = 24
		spl.Shadows = false
		spl.Parent = cLamp
	end
	-- Classroom student desks (flanking desks empty around hero so nobody sits near him)
	for _, dx in ipairs({ -6.5, 6.5 }) do
		Core.makePart({ Name = "SDeskTop_Back", Size = Vector3.new(3.6, 0.32, 2.2), Position = Vector3.new(sx + dx, sy + 3.0, sz - 5.2), Color = Color3.fromRGB(186, 142, 92), Material = Enum.Material.Wood, Parent = props })
		Core.makePart({ Name = "SDeskLegL", Size = Vector3.new(0.25, 2.5, 1.8), Position = Vector3.new(sx + dx - 1.5, sy + 1.75, sz - 5.2), Color = Color3.fromRGB(74, 78, 86), Material = Enum.Material.Metal, Parent = props })
		Core.makePart({ Name = "SDeskLegR", Size = Vector3.new(0.25, 2.5, 1.8), Position = Vector3.new(sx + dx + 1.5, sy + 1.75, sz - 5.2), Color = Color3.fromRGB(74, 78, 86), Material = Enum.Material.Metal, Parent = props })
	end
	Core.makePart({ Name = "SDeskTop_Hero", Size = Vector3.new(3.6, 0.32, 2.0), Position = Vector3.new(sx, sy + 2.8, sz - 6.6), Color = Color3.fromRGB(186, 142, 92), Material = Enum.Material.Wood, Parent = props })
	Core.makePart({ Name = "SDeskLegHL", Size = Vector3.new(0.25, 2.3, 1.6), Position = Vector3.new(sx - 1.5, sy + 1.65, sz - 6.6), Color = Color3.fromRGB(74, 78, 86), Material = Enum.Material.Metal, Parent = props })
	Core.makePart({ Name = "SDeskLegHR", Size = Vector3.new(0.25, 2.3, 1.6), Position = Vector3.new(sx + 1.5, sy + 1.65, sz - 6.6), Color = Color3.fromRGB(74, 78, 86), Material = Enum.Material.Metal, Parent = props })

	-- ===== PLACE 4: TOWN PARK & GRANDPA'S MEMORIAL FOUNTAIN AT X = 0, Z = 135 =====
	local px, py, pz = 0, 0, 135
	Core.makePart({ Name = "Park_Grass", Size = Vector3.new(110, 1.0, 100), Position = Vector3.new(px, py, pz), Color = Color3.fromRGB(92, 158, 70), Material = Enum.Material.Grass, Parent = ground })
	Core.makePart({ Name = "Park_Plaza", Size = Vector3.new(32, 1.06, 30), Position = Vector3.new(px, py + 0.02, pz - 2), Color = Color3.fromRGB(194, 186, 172), Material = Enum.Material.Cobblestone, Parent = ground })
	-- Stone Fountain behind bench
	Core.makePart({ Name = "FountainBase", Size = Vector3.new(11.5, 1.6, 11.5), Position = Vector3.new(px, py + 1.3, pz - 12), Color = Color3.fromRGB(182, 178, 170), Material = Enum.Material.Cobblestone, Parent = props })
	Core.makePart({ Name = "FountainWater", Size = Vector3.new(9.8, 0.5, 9.8), Position = Vector3.new(px, py + 2.0, pz - 12), Color = Color3.fromRGB(78, 188, 245), Material = Enum.Material.Neon, Transparency = 0.2, Parent = props })
	Core.makePart({ Name = "FountainPillar", Size = Vector3.new(2.2, 5.2, 2.2), Position = Vector3.new(px, py + 4.1, pz - 12), Color = Color3.fromRGB(196, 192, 184), Material = Enum.Material.Marble, Parent = props })
	Core.makePart({ Name = "FountainBowl", Size = Vector3.new(5.4, 0.8, 5.4), Position = Vector3.new(px, py + 6.4, pz - 12), Color = Color3.fromRGB(196, 192, 184), Material = Enum.Material.Marble, Parent = props })
	Core.makePart({ Name = "FountainJet", Size = Vector3.new(1.2, 3.2, 1.2), Position = Vector3.new(px, py + 8.0, pz - 12), Color = Color3.fromRGB(145, 224, 255), Material = Enum.Material.Neon, Transparency = 0.25, Parent = props })
	-- Grandpa's Bench & Memorial Plaque
	cloneProp(benchTpl, "GrandpaBench", px, 0.55, pz - 4.0, 0, 1.0)
	Core.makePart({ Name = "PlaquePost", Size = Vector3.new(0.45, 2.6, 0.45), Position = Vector3.new(px - 5.0, py + 1.8, pz - 4.2), Color = Color3.fromRGB(92, 74, 46), Material = Enum.Material.Metal, Parent = props })
	makeSign(props, "GrandpaPlaque", Vector3.new(4.2, 1.4, 0.25), Vector3.new(px - 5.0, py + 3.4, pz - 4.2), Color3.fromRGB(178, 134, 52), "BUILT BY GRANDPA", Color3.fromRGB(42, 26, 10))
	-- Park trees & hedges framing edges + lush backdrop behind fountain (hiding distant Place 1 buildings)
	for idx, pt in ipairs({ {-15, -15, 1.35}, {15, -15, 1.35}, {-19, -3, 1.25}, {19, -3, 1.25}, {-12, -22, 1.4}, {12, -22, 1.4}, {-5.5, -24, 1.55}, {0, -25, 1.6}, {5.5, -24, 1.55} }) do
		cloneProp(treeTpl, "ParkTree_" .. idx, px + pt[1], 0.5, pz + pt[2], idx * 47, pt[3])
	end
	Core.makePart({ Name = "ParkHedge", Size = Vector3.new(38, 4.2, 2.5), Position = Vector3.new(px, py + 2.6, pz - 22.5), Color = Color3.fromRGB(58, 126, 48), Material = Enum.Material.Grass, Parent = props })
	for idx, lx in ipairs({ -12, 12 }) do
		cloneProp(lampTpl, "ParkLamp_" .. idx, px + lx, 0.55, pz - 8.5, 0, 0.85)
	end

	-- ===== PLACE 5: TOWN BANK & VELVET ROPE AT X = 200, Z = 135 =====
	local bkx, bky, bkz = 200, 0, 135
	Core.makePart({ Name = "Bank_Ground", Size = Vector3.new(90, 1.0, 80), Position = Vector3.new(bkx, bky, bkz), Color = Color3.fromRGB(186, 184, 178), Material = Enum.Material.Concrete, Parent = ground })
	Core.makePart({ Name = "Bank_Steps", Size = Vector3.new(30, 0.6, 8), Position = Vector3.new(bkx, bky + 0.5, bkz - 10), Color = Color3.fromRGB(218, 214, 206), Material = Enum.Material.Marble, Parent = buildings })
	Core.makePart({ Name = "Bank_Body", Size = Vector3.new(36, 19, 10), Position = Vector3.new(bkx, bky + 10.0, bkz - 18), Color = Color3.fromRGB(232, 226, 214), Material = Enum.Material.Marble, Parent = buildings })
	Core.makePart({ Name = "Bank_RoofTrim", Size = Vector3.new(38, 2.4, 12), Position = Vector3.new(bkx, bky + 20.2, bkz - 17.5), Color = Color3.fromRGB(198, 190, 176), Material = Enum.Material.Marble, Parent = buildings })
	for idx, cx in ipairs({ -13, -6, 6, 13 }) do
		Core.makePart({ Name = "BankPillar_" .. idx, Size = Vector3.new(2.2, 16.5, 2.2), Position = Vector3.new(bkx + cx, bky + 8.8, bkz - 12.2), Color = Color3.fromRGB(244, 240, 232), Material = Enum.Material.Marble, Parent = buildings })
	end
	Core.makePart({ Name = "Bank_Door", Size = Vector3.new(7.4, 9.2, 0.6), Position = Vector3.new(bkx, bky + 5.1, bkz - 13.0), Color = Color3.fromRGB(64, 44, 28), Material = Enum.Material.Wood, Parent = buildings })
	Core.makePart({ Name = "Bank_DoorGold", Size = Vector3.new(7.8, 9.6, 0.3), Position = Vector3.new(bkx, bky + 5.1, bkz - 13.1), Color = Color3.fromRGB(218, 176, 56), Material = Enum.Material.Metal, Parent = buildings })
	makeSign(buildings, "BankSign", Vector3.new(10.4, 2.1, 0.5), Vector3.new(bkx, bky + 12.2, bkz - 12.6), Color3.fromRGB(28, 42, 68), "TOWN BANK", Color3.fromRGB(255, 218, 82))
	-- Gold stanchions + red velvet rope
	for _, rx in ipairs({ -4.5, 4.5 }) do
		Core.makePart({ Name = "RopePost_" .. tostring(rx), Size = Vector3.new(0.45, 3.2, 0.45), Position = Vector3.new(bkx + rx, bky + 2.1, bkz - 7.5), Color = Color3.fromRGB(235, 192, 54), Material = Enum.Material.Metal, Parent = props })
	end
	Core.makePart({ Name = "VelvetRope", Size = Vector3.new(9.0, 0.28, 0.28), Position = Vector3.new(bkx, bky + 2.8, bkz - 7.5), Color = Color3.fromRGB(192, 24, 38), Material = Enum.Material.Fabric, Parent = props })
	-- Flanking trees & lamps
	for idx, pt in ipairs({ {-22, -12, 1.3}, {22, -12, 1.3}, {-24, -2, 1.2}, {24, -2, 1.2} }) do
		cloneProp(treeTpl, "BankTree_" .. idx, bkx + pt[1], 0.5, bkz + pt[2], idx * 60, pt[3])
	end
	for idx, lx in ipairs({ -15, 15 }) do
		cloneProp(lampTpl, "BankLamp_" .. idx, bkx + lx, 0.5, bkz - 4.0, 0, 0.85)
	end

	propKit:Destroy()

	-- Detailed Creator Store Car parked on the far side of the road
	pcall(function()
		placeKitGrounded(1135529133, "TownCar", props, -18, 0.0, 19.0, 90, 0.85)
	end)

	-- Giant Town Clock Tower rising behind Center Cafe (midnight climax landmark!)
	Core.makePart({
		Name = "ClockTowerBody",
		Size = Vector3.new(11, 42, 11),
		Position = Vector3.new(0, 21.5, -40),
		Color = Color3.fromRGB(168, 156, 140),
		Material = Enum.Material.Cobblestone,
		Parent = buildings,
	})
	Core.makePart({
		Name = "ClockTowerRoof",
		Size = Vector3.new(12.8, 3.6, 12.8),
		Position = Vector3.new(0, 44.0, -40),
		Color = Color3.fromRGB(48, 56, 72),
		Material = Enum.Material.Slate,
		Parent = buildings,
	})
	local clockFace = makeSign(buildings, "ClockFace", Vector3.new(7.4, 7.4, 0.5), Vector3.new(0, 35.5, -34.2), Color3.fromRGB(250, 246, 232), "12:00", Color3.fromRGB(28, 28, 34))
	clockFace.Material = Enum.Material.Neon
	local cfGui = clockFace:FindFirstChild("SignGui")
	if cfGui then
		cfGui.LightInfluence = 0
		local cfLbl = cfGui:FindFirstChild("Label")
		if cfLbl then
			cfLbl.BackgroundTransparency = 0
			cfLbl.BackgroundColor3 = Color3.fromRGB(246, 240, 222)
		end
	end
	local clockMoon = Core.makePart({
		Name = "ClockMoonlight",
		Size = Vector3.new(1, 1, 1),
		Position = Vector3.new(0, 36.5, -24.5),
		Transparency = 1,
		CanCollide = false,
		Parent = props,
	})
	local cml = Instance.new("PointLight")
	cml.Color = Color3.fromRGB(165, 200, 255)
	cml.Brightness = 2.2
	cml.Range = 52
	cml.Shadows = false
	cml.Parent = clockMoon
	Places.refs.clockFace = clockFace

	-- Toggleable story props (shutter, SOLD OUT sign, VIP red carpet)
	local shutter = Core.makePart({
		Name = "CafeShutter",
		Size = Vector3.new(5.2, 7.0, 0.45),
		Position = Vector3.new(0, -400, 0),
		Color = Color3.fromRGB(78, 84, 94),
		Material = Enum.Material.Metal,
		Parent = props,
	})
	Places.refs.cafeShutter = shutter

	local soldOutSign = makeSign(props, "BakerySoldOut", Vector3.new(5.2, 1.8, 0.35), Vector3.new(0, -400, 0), Color3.fromRGB(215, 34, 38), "SOLD OUT!", Color3.new(1, 1, 1))
	Places.refs.soldOutSign = soldOutSign

	local vipCarpet = Core.makePart({
		Name = "VipCarpet",
		Size = Vector3.new(4.6, 0.08, 8.0),
		Position = Vector3.new(0, 0.54, -9.2),
		Color = Color3.fromRGB(186, 28, 38),
		Material = Enum.Material.Fabric,
		Parent = props,
	})
	Places.refs.vipCarpet = vipCarpet

	-- ===== PLACE 2: UPGRADED COZY BEDROOM AT X = 200 =====
	local bx, by, bz = 200, 0, 0
	Core.makePart({ Name = "Bed_Floor", Size = Vector3.new(36, 1, 36), Position = Vector3.new(bx, by, bz + 4), Color = Color3.fromRGB(142, 102, 68), Material = Enum.Material.WoodPlanks, Parent = ground })
	Core.makePart({ Name = "Bed_Rug", Size = Vector3.new(10, 0.08, 8), Position = Vector3.new(bx + 1, by + 0.54, bz - 2), Color = Color3.fromRGB(68, 94, 134), Material = Enum.Material.Fabric, Parent = props })
	Core.makePart({ Name = "Bed_BackWall", Size = Vector3.new(24, 14, 1), Position = Vector3.new(bx, by + 7.5, bz - 9), Color = Color3.fromRGB(228, 218, 202), Material = Enum.Material.Plaster, Parent = buildings })
	Core.makePart({ Name = "Bed_LeftWall", Size = Vector3.new(1, 14, 22), Position = Vector3.new(bx - 12, by + 7.5, bz + 1), Color = Color3.fromRGB(218, 208, 192), Material = Enum.Material.Plaster, Parent = buildings })
	Core.makePart({ Name = "Bed_RightWall", Size = Vector3.new(1, 14, 22), Position = Vector3.new(bx + 12, by + 7.5, bz + 1), Color = Color3.fromRGB(218, 208, 192), Material = Enum.Material.Plaster, Parent = buildings })
	Core.makePart({ Name = "Bed_Ceiling", Size = Vector3.new(26, 1, 24), Position = Vector3.new(bx, by + 14.5, bz + 1), Color = Color3.fromRGB(205, 198, 188), Material = Enum.Material.SmoothPlastic, Parent = buildings })
	Core.makePart({ Name = "Bed_WindowFrame", Size = Vector3.new(7.0, 5.4, 0.4), Position = Vector3.new(bx - 3.6, by + 8.0, bz - 8.35), Color = Color3.fromRGB(78, 54, 36), Material = Enum.Material.Wood, Parent = props })
	Core.makePart({ Name = "Bed_NightPane", Size = Vector3.new(6.2, 4.6, 0.25), Position = Vector3.new(bx - 3.6, by + 8.0, bz - 8.2), Color = Color3.fromRGB(16, 22, 46), Material = Enum.Material.SmoothPlastic, Reflectance = 0.02, Parent = props })
	for idx, pt in ipairs({ {-5.4, 9.2}, {-3.8, 8.6}, {-2.0, 9.4}, {-4.6, 7.0}, {-1.8, 7.2}, {-3.1, 9.6} }) do
		Core.makePart({ Name = "NightStar_" .. idx, Size = Vector3.new(0.26, 0.26, 0.15), Position = Vector3.new(bx + pt[1], by + pt[2], bz - 8.05), Color = Color3.fromRGB(255, 244, 190), Material = Enum.Material.Neon, Parent = props })
	end
	Core.makePart({ Name = "Bed_Frame", Size = Vector3.new(6.2, 1.4, 8.8), Position = Vector3.new(bx - 7.2, by + 1.2, bz - 3.6), Color = Color3.fromRGB(108, 72, 46), Material = Enum.Material.Wood, Parent = props })
	Core.makePart({ Name = "Bed_Blanket", Size = Vector3.new(5.9, 0.9, 6.2), Position = Vector3.new(bx - 7.2, by + 2.2, bz - 2.3), Color = Color3.fromRGB(58, 92, 148), Material = Enum.Material.Fabric, Parent = props })
	Core.makePart({ Name = "Bed_Pillow", Size = Vector3.new(4.2, 0.8, 1.8), Position = Vector3.new(bx - 7.2, by + 2.3, bz - 6.8), Color = Color3.fromRGB(242, 238, 228), Material = Enum.Material.Fabric, Parent = props })
	Core.makePart({ Name = "Desk_Top", Size = Vector3.new(6.8, 0.4, 3.6), Position = Vector3.new(bx + 3.6, by + 3.4, bz - 6.4), Color = Color3.fromRGB(118, 78, 48), Material = Enum.Material.WoodPlanks, Parent = props })
	Core.makePart({ Name = "Desk_LegL", Size = Vector3.new(0.4, 2.9, 3.2), Position = Vector3.new(bx + 0.5, by + 1.95, bz - 6.4), Color = Color3.fromRGB(98, 64, 40), Material = Enum.Material.Wood, Parent = props })
	Core.makePart({ Name = "Desk_LegR", Size = Vector3.new(0.4, 2.9, 3.2), Position = Vector3.new(bx + 6.7, by + 1.95, bz - 6.4), Color = Color3.fromRGB(98, 64, 40), Material = Enum.Material.Wood, Parent = props })
	local lampBulb = Core.makePart({ Name = "DeskLampShade", Size = Vector3.new(1.5, 1.3, 1.5), Position = Vector3.new(bx + 5.8, by + 4.9, bz - 6.8), Color = Color3.fromRGB(255, 214, 138), Material = Enum.Material.Neon, Parent = props })
	local dpl = Instance.new("PointLight")
	dpl.Color = Color3.fromRGB(255, 206, 132)
	dpl.Brightness = 1.4
	dpl.Range = 22
	dpl.Shadows = false
	dpl.Parent = lampBulb
	makeSign(props, "BirthdayCal", Vector3.new(3.8, 2.5, 0.2), Vector3.new(bx + 3.6, by + 8.4, bz - 8.3), Color3.fromRGB(248, 242, 232), "18TH B-DAY", Color3.fromRGB(205, 42, 42))

	Places.anchors = {
		cafe_front = { pos = Vector3.new(0, 0.5, -5.0), yaw = 180 },
		cafe_left = { pos = Vector3.new(-3.8, 0.5, -6.2), yaw = 165 },
		cafe_right = { pos = Vector3.new(3.8, 0.5, -6.2), yaw = -165 },
		cafe_far_left = { pos = Vector3.new(-8.5, 0.5, -5.0), yaw = 145 },
		cafe_far_right = { pos = Vector3.new(8.5, 0.5, -5.0), yaw = -145 },
		bakery_front = { pos = Vector3.new(-24, 0.5, -5.8), yaw = 180 },
		bakery_side = { pos = Vector3.new(-19.5, 0.5, -6.4), yaw = 150 },
		bakery_doorstep = { pos = Vector3.new(-24, 0.5, -10.0), yaw = 180 },
		dishes_spot = { pos = Vector3.new(-14.0, 0.5, -6.2), yaw = 180 },
		lotto_front = { pos = Vector3.new(25, 0.5, -5.8), yaw = 180 },
		crosswalk_start = { pos = Vector3.new(18, 0.5, 2.0), yaw = 180 },
		crosswalk_mid = { pos = Vector3.new(18, 0.0, 12.0), yaw = 180 },
		square_center = { pos = Vector3.new(0, 0.5, -2.5), yaw = 180 },
		square_hung = { pos = Vector3.new(-4.0, 0.5, -3.8), yaw = 145 },
		square_nam = { pos = Vector3.new(4.8, 0.5, -3.8), yaw = -145 },
		crowd_1 = { pos = Vector3.new(-9.0, 0.5, -6.8), yaw = 135 },
		crowd_2 = { pos = Vector3.new(-5.5, 0.5, -8.5), yaw = 160 },
		crowd_3 = { pos = Vector3.new(5.5, 0.5, -8.5), yaw = -160 },
		crowd_4 = { pos = Vector3.new(9.5, 0.5, -6.8), yaw = -135 },
		bedroom_center = { pos = Vector3.new(bx + 1.2, 0.5, bz - 3.2), yaw = 180 },
		bedroom_desk = { pos = Vector3.new(bx + 3.2, 0.5, bz - 3.6), yaw = 180 },
		-- Place 3: High School Classroom
		school_hero = { pos = Vector3.new(sx, 0.5, sz - 3.6), yaw = 180 },
		school_liam = { pos = Vector3.new(sx + 4.8, 0.5, sz + 0.5), yaw = 165 },
		school_c1 = { pos = Vector3.new(sx - 5.5, 0.5, sz + 0.6), yaw = 145 },
		school_c2 = { pos = Vector3.new(sx + 8.4, 0.5, sz - 0.8), yaw = -145 },
		-- Place 4: Town Park & Grandpa's Memorial Fountain
		park_hero = { pos = Vector3.new(px, 0.55, pz - 1.5), yaw = 180 },
		park_stroll1 = { pos = Vector3.new(px - 10.5, 0.55, pz - 5.5), yaw = 135 },
		park_stroll2 = { pos = Vector3.new(px + 10.5, 0.55, pz - 5.5), yaw = -135 },
		-- Place 5: Town Bank & Velvet Rope
		bank_hero = { pos = Vector3.new(bkx - 2.4, 0.5, bkz - 3.6), yaw = 175 },
		bank_guard = { pos = Vector3.new(bkx + 0.4, 0.5, bkz - 6.4), yaw = 180 },
		bank_liam = { pos = Vector3.new(bkx + 3.4, 0.5, bkz - 3.8), yaw = 165 },
		bank_crowd1 = { pos = Vector3.new(bkx - 7.8, 0.5, bkz - 4.5), yaw = 145 },
		bank_crowd2 = { pos = Vector3.new(bkx + 9.2, 0.5, bkz - 4.5), yaw = -145 },
	}
	return "pro_world built"
end

return "ProWorld loaded"
