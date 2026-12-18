-- Episode 1 ("Con so tren dau") deterministic story props & camera-facing floating money tags
if type(_G.ITT) ~= "table" then
	_G.ITT = {}
end

local Ep01 = {}
_G.ITT.Ep01 = Ep01

local function getTagPart(cid)
	local fx = _G.ITT.Core.getEffectsFolder()
	local name = "MoneyTag_" .. cid
	local p = fx:FindFirstChild(name)
	if not p then
		p = Instance.new("Part")
		p.Name = name
		p.Anchored = true
		p.CanCollide = false
		p.Material = Enum.Material.SmoothPlastic
		p.Color = Color3.fromRGB(20, 22, 28)
		p.Size = Vector3.new(3.8, 1.05, 0.12)
		p.Parent = fx

		local sg = Instance.new("SurfaceGui")
		sg.Name = "TagGui"
		sg.Face = Enum.NormalId.Front
		sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		sg.PixelsPerStud = 48
		sg.LightInfluence = 0
		sg.Parent = p

		local bg = Instance.new("Frame")
		bg.Name = "Pill"
		bg.Size = UDim2.fromScale(1, 1)
		bg.BackgroundColor3 = Color3.fromRGB(16, 18, 24)
		bg.BorderSizePixel = 0
		bg.Parent = sg

		local stroke = Instance.new("UIStroke")
		stroke.Name = "Border"
		stroke.Thickness = 4
		stroke.Color = Color3.fromRGB(255, 215, 70)
		stroke.Parent = bg

		local lbl = Instance.new("TextLabel")
		lbl.Name = "Val"
		lbl.BackgroundTransparency = 1
		lbl.Size = UDim2.fromScale(0.94, 0.88)
		lbl.Position = UDim2.fromScale(0.03, 0.06)
		lbl.Font = Enum.Font.GothamBlack
		lbl.TextScaled = true
		lbl.Text = ""
		lbl.TextColor3 = Color3.new(1, 1, 1)
		lbl.Parent = bg
	end
	return p
end

local function setTagAppearance(p, text, textColor, borderColor, width, height)
	p.Size = Vector3.new(width or 3.8, height or 1.05, 0.12)
	local sg = p:FindFirstChild("TagGui")
	local pill = sg and sg:FindFirstChild("Pill")
	if pill then
		local lbl = pill:FindFirstChild("Val")
		if lbl and lbl.Text ~= text then
			lbl.Text = text
		end
		if lbl then
			lbl.TextColor3 = textColor
		end
		local st = pill:FindFirstChild("Border")
		if st then
			st.Color = borderColor
		end
	end
end

local function ensureProp(name, size, color, mat)
	local fx = _G.ITT.Core.getEffectsFolder()
	local p = fx:FindFirstChild(name)
	if not p then
		p = Instance.new("Part")
		p.Name = name
		p.Anchored = true
		p.CanCollide = false
		p.Size = size
		p.Color = color
		p.Material = mat or Enum.Material.SmoothPlastic
		p.Parent = fx
	end
	return p
end

local function ensureDishPile(fx)
	local m = fx:FindFirstChild("DishPile")
	if m then
		return m
	end
	m = Instance.new("Folder")
	m.Name = "DishPile"
	m.Parent = fx
	-- Table + towering stack of 14 plates + soap bubbles
	_G.ITT.Core.makePart({
		Name = "DishTable",
		Size = Vector3.new(3.4, 2.6, 2.4),
		Position = Vector3.new(-11.0, 1.8, -6.5),
		Color = Color3.fromRGB(145, 102, 66),
		Material = Enum.Material.WoodPlanks,
		Parent = m,
	})
	for i = 1, 14 do
		local wobble = ((i % 3) - 1) * 0.12
		_G.ITT.Core.makePart({
			Name = "Plate_" .. i,
			Size = Vector3.new(1.8, 0.24, 1.8),
			Position = Vector3.new(-11.0 + wobble, 3.2 + i * 0.28, -6.5),
			Color = Color3.fromRGB(242, 244, 248),
			Material = Enum.Material.SmoothPlastic,
			Parent = m,
		})
	end
	for b = 1, 6 do
		local bub = _G.ITT.Core.makePart({
			Name = "Bubble_" .. b,
			Size = Vector3.new(0.45, 0.45, 0.45),
			Position = Vector3.new(-11.0, 4.0, -6.5),
			Color = Color3.fromRGB(165, 225, 255),
			Material = Enum.Material.Neon,
			Parent = m,
		})
		bub.Shape = Enum.PartType.Ball
	end
	return m
end

