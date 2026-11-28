local fs = require("@lune/fs")
local process = require("@lune/process")
local rbx = require("@lune/roblox")
local serde = require("@lune/serde")
local Layout = require("../../src/server/Config/IslandLayout")
local Network = require("../../src/server/WorldGeneration/RoadNetwork")
local Terrain = require("../../src/server/WorldGeneration/IslandTerrain")
local Clearance = require("../../src/server/WorldGeneration/SurfaceClearance")

local mode, input, output, changesPath, modelPath = table.unpack(process.args)
local place = rbx.deserializePlace(fs.readFile(assert(input, "Pass the baked base place")))
local workspace = place.Workspace
local island = workspace.DarlingKingdomIsland
local nodes, instances, fingerprint = {}, {}, {}
local function color(color3)
	return { color3.R, color3.G, color3.B }
end
local function vector(v)
	return { v.X, v.Y, v.Z }
end
local function inspect(parent, parentId, canEdit)
	local ordinals = {}
	for _, instance in parent:GetChildren() do
		if
			not (
				instance:IsA("Model")
				or instance:IsA("Folder")
				or instance:IsA("Part")
				or instance:IsA("SpawnLocation")
			)
		then
			continue
		end
		local key = (instance.Name:gsub("%%", "%%25"):gsub("/", "%%2F"):gsub("#", "%%23"))
		ordinals[key] = (ordinals[key] or 0) + 1
		local id = parentId .. "/" .. key .. "#" .. ordinals[key]
		local node = {
			id = id,
			parent = parentId,
			name = instance.Name,
			kind = "group",
			editable = false,
		}
		if instance:IsA("BasePart") then
			node.kind = "part"
			node.editable = canEdit and instance:IsA("Part")
			local x, y, z, a, b, c, d, e, f, g, h, i = instance.CFrame:GetComponents()
			node.position = { x, y, z }
			node.rotation = { a, b, c, d, e, f, g, h, i }
			node.size = vector(instance.Size)
			node.color = color(instance.Color)
			node.shape = instance.Shape.Name
			node.material = instance.Material.Name
			node.transparency = instance.Transparency
			node.reflectance = instance.Reflectance
			node.anchored = instance.Anchored
			node.collide = instance.CanCollide
			node.shadow = instance.CastShadow
		end
		local signature = { id, node.kind, node.editable }
		if node.kind == "part" then
			for _, field in
				{
					"position",
					"rotation",
					"size",
					"color",
					"shape",
					"material",
					"transparency",
					"reflectance",
					"anchored",
					"collide",
					"shadow",
				}
			do
				table.insert(signature, node[field])
			end
		end
		table.insert(fingerprint, serde.encode("json", signature))
		table.insert(nodes, node)
		instances[id] = instance
		if node.kind == "group" then
			inspect(instance, id, canEdit or instance == island.MarketArtCourt)
		end
	end
end

inspect(workspace, "", false)
table.sort(fingerprint)
local lighting = place.Lighting
local atmosphere = lighting:FindFirstChildOfClass("Atmosphere")
local baseLighting = {
	time = tonumber(string.sub(lighting.TimeOfDay, 1, 2))
		+ tonumber(string.sub(lighting.TimeOfDay, 4, 5)) / 60,
	brightness = lighting.Brightness,
	ambient = color(lighting.Ambient),
	outdoor = color(lighting.OutdoorAmbient),
	haze = atmosphere.Haze,
	density = atmosphere.Density,
	tint = { 1, 1, 1 },
	contrast = 0,
	saturation = 0,
	exposure = lighting.ExposureCompensation,
	bloom = 0,
}
local lightSignature = {}
for _, key in { "time", "brightness", "ambient", "outdoor", "haze", "density", "exposure" } do
	table.insert(lightSignature, baseLighting[key])
end
table.insert(fingerprint, serde.encode("json", lightSignature))
local base = serde.hash("sha256", table.concat(fingerprint, "\n"))

if mode == "snapshot" then
	local roads = Network.build(Layout)
	local sample = Terrain.make(Layout, roads, Network.nearest)
	sample = Clearance.protect(sample, Clearance.collect(island))
	local heights, materials = {}, {}
	for z = -1536, 1536, 16 do
		for x = -1536, 1536, 16 do
			local y, material = sample(x, z)
			table.insert(heights, math.round(y * 10) / 10)
			table.insert(
				materials,
				if material == "Grass" then 0 elseif material == "Sand" then 1 else 2
			)
		end
	end
	fs.writeFile(
		output,
		serde.encode("json", {
			format = "darling-snapshot",
			version = 1,
			base = base,
			nodes = nodes,
			lighting = baseLighting,
			terrain = {
				origin = -1536,
				step = 16,
				side = 193,
				heights = heights,
				materials = materials,
			},
		})
	)
	return
