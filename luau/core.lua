-- Core helpers and namespace for In This Town pipeline
if type(_G.ITT) ~= "table" then
	_G.ITT = {}
end

local Core = {}
_G.ITT.Core = Core

local HttpService = game:GetService("HttpService")
local ServerStorage = game:GetService("ServerStorage")

function Core.getOrCreateFolder(parent, name)
	local f = parent:FindFirstChild(name)
	if f and not f:IsA("Folder") then
		f:Destroy()
		f = nil
	end
	if not f then
		f = Instance.new("Folder")
		f.Name = name
		f.Parent = parent
	end
	return f
end

function Core.clearFolder(parent, name)
	local existing = parent:FindFirstChild(name)
	if existing then
		existing:Destroy()
	end
	local f = Instance.new("Folder")
	f.Name = name
	f.Parent = parent
	return f
end

function Core.getRoot()
	return Core.getOrCreateFolder(workspace, "ITT_World")
end

function Core.getCastFolder()
	return Core.getOrCreateFolder(workspace, "ITT_Cast")
end

function Core.getEffectsFolder()
	return Core.getOrCreateFolder(workspace, "ITT_Effects")
end

function Core.getKitCache()
	return Core.getOrCreateFolder(ServerStorage, "ITT_Kits")
end

function Core.sanitizeKit(model)
	for _, desc in ipairs(model:GetDescendants()) do
		if desc:IsA("LuaSourceContainer")
			or desc:IsA("ClickDetector")
			or desc:IsA("ProximityPrompt")
			or desc:IsA("Sound")
			or desc:IsA("RemoteEvent")
			or desc:IsA("RemoteFunction")
			or desc:IsA("BindableEvent")
			or desc:IsA("BindableFunction")
			or desc:IsA("Tool")
		then
			desc:Destroy()
		elseif desc:IsA("BasePart") then
			desc.Anchored = true
		end
	end
	return model
end

function Core.loadKit(assetId, cacheName)
	local cache = Core.getKitCache()
	local key = cacheName or ("Kit_" .. tostring(assetId))
	local existing = cache:FindFirstChild(key)
	if existing then
		return existing:Clone()
	end
	local objs = game:GetObjects("rbxassetid://" .. tostring(assetId))
	local container = Instance.new("Model")
	container.Name = key
	for _, obj in ipairs(objs) do
		obj.Parent = container
	end
	Core.sanitizeKit(container)
	container.Parent = cache
	return container:Clone()
end

function Core.groundY(x, z, ignoreList, startY)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local excl = { Core.getCastFolder(), Core.getEffectsFolder() }
	if ignoreList then
		for _, item in ipairs(ignoreList) do
			table.insert(excl, item)
		end
	end
	params.FilterDescendantsInstances = excl
	local origin = Vector3.new(x, startY or 8.5, z)
	local res = workspace:Raycast(origin, Vector3.new(0, -100, 0), params)
	if res then
		return res.Position.Y
	end
	return 0
end

function Core.makePart(props)
	local p = Instance.new("Part")
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Material = props.Material or Enum.Material.SmoothPlastic
	p.Size = props.Size or Vector3.new(4, 1, 4)
	if props.CFrame then
		p.CFrame = props.CFrame
	elseif props.Position then
		p.Position = props.Position
	end
	if props.Color then
		p.Color = props.Color
	end
	if props.Transparency ~= nil then
		p.Transparency = props.Transparency
	end
	if props.CanCollide ~= nil then
		p.CanCollide = props.CanCollide
	end
	if props.Reflectance ~= nil then
		p.Reflectance = props.Reflectance
	end
	p.Name = props.Name or "Part"
	p.Parent = props.Parent
	return p
end

function Core.decodeJSON(str)
	return HttpService:JSONDecode(str)
end

return "Core loaded"