local function ensureGoldBurst(fx)
	local f = fx:FindFirstChild("GoldBurst")
	if f then
		return f
	end
	f = Instance.new("Folder")
	f.Name = "GoldBurst"
	f.Parent = fx
	for i = 1, 18 do
		local cube = Instance.new("Part")
		cube.Name = "Spark_" .. i
		cube.Anchored = true
		cube.CanCollide = false
		cube.Material = Enum.Material.Neon
		cube.Color = (i % 2 == 0) and Color3.fromRGB(255, 218, 68) or Color3.fromRGB(255, 246, 175)
		cube.Size = Vector3.new(0.45, 0.45, 0.45)
		cube.Position = Vector3.new(0, -400, 0)
		cube.Parent = f
	end
	return f
end

local TAG_INFO = {
	hung = { "+800 TRIỆU", Color3.fromRGB(120, 240, 150), Color3.fromRGB(70, 185, 105) },
	grandma = { "+350 TRIỆU", Color3.fromRGB(120, 240, 150), Color3.fromRGB(70, 185, 105) },
	local1 = { "+1,2 TỶ", Color3.fromRGB(230, 245, 255), Color3.fromRGB(120, 180, 230) },
	local2 = { "+950 TRIỆU", Color3.fromRGB(230, 245, 255), Color3.fromRGB(120, 180, 230) },
	local3 = { "+2,4 TỶ", Color3.fromRGB(255, 232, 120), Color3.fromRGB(220, 175, 55) },
	local4 = { "+600 TRIỆU", Color3.fromRGB(230, 245, 255), Color3.fromRGB(120, 180, 230) },
}