end

assert(mode == "apply", "Expected snapshot or apply")
local changes = serde.decode("json", fs.readFile(assert(changesPath, "Pass normalized changes")))
assert(
	changes.format == "darling-changes" and changes.version == 1 and changes.base == base,
	"Changes refer to a different base. Use a snapshot from this revision."
)
local editable = {}
for _, node in nodes do
	if node.editable then
		editable[node.id] = true
	end
end
local function update(part, state)
	if state.name then
		part.Name = state.name
	end
	if state.position or state.rotation then
		local x, y, z, a, b, c, d, e, f, g, h, i = part.CFrame:GetComponents()
		local position = state.position or { x, y, z }
		local rotation = state.rotation or { a, b, c, d, e, f, g, h, i }
		part.CFrame = rbx.CFrame.new(position[1], position[2], position[3], table.unpack(rotation))
	end
	if state.size then
		part.Size = rbx.Vector3.new(table.unpack(state.size))
	end
	if state.color then
		part.Color = rbx.Color3.new(table.unpack(state.color))
	end
	if state.shape then
		part.Shape = rbx.Enum.PartType[state.shape]
	end
	if state.material then
		part.Material = rbx.Enum.Material[state.material]
	end
	if state.transparency then
		part.Transparency = state.transparency
	end
	if state.reflectance then
		part.Reflectance = state.reflectance
	end
	if state.anchored ~= nil then
		part.Anchored = state.anchored
	end
	if state.collide ~= nil then
		part.CanCollide = state.collide
	end
	if state.shadow ~= nil then
		part.CastShadow = state.shadow
	end
end
for id, partial in changes.updates do
	assert(editable[id], "Only native Market Square decorations can be changed: " .. id)
	update(instances[id], partial)
end
for _, id in changes.removed do
	assert(editable[id], "Cannot delete protected source " .. id)
	for _, descendant in instances[id]:GetDescendants() do
		assert(
			descendant:IsA("PointLight"),
			"Cannot delete a part with unmanaged descendants: " .. id
		)
	end
	instances[id]:Destroy()
end
local new = rbx.Instance.new("Model")
new.Name = "BrowserEditorObjects"
local added = {}
for _, state in changes.added do
	local instance = rbx.Instance.new(if state.kind == "part" then "Part" else "Model")
	if state.kind == "part" then
		instance.TopSurface = rbx.Enum.SurfaceType.Smooth
		instance.BottomSurface = rbx.Enum.SurfaceType.Smooth
		instance.CanTouch = false
		update(instance, state)
		for _, tag in state.tags or {} do
			instance:AddTag(tag)
		end
		for key, value in state.attributes or {} do
			instance:SetAttribute(key, value)
		end
	else
		instance.Name = state.name
	end
	added[state.id] = instance
	instance:SetAttribute("EditorId", state.id)
end
for _, state in changes.added do
	added[state.id].Parent = if state.parent == ""
		then new
		else assert(added[state.parent], "Missing parent for " .. state.name)
end
assert(not workspace:FindFirstChild(new.Name), "Editor object root already exists")
new.Parent = workspace
fs.writeFile(assert(modelPath, "Pass a Rojo model output path"), rbx.serializeModel({ new }, true))

if changes.lighting then
	local config = changes.lighting
	lighting.Brightness = config.brightness
	local seconds = math.floor(config.time * 3600)
	lighting.TimeOfDay = string.format(
		"%02d:%02d:%02d",
		math.floor(seconds / 3600),
		math.floor(seconds / 60) % 60,
		seconds % 60
	)
	lighting.Ambient = rbx.Color3.new(table.unpack(config.ambient))
	lighting.OutdoorAmbient = rbx.Color3.new(table.unpack(config.outdoor))
	lighting.ExposureCompensation = config.exposure
	atmosphere.Haze = config.haze
	atmosphere.Density = config.density
	local grade = rbx.Instance.new("ColorCorrectionEffect")
	grade.Name = "BrowserEditorColor"
	grade.TintColor = rbx.Color3.new(table.unpack(config.tint))
	grade.Contrast = config.contrast
	grade.Saturation = config.saturation
	grade.Parent = lighting
	local bloom = rbx.Instance.new("BloomEffect")
	bloom.Name = "BrowserEditorBloom"
	bloom.Intensity = config.bloom
	bloom.Size = 24
	bloom.Threshold = 0.9
	bloom.Parent = lighting
end
fs.writeFile(output, rbx.serializePlace(place))
