-- Pure frame(t) scene engine reading resolved plan JSON, supporting dynamic moods & story hooks
if type(_G.ITT) ~= "table" then
	_G.ITT = {}
end

local Scene = {}
_G.ITT.Scene = Scene

Scene.plan = nil
Scene.storyHook = nil
Scene.afterCameraHook = nil
Scene.currentMood = nil

local function getAnchor(name)
	local a = _G.ITT.Places.anchors[name]
	if a then
		return a.pos, a.yaw or 0
	end
	return Vector3.new(0, 0.5, 0), 180
end

function Scene.loadPlan(jsonStr)
	local plan = _G.ITT.Core.decodeJSON(jsonStr)
	Scene.plan = plan
	Scene.currentMood = nil

	local placeName = (plan.places and plan.places[1] and plan.places[1].kind) or "ep01_world"
	if placeName == "pro_world" and _G.ITT.ProWorld then
		_G.ITT.ProWorld.build()
	elseif placeName == "ep01_world" or placeName == "sample_corner" then
		_G.ITT.Places.buildEp01World()
	end

	-- Switch hook mode cleanly if English Pro plan requests it
	if plan.hook == "ep01_en" and _G.ITT.Ep01En then
		Scene.storyHook = _G.ITT.Ep01 and _G.ITT.Ep01.storyHook or nil
		Scene.afterCameraHook = _G.ITT.Ep01En.afterCameraHook
	elseif _G.ITT.Ep01 then
		Scene.storyHook = _G.ITT.Ep01.storyHook
		Scene.afterCameraHook = _G.ITT.Ep01.afterCameraHook
	end

	local mood = (plan.places and plan.places[1] and plan.places[1].mood) or "natural"
	_G.ITT.Light.apply(mood)
	Scene.currentMood = mood

	_G.ITT.Cast.clearAll()
	_G.ITT.Core.clearFolder(workspace, "ITT_Effects")
	_G.ITT.Cast.preloadFaces()
	for _, cspec in ipairs(plan.cast or {}) do
		_G.ITT.Cast.buildCharacter(cspec)
	end
	return "Plan loaded: " .. tostring(#(plan.cast or {})) .. " chars, " .. tostring(#(plan.shots or {})) .. " shots"
end

local function evalCharacter(cid, model, beats, t)
	local pos, yaw = getAnchor("cafe_front")
	local animName = "idle"
	local animTime = t
	local poseName = "none"
	local faceName = model:GetAttribute("DefaultFace") or "neutral"
	local lookYaw, lookPitch = 0, 0
	local talking = false
	local vanishAt = nil
	local hidden = false

	for _, b in ipairs(beats or {}) do
		local bt = b.t or b.from or 0
		if t >= bt then
			if b.hidden ~= nil then
				hidden = b.hidden
			end
			if b.anchor then
				pos, yaw = getAnchor(b.anchor)
				-- Reset look/pose when changing anchors cleanly
				lookYaw, lookPitch = 0, 0
			elseif b.pos then
				pos = Vector3.new(b.pos[1], b.pos[2], b.pos[3])
			end
			if b.yaw ~= nil then
				yaw = b.yaw
			end
			if b.walkTo and b.from and b.to then
				local pStart = b.fromAnchor and select(1, getAnchor(b.fromAnchor)) or pos
				local pEnd = type(b.walkTo) == "string" and select(1, getAnchor(b.walkTo)) or Vector3.new(b.walkTo[1], b.walkTo[2], b.walkTo[3])
				local dur = math.max(0.05, b.to - b.from)
				local u = math.clamp((t - b.from) / dur, 0, 1)
				pos = pStart:Lerp(pEnd, u)
				local delta = pEnd - pStart
				if delta.Magnitude > 0.05 then
					yaw = math.deg(math.atan2(-delta.X, -delta.Z))
				end
				if t < b.to then
					animName = "walk"
					local speed = delta.Magnitude / dur
					animTime = (t - b.from) * (speed / 14.5)
				else
					animName = "idle"
				end
			end
			if b.anim then
				if not b["until"] or t <= b["until"] then
					animName = b.anim
					animTime = t - bt
				end
			end
			if b.pose then
				if not b["until"] or t <= b["until"] then
					poseName = b.pose
				else
					poseName = "none"
				end
			end
			if b.face then
				faceName = b.face
			end
			if b.talking ~= nil then
				talking = b.talking and (not b["until"] or t <= b["until"])
			end
			if b.lookYaw ~= nil then
				lookYaw = b.lookYaw
			end
			if b.lookPitch ~= nil then
				lookPitch = b.lookPitch
			end
			if b.vanishAt then
				vanishAt = b.vanishAt
			end
		end
	end

	if hidden then
		model:PivotTo(CFrame.new(0, -400, 0))
		return
	end

	-- Talking lip sync (~0.12s mouth cycle) only on calm faces, never on shouts/shocks
	if talking and (faceName == "neutral" or faceName == "smile") then
		local cycle = { "talk_a", "talk_b", "talk_c", "talk_b" }
		faceName = cycle[(math.floor(t / 0.12) % 4) + 1]
	elseif faceName == "neutral" and (t % 3.6) > 3.45 then
		faceName = "blink"
	end

	local vanished = _G.ITT.Anim.applyVanish(model, t, vanishAt)
	if not vanished then
		local gy = _G.ITT.Core.groundY(pos.X, pos.Z)
		model:PivotTo(CFrame.new(pos.X, gy + 3.0, pos.Z) * CFrame.Angles(0, math.rad(yaw), 0))
		_G.ITT.Anim.step(model, animName, animTime, poseName, lookYaw, lookPitch)
		_G.ITT.Cast.setFace(model, faceName)
	end
end

function Scene.frame(t)
	local plan = Scene.plan
	if not plan then
		return "0,8,14,0,3.5,0"
	end

	-- Dynamic mood switches by time
	if plan.moods and #plan.moods > 0 then
		local wanted = plan.moods[1].mood
		for _, m in ipairs(plan.moods) do
			if t >= (m.t or 0) then
				wanted = m.mood
			end
		end
		if wanted and wanted ~= Scene.currentMood then
			_G.ITT.Light.apply(wanted)
			Scene.currentMood = wanted
		end
	end

	for cid, model in pairs(_G.ITT.Cast.models) do
		evalCharacter(cid, model, plan.beats and plan.beats[cid], t)
	end

	if type(Scene.storyHook) == "function" then
		Scene.storyHook(t)
	end

	local activeShot = plan.shots and plan.shots[1]
	for _, sh in ipairs(plan.shots or {}) do
		if t >= (sh.from or 0) and t <= (sh.to or 9999) then
			activeShot = sh
			break
		end
	end

	local pos, look, fov = _G.ITT.Cam.evaluateShot(activeShot or {}, t, _G.ITT.Places, _G.ITT.Cast.models)
	local out = _G.ITT.Cam.apply(pos, look, fov)

	if type(Scene.afterCameraHook) == "function" then
		Scene.afterCameraHook(t, pos, look)
	end
	-- Yield 2 render frames so Studio updates all swapped SurfaceGui textures/text before screen_capture
	task.wait(0.05)
	return out
end

return "Scene loaded"