function Ep01.storyHook(t)
	local refs = _G.ITT.Places.refs or {}
	local fx = _G.ITT.Core.getEffectsFolder()
	local models = _G.ITT.Cast.models or {}
	local cfg = (_G.ITT.Scene.plan and _G.ITT.Scene.plan.ep01_times) or {}

	local tShutterStart = cfg.shutterStart or 19.6
	local tShutterEnd = cfg.shutterEnd or 22.8
	local tSoldStart = cfg.soldStart or 23.3
	local tSoldEnd = cfg.soldEnd or 26.7
	local tBreadStart = cfg.breadStart or 26.7
	local tBreadEnd = cfg.breadEnd or 31.9
	local tBracelet = cfg.bracelet or 31.9
	local tDishStart = cfg.dishStart or 36.6
	local tDishEnd = cfg.dishEnd or 42.7
	local tLottoStart = cfg.lottoStart or 42.7
	local tLottoEnd = cfg.lottoEnd or 48.3
	local tBagStart = cfg.bagStart or 48.3
	local tBagEnd = cfg.bagEnd or 54.2
	local tMidnight = cfg.midnight or 65.4
	local tFlip = cfg.flip or 80.7
	local tNamMockStart = cfg.namMockStart or 54.2
	local tNamMockEnd = cfg.namMockEnd or 59.4
	local tCoffeeDrop = cfg.coffeeDrop or 96.6

	-- 1. Cafe Shutter slams down
	if refs.cafeShutter then
		if t >= tShutterStart and t <= tShutterEnd then
			local u = math.clamp((t - tShutterStart) / 0.25, 0, 1)
			refs.cafeShutter.Position = Vector3.new(0, 10.5 - u * 6.7, -11.6)
		else
			refs.cafeShutter.Position = Vector3.new(0, -400, 0)
		end
	end

	-- 2. Bakery "SOLD OUT!" / "HET HANG!" sign pops up cleanly above hero's pill
	if refs.soldOutSign then
		if t >= tSoldStart and t <= tSoldEnd then
			refs.soldOutSign.Position = Vector3.new(-24, 8.6, -11.5)
		else
			refs.soldOutSign.Position = Vector3.new(0, -400, 0)
		end
	end

	-- 3. VIP Carpet visible only for Rich Guy scenes (never under Max during shutter slam!)
	if refs.vipCarpet then
		if (t >= (cfg.namStart or 8.5) and t < (cfg.namEnd or 18.4)) or (t >= tNamMockStart and t <= tNamMockEnd) then
			refs.vipCarpet.Position = Vector3.new(0, 0.54, -9.2)
		else
			refs.vipCarpet.Position = Vector3.new(0, -400, 0)
		end
	end

	-- 4. Town Clock Tower text ("14:30" daytime -> "12:00" midnight climax)
	if refs.clockFace then
		local sg = refs.clockFace:FindFirstChild("SignGui")
		local lbl = sg and sg:FindFirstChild("Label")
		if lbl then
			if t >= tMidnight then
				lbl.Text = "12:00"
				lbl.TextColor3 = t >= tFlip and Color3.fromRGB(220, 155, 20) or Color3.fromRGB(205, 32, 32)
			else
				lbl.Text = "14:30"
				lbl.TextColor3 = Color3.fromRGB(28, 28, 34)
			end
		end
	end

	-- 5. Warm baguette loaf on bakery doorstep
	local bread = ensureProp("HeroBread", Vector3.new(1.8, 0.65, 0.75), Color3.fromRGB(218, 154, 72), Enum.Material.Sand)
	if t >= tBreadStart and t <= tBreadEnd then
		bread.CFrame = CFrame.new(-23.2, 0.95, -9.5) * CFrame.Angles(0, math.rad(22), 0)
	else
		bread.Position = Vector3.new(0, -400, 0)
	end

	-- 6. Grandpa's Golden Brass Bracelet on hero's right wrist
	local bracelet = ensureProp("HeroBracelet", Vector3.new(1.06, 0.16, 1.06), Color3.fromRGB(245, 192, 62), Enum.Material.Neon)
	local hero = models.hero
	if hero and t >= tBracelet then
		local rArm = hero:FindFirstChild("Right Arm")
		if rArm then
			bracelet.CFrame = rArm.CFrame * CFrame.new(0, -0.72, 0)
		end
	else
		bracelet.Position = Vector3.new(0, -400, 0)
	end

	-- 7. Towering Dish Pile + Soap Bubbles
	local dishes = ensureDishPile(fx)
	local showDishes = (t >= tDishStart and t <= tDishEnd)
	for _, child in ipairs(dishes:GetChildren()) do
		if child:IsA("BasePart") then
			if showDishes then
				if child.Name:sub(1, 7) == "Bubble_" then
					local bi = tonumber(child.Name:sub(8)) or 1
					local ph = (t * 1.4 + bi * 0.45) % 1.0
					child.Position = Vector3.new(-11.0 + math.sin(bi * 2.1 + t * 3) * 0.9, 3.6 + ph * 4.2, -6.5 + math.cos(bi * 1.7) * 0.7)
				else
					if child.Name == "DishTable" then
						child.Position = Vector3.new(-11.0, 1.8, -6.5)
					else
						local pi = tonumber(child.Name:sub(7)) or 1
						local wobble = ((pi % 3) - 1) * 0.12
						child.Position = Vector3.new(-11.0 + wobble, 3.2 + pi * 0.28, -6.5)
					end
				end
			else
				child.Position = Vector3.new(0, -400, 0)
			end
		end
	end

	-- 8. Lottery Ticket in hero's right hand
	local ticket = ensureProp("LottoTicket", Vector3.new(0.95, 0.08, 1.45), Color3.fromRGB(255, 226, 78), Enum.Material.SmoothPlastic)
	if hero and t >= tLottoStart and t <= tLottoEnd then
		local rArm = hero:FindFirstChild("Right Arm")
		if rArm then
			ticket.CFrame = rArm.CFrame * CFrame.new(0, -1.1, -0.25) * CFrame.Angles(math.rad(-75), 0, 0)
		end
	else
		ticket.Position = Vector3.new(0, -400, 0)
	end

	-- 9. Grandma's Grocery Bag in hero's hand
	local bag = ensureProp("GrandmaBag", Vector3.new(1.1, 1.35, 0.75), Color3.fromRGB(168, 126, 78), Enum.Material.Fabric)
	if hero and t >= tBagStart and t <= tBagEnd then
		local rArm = hero:FindFirstChild("Right Arm")
		if rArm then
			bag.CFrame = rArm.CFrame * CFrame.new(0, -1.45, 0)
		end
	else
		bag.Position = Vector3.new(0, -400, 0)
	end

	-- 10. Rich Guy's Coffee Cup (held in Left Arm so Right Arm can wave/point without blocking face!) + Spill on floor when shocked
	local cup = ensureProp("NamCup", Vector3.new(0.55, 0.85, 0.55), Color3.fromRGB(245, 245, 245), Enum.Material.SmoothPlastic)
	local spill = ensureProp("NamSpill", Vector3.new(2.2, 0.06, 2.0), Color3.fromRGB(78, 46, 24), Enum.Material.SmoothPlastic)
	local nam = models.nam
	local namHrp = nam and nam:FindFirstChild("HumanoidRootPart")
	local namVisible = namHrp and namHrp.Position.Y > -50
	if namVisible and ((t >= (cfg.namStart or 8.7) and t <= (cfg.namEnd or 18.4)) or (t >= tNamMockStart and t <= tNamMockEnd) or (t >= tCoffeeDrop - 1.2 and t < tCoffeeDrop)) then
		local lArm = nam:FindFirstChild("Left Arm") or nam:FindFirstChild("Right Arm")
		if lArm then
			cup.CFrame = lArm.CFrame * CFrame.new(0, -1.05, -0.15)
		end
		spill.Position = Vector3.new(0, -400, 0)
	elseif namVisible and t >= tCoffeeDrop then
		local base = Vector3.new(namHrp.Position.X - 0.8, 0.5, namHrp.Position.Z + 1.2)
		local u = math.clamp((t - tCoffeeDrop) / 0.35, 0, 1)
		cup.CFrame = CFrame.new(base.X, base.Y + (1 - u) * 2.5 + 0.3, base.Z) * CFrame.Angles(math.rad(u * 85), 0, math.rad(u * 35))
		if u >= 0.9 then
			spill.Position = Vector3.new(base.X, base.Y + 0.04, base.Z)
		else
			spill.Position = Vector3.new(0, -400, 0)
		end
	else
		cup.Position = Vector3.new(0, -400, 0)
		spill.Position = Vector3.new(0, -400, 0)
	end

	-- 11. Golden Neon Cube Burst right on the -1B -> +1B flip
	local burst = ensureGoldBurst(fx)
	local heroHead = hero and hero:FindFirstChild("Head")
	if heroHead and t >= tFlip and t <= tFlip + 1.9 then
		local u = (t - tFlip) / 1.9
		local origin = heroHead.Position + Vector3.new(0, 2.3, 0)
		for i, cube in ipairs(burst:GetChildren()) do
			local ang = (i / 18) * math.pi * 2
			local elev = ((i % 5) - 2) * 0.35
			local rad = 0.6 + u * 8.5
			local sz = math.max(0.05, (1 - u) * 0.55)
			cube.Size = Vector3.new(sz, sz, sz)
			cube.CFrame = CFrame.new(origin + Vector3.new(math.cos(ang) * rad, elev * rad + u * 1.5, math.sin(ang) * rad)) * CFrame.Angles(u * 5, i, u * 3)
		end
	else
		for _, cube in ipairs(burst:GetChildren()) do
			cube.Position = Vector3.new(0, -400, 0)
		end
	end
