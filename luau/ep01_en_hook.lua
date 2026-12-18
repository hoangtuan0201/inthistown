-- Upgraded Episode 1 English hook: TeamDeam-style sleek rounded pill counters, glowing Highlight auras, rich particles & English tags
if type(_G.ITT) ~= "table" then
	_G.ITT = {}
end

local Ep01En = {}
_G.ITT.Ep01En = Ep01En

local function getPillTag(cid)
	local fx = _G.ITT.Core.getEffectsFolder()
	local name = "PillTag_" .. cid
	local p = fx:FindFirstChild(name)
	if not p then
		p = Instance.new("Part")
		p.Name = name
		p.Anchored = true
		p.CanCollide = false
		p.Transparency = 1
		p.Size = Vector3.new(3.2, 0.92, 0.1)
		p.Parent = fx

		local sg = Instance.new("SurfaceGui")
		sg.Name = "TagGui"
		sg.Face = Enum.NormalId.Front
		sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		sg.PixelsPerStud = 64
		sg.LightInfluence = 0
		sg.Parent = p

		local bg = Instance.new("Frame")
		bg.Name = "Pill"
		bg.Size = UDim2.fromScale(0.96, 0.90)
		bg.Position = UDim2.fromScale(0.02, 0.05)
		bg.BackgroundColor3 = Color3.fromRGB(250, 252, 255)
		bg.BorderSizePixel = 0
		bg.Parent = sg

		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0.48, 0)
		corner.Parent = bg

		local stroke = Instance.new("UIStroke")
		stroke.Name = "Border"
		stroke.Thickness = 6
		stroke.Color = Color3.fromRGB(64, 148, 255)
		stroke.Parent = bg

		local lbl = Instance.new("TextLabel")
		lbl.Name = "Val"
		lbl.BackgroundTransparency = 1
		lbl.Size = UDim2.fromScale(0.88, 0.82)
		lbl.Position = UDim2.fromScale(0.06, 0.09)
		lbl.Font = Enum.Font.GothamBlack
		lbl.TextScaled = true
		lbl.Text = ""
		lbl.TextColor3 = Color3.fromRGB(24, 96, 215)
		lbl.Parent = bg
	end
	return p
end

local function stylePill(p, text, bgCol, textCol, borderCol, w, h)
	p.Size = Vector3.new(w or 3.2, h or 0.92, 0.1)
	local sg = p:FindFirstChild("TagGui")
	local pill = sg and sg:FindFirstChild("Pill")
	if pill then
		pill.BackgroundColor3 = bgCol
		local lbl = pill:FindFirstChild("Val")
		if lbl then
			if lbl.Text ~= text then
				lbl.Text = text
			end
			lbl.TextColor3 = textCol
		end
		local st = pill:FindFirstChild("Border")
		if st then
			st.Color = borderCol
		end
	end
end

local function setAura(model, enabled, fillCol, outlineCol, fillTrans)
	if not model then
		return
	end
	local hl = model:FindFirstChild("ITT_AuraHL")
	if not enabled then
		if hl then
			hl.Enabled = false
		end
		return
	end
	if not hl then
		hl = Instance.new("Highlight")
		hl.Name = "ITT_AuraHL"
		hl.Parent = model
	end
	hl.Enabled = true
	hl.FillColor = fillCol
	hl.OutlineColor = outlineCol
	hl.FillTransparency = fillTrans or 0.72
	hl.OutlineTransparency = 0
end

local LOCAL_PILLS = {
	hung = { "+$800K", Color3.fromRGB(248, 255, 250), Color3.fromRGB(22, 138, 68), Color3.fromRGB(62, 198, 108) },
	grandma = { "+$350K", Color3.fromRGB(248, 255, 250), Color3.fromRGB(22, 138, 68), Color3.fromRGB(62, 198, 108) },
	guard = { "+$450K", Color3.fromRGB(244, 248, 255), Color3.fromRGB(36, 62, 128), Color3.fromRGB(84, 118, 196) },
	local1 = { "+$1.2M", Color3.fromRGB(248, 252, 255), Color3.fromRGB(26, 106, 214), Color3.fromRGB(76, 158, 255) },
	local2 = { "+$950K", Color3.fromRGB(248, 252, 255), Color3.fromRGB(26, 106, 214), Color3.fromRGB(76, 158, 255) },
	local3 = { "+$2.4M", Color3.fromRGB(255, 252, 238), Color3.fromRGB(186, 128, 14), Color3.fromRGB(242, 188, 46) },
	local4 = { "+$600K", Color3.fromRGB(248, 252, 255), Color3.fromRGB(26, 106, 214), Color3.fromRGB(76, 158, 255) },
}

