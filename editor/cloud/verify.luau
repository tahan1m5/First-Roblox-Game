local fs = require("@lune/fs")
local process = require("@lune/process")
local rbx = require("@lune/roblox")
local serde = require("@lune/serde")
local function read(index)
	return rbx.deserializePlace(
		fs.readFile(assert(process.args[index], "Pass place path " .. index))
	)
end
local original, edited, roundtrip = read(1), read(2), read(3)
local changes =
	serde.decode("json", fs.readFile(assert(process.args[4], "Pass normalized changes")))
local function scripts(place)
	local result = {}
	for _, instance in place:GetDescendants() do
		if instance:IsA("LuaSourceContainer") then
			table.insert(result, instance:GetFullName() .. "\n" .. instance.Source)
		end
	end
	table.sort(result)
	return table.concat(result, "\0")
end
assert(scripts(original) == scripts(edited), "The editor build changed a game script")
assert(
	rbx.serializeModel({ original.ReplicatedStorage.Assets })
		== rbx.serializeModel({ edited.ReplicatedStorage.Assets }),
	"The editor build changed ReplicatedStorage assets"
)
assert(
	original.Workspace.StreamingEnabled == edited.Workspace.StreamingEnabled,
	"Streaming changed"
)
assert(
	original.Workspace.VillageSpawn.CFrame == edited.Workspace.VillageSpawn.CFrame,
	"Spawn moved"
)
assert(
	edited.Workspace.DarlingKingdomIsland.DistrictReservations.CommonerVillage.MarketSquare.FinishedSurface.CanCollide,
	"Market floor is no longer collidable"
)
local function parts(root)
	local result = {}
	for _, instance in root:GetDescendants() do
		local id = assert(instance:GetAttribute("EditorId"), "Missing stable editor ID")
		result[id] = instance
	end
	return result
end
local review = parts(edited.Workspace.BrowserEditorObjects)
local rojo = parts(roundtrip.Workspace.BrowserEditorObjects)
local function samePart(a, b)
	for _, key in
		{
			"Name",
			"Size",
			"Color",
			"CFrame",
			"Shape",
			"Material",
			"Transparency",
			"Reflectance",
			"Anchored",
			"CanCollide",
			"CastShadow",
		}
	do
		assert(a[key] == b[key], "Rojo round trip changed " .. key)
	end
end
for id, instance in review do
	local restored = assert(rojo[id], "Rojo round trip lost " .. id)
	assert(
		instance.Name == restored.Name and instance.ClassName == restored.ClassName,
		"Rojo changed the object name or class"
	)
	assert(
		instance.Parent:GetAttribute("EditorId") == restored.Parent:GetAttribute("EditorId"),
		"Rojo changed the hierarchy"
	)
	if instance:IsA("Part") then
		samePart(instance, restored)
	end
end
for _, node in changes.added do
	assert(review[node.id] and rojo[node.id], "Missing addition")
	for _, tag in node.tags or {} do
		assert(review[node.id]:HasTag(tag) and rojo[node.id]:HasTag(tag), "A native tag was lost")
	end
	for key, value in node.attributes or {} do
		assert(
			review[node.id]:GetAttribute(key) == value and rojo[node.id]:GetAttribute(key) == value,
			"A native attribute was lost"
		)
	end
end
if changes.lighting then
	local light = edited.Lighting
	assert(light:FindFirstChildOfClass("Atmosphere"), "Original atmosphere missing")
	assert(
		math.abs(light.ExposureCompensation - changes.lighting.exposure) < 0.001,
		"Exposure was not serialized"
	)
	assert(
		math.abs(light.BrowserEditorBloom.Intensity - changes.lighting.bloom) < 0.001,
		"Bloom was not serialized"
	)
	assert(
		math.abs(light.BrowserEditorColor.Contrast - changes.lighting.contrast) < 0.001,
		"Contrast was not serialized"
	)
	local hours, mins, secs = string.match(light.TimeOfDay, "(%d+):(%d+):(%d+)")
	assert(
		math.abs(
			tonumber(hours) + tonumber(mins) / 60 + tonumber(secs) / 3600 - changes.lighting.time
		) < 0.02,
		"Time of day was not serialized"
	)
end
print("Verified game scripts, spawn, streaming, native lighting and Rojo object round trip.")