end

function Ep01.afterCameraHook(t, camPos, camLook)
	local models = _G.ITT.Cast.models or {}
	for cid, model in pairs(models) do
		local head = model:FindFirstChild("Head")
		local tag = getTagPart(cid)
		if not head or head.Position.Y < -50 then
			tag.Position = Vector3.new(0, -400, 0)
		else
			local jitter = Vector3.new(0, 0, 0)
			if cid == "hero" then
				if t < 40.3 then
					setTagAppearance(tag, "-500 TRIỆU", Color3.fromRGB(255, 72, 72), Color3.fromRGB(220, 42, 42), 3.1, 0.86)
				elseif t < 46.2 then
					setTagAppearance(tag, "-600 TRIỆU", Color3.fromRGB(255, 62, 62), Color3.fromRGB(220, 35, 35), 3.1, 0.86)
				elseif t < 52.3 then
					setTagAppearance(tag, "-700 TRIỆU", Color3.fromRGB(255, 52, 52), Color3.fromRGB(225, 30, 30), 3.1, 0.86)
				elseif t < 71.2 then
					setTagAppearance(tag, "-900 TRIỆU", Color3.fromRGB(255, 42, 42), Color3.fromRGB(235, 24, 24), 3.2, 0.88)
				elseif t < 80.75 then
					setTagAppearance(tag, "-1 TỶ", Color3.fromRGB(255, 32, 32), Color3.fromRGB(255, 48, 48), 3.3, 0.96)
					if t >= 78.8 then
						jitter = Vector3.new(math.sin(t * 75) * 0.22, math.cos(t * 90) * 0.12, 0)
					end
				else
					setTagAppearance(tag, "+1 TỶ", Color3.fromRGB(255, 224, 64), Color3.fromRGB(255, 210, 42), 3.6, 1.06)
				end
			elseif cid == "nam" then
				if t < 98.4 then
					setTagAppearance(tag, "+10 TỶ", Color3.fromRGB(255, 222, 64), Color3.fromRGB(255, 198, 40), 3.4, 0.96)
				else
					setTagAppearance(tag, "+100 NGHÌN", Color3.fromRGB(175, 180, 190), Color3.fromRGB(105, 110, 120), 2.8, 0.76)
				end
			else
				local info = TAG_INFO[cid]
				if info then
					setTagAppearance(tag, info[1], info[2], info[3], 2.7, 0.78)
				end
			end

			local tagPos = head.Position + Vector3.new(0, 1.75, 0) + jitter
			-- Orient Front face (-Z) towards camera!
			tag.CFrame = CFrame.lookAt(tagPos, camPos)
		end
	end
end

-- Register hooks onto Scene
_G.ITT.Scene.storyHook = Ep01.storyHook
_G.ITT.Scene.afterCameraHook = Ep01.afterCameraHook

return "Ep01 hook loaded"