function Ep01En.afterCameraHook(t, camPos, camLook)
	local plan = _G.ITT.Scene.plan
	local cfg = (plan and plan.ep01_times) or {}
	local t600 = cfg.drop600 or 26.0
	local t700 = cfg.drop700 or 31.0
	local t900 = cfg.drop900 or 37.0
	local t1b = cfg.drop1b or 52.0
	local tFlip = cfg.flip or 59.0
	local tNamDrop = cfg.namDrop or 70.0

	local models = _G.ITT.Cast.models or {}
	for cid, model in pairs(models) do
		local head = model:FindFirstChild("Head")
		local tag = getPillTag(cid)
		if not head or head.Position.Y < -50 then
			tag.Position = Vector3.new(0, -400, 0)
			setAura(model, false)
		else
			local jitter = Vector3.new(0, 0, 0)
			if cid == "hero" then
				if t < t600 then
					stylePill(tag, "-$500M", Color3.fromRGB(255, 240, 240), Color3.fromRGB(215, 24, 34), Color3.fromRGB(235, 52, 58), 3.0, 0.88)
					setAura(model, false)
				elseif t < t700 then
					stylePill(tag, "-$600M", Color3.fromRGB(255, 236, 236), Color3.fromRGB(215, 20, 30), Color3.fromRGB(240, 44, 48), 3.0, 0.88)
					setAura(model, false)
				elseif t < t900 then
					stylePill(tag, "-$700M", Color3.fromRGB(255, 232, 232), Color3.fromRGB(220, 16, 26), Color3.fromRGB(245, 38, 42), 3.0, 0.88)
					setAura(model, false)
				elseif t < t1b then
					stylePill(tag, "-$900M", Color3.fromRGB(255, 228, 228), Color3.fromRGB(220, 12, 22), Color3.fromRGB(248, 32, 36), 3.1, 0.90)
					setAura(model, false)
				elseif t < tFlip then
					stylePill(tag, "-$1B", Color3.fromRGB(48, 12, 16), Color3.fromRGB(255, 52, 58), Color3.fromRGB(255, 42, 48), 3.3, 0.98)
					setAura(model, true, Color3.fromRGB(255, 38, 38), Color3.fromRGB(255, 65, 65), 0.72 + math.sin(t * 14) * 0.12)
					if t >= tFlip - 1.8 then
						jitter = Vector3.new(math.sin(t * 80) * 0.22, math.cos(t * 95) * 0.12, 0)
					end
				else
					stylePill(tag, "+$1B", Color3.fromRGB(255, 248, 212), Color3.fromRGB(192, 126, 0), Color3.fromRGB(255, 204, 28), 3.7, 1.10)
					setAura(model, true, Color3.fromRGB(255, 216, 62), Color3.fromRGB(255, 232, 110), 0.76)
				end
			elseif cid == "nam" then
				if t < tNamDrop then
					stylePill(tag, "+$10B", Color3.fromRGB(255, 248, 212), Color3.fromRGB(192, 126, 0), Color3.fromRGB(255, 204, 28), 3.3, 0.98)
					setAura(model, true, Color3.fromRGB(255, 215, 70), Color3.fromRGB(255, 225, 115), 0.85)
				else
					stylePill(tag, "+$100", Color3.fromRGB(232, 234, 240), Color3.fromRGB(115, 120, 132), Color3.fromRGB(165, 170, 182), 2.5, 0.76)
					setAura(model, false)
				end
			else
				local info = LOCAL_PILLS[cid]
				if info then
					stylePill(tag, info[1], info[2], info[3], info[4], 2.5, 0.78)
				end
				setAura(model, false)
			end

			local tagPos = head.Position + Vector3.new(0, 1.95, 0) + jitter
			tag.CFrame = CFrame.lookAt(tagPos, camPos)
		end
	end
end

return "Ep01En loaded"
