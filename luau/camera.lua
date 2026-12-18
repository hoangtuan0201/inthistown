-- Camera framing math, angle-blended direction interpolation, and composition measurement
if type(_G.ITT) ~= "table" then
	_G.ITT = {}
end

local Cam = {}
_G.ITT.Cam = Cam

-- Tested player-camera defaults (FOV 55-70, above head height looking down) + accent sizes
local SIZE_SPECS = {
	player = { fov = 62, dist = 12.5, height = 8.2, lookY = 3.6 },
	wide = { fov = 56, dist = 20.0, height = 10.5, lookY = 3.2 },
	full = { fov = 48, dist = 12.2, height = 3.6, lookY = 3.0 },
	medium = { fov = 42, dist = 8.8, height = 4.0, lookY = 3.8 },
	mcu = { fov = 36, dist = 6.7, height = 4.2, lookY = 4.35 },
	cu = { fov = 32, dist = 5.2, height = 4.45, lookY = 4.55 },
	drone = { fov = 60, dist = 42.0, height = 28.0, lookY = 3.0 },
}

Cam.SIZE_SPECS = SIZE_SPECS

local function smoothstep(u)
	u = math.clamp(u, 0, 1)
	return u * u * (3 - 2 * u)
end

-- Blend look directions as yaw/pitch angles (never as vectors)
local function dirToAngles(d)
	local mag = d.Magnitude
	if mag < 1e-4 then
		return 0, 0
	end
	local u = d / mag
	return math.atan2(-u.X, -u.Z), math.asin(math.clamp(u.Y, -1, 1))
end

local function blendDir(d1, d2, u)
	local y1, p1 = dirToAngles(d1)
	local y2, p2 = dirToAngles(d2)
	local dy = ((y2 - y1 + math.pi) % (2 * math.pi)) - math.pi
	local yaw = y1 + dy * u
	local pitch = p1 + (p2 - p1) * u
	return Vector3.new(-math.sin(yaw) * math.cos(pitch), math.sin(pitch), -math.cos(yaw) * math.cos(pitch))
end

function Cam.resolveStation(st, places, castModels)
	local spec = SIZE_SPECS[st.size or "player"] or SIZE_SPECS.player
	local fov = st.fov or spec.fov

	if st.pos and st.look then
		local pos = Vector3.new(st.pos[1], st.pos[2], st.pos[3])
		local look = Vector3.new(st.look[1], st.look[2], st.look[3])
		return pos, look, fov
	end

	-- Subject-relative station
	local targetPos = Vector3.new(0, 0, 0)
	local fwd = Vector3.new(0, 0, -1)
	if st.subject and castModels[st.subject] then
		local hrp = castModels[st.subject]:FindFirstChild("HumanoidRootPart")
		if hrp then
			targetPos = Vector3.new(hrp.Position.X, hrp.Position.Y - 3.0, hrp.Position.Z)
			fwd = hrp.CFrame.LookVector
		end
	elseif st.anchor and places.anchors and places.anchors[st.anchor] then
		local a = places.anchors[st.anchor]
		targetPos = a.pos
		fwd = CFrame.Angles(0, math.rad(a.yaw or 0), 0).LookVector
	end

	local angleDeg = st.angleDeg or 25
	local dist = st.dist or spec.dist
	local height = math.max(2.2, st.height or spec.height)
	local lookY = st.lookY or spec.lookY

	-- Side offset relative to subject's front
	local baseYaw = math.atan2(-fwd.X, -fwd.Z)
	local camDir = CFrame.Angles(0, baseYaw + math.rad(angleDeg), 0).LookVector
	local pos = Vector3.new(targetPos.X + camDir.X * dist, targetPos.Y + height, targetPos.Z + camDir.Z * dist)
	local look = Vector3.new(targetPos.X, targetPos.Y + lookY, targetPos.Z)
	return pos, look, fov
end

function Cam.evaluateShot(shot, t, places, castModels)
	local stations = shot.stations
	if not stations or #stations == 0 then
		return Vector3.new(0, 8, 14), Vector3.new(0, 3.5, 0), 62
	end
	if #stations == 1 then
		return Cam.resolveStation(stations[1], places, castModels)
	end

	-- Find active station segment
	local idx = 1
	for i = 1, #stations - 1 do
		local tNext = stations[i + 1].t or shot.to
		if t >= (stations[i].t or shot.from) and t <= tNext then
			idx = i
			break
		elseif t > tNext then
			idx = i + 1
		end
	end
	if idx >= #stations then
		return Cam.resolveStation(stations[#stations], places, castModels)
	end

	local s1, s2 = stations[idx], stations[idx + 1]
	local t1 = s1.t or shot.from
	local t2 = s2.t or shot.to
	local u = smoothstep((t - t1) / math.max(0.05, t2 - t1))

	local p1, l1, f1 = Cam.resolveStation(s1, places, castModels)
	local p2, l2, f2 = Cam.resolveStation(s2, places, castModels)

	local pos = p1:Lerp(p2, u)
	local dir = blendDir(l1 - p1, l2 - p2, u)
	local dist = ((l1 - p1).Magnitude) * (1 - u) + ((l2 - p2).Magnitude) * u
	local look = pos + dir * math.max(2, dist)
	local fov = f1 + (f2 - f1) * u
	return pos, look, fov
end

function Cam.apply(pos, look, fov)
	local cam = workspace.CurrentCamera
	cam.CameraType = Enum.CameraType.Scriptable
	cam.FieldOfView = fov or 62
	cam.CFrame = CFrame.lookAt(pos, look)
	_G.ITT.Light.updateCameraFill(pos, look)
	return string.format("%.4f,%.4f,%.4f,%.4f,%.4f,%.4f", pos.X, pos.Y, pos.Z, look.X, look.Y, look.Z)
end

return "Cam loaded"
