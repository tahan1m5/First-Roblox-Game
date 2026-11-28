local fs = require("@lune/fs")
local r = require("@lune/roblox")
local process = require("@lune/process")
local serde = require("@lune/serde")
local place = r.deserializePlace(fs.readFile(process.args[1]))
local ids = serde.decode("json", fs.readFile(process.args[2]))
local island = place.Workspace.DarlingKingdomIsland
local court = island.MarketArtCourt
assert(court.ModelStreamingMode.Name == "Atomic", "Court must stream as a unit")
local seen = {}
local lights = 0
for _, piece in court:GetChildren() do
	local expected = assert(ids.models[piece.Name], "Unexpected market piece")
	assert(
		piece:IsA("MeshPart") and piece.Anchored and not piece.CanCollide,
		"Invalid decorative mesh physics"
	)
	assert(
		piece.MeshContent.Uri == "rbxassetid://" .. expected.meshId,
		"Mesh ID differs from its uploaded package"
	)
	local finish = piece:FindFirstChildOfClass("SurfaceAppearance")
	local atlas = if expected.foliage then "foliage-atlas" else "kingdom-palette"
	assert(
		finish.ColorMapContent.Uri == "rbxassetid://" .. ids.images[atlas],
		"Wrong appearance atlas"
	)
	assert(piece.DoubleSided == expected.foliage, "Wrong foliage sidedness")
	local p = piece.CFrame.Position
	assert(p.X > 22 and p.X < 80 and p.Z >= 800 and p.Z < 840, "Mesh is outside the reserved court")
	seen[piece.Name] = true
	for _, item in piece:GetDescendants() do
		if item:IsA("PointLight") then
			lights += 1
		end
	end
end
for name in ids.models do
	assert(seen[name], name)
end
assert(#court:GetChildren() == 12 and lights == 2, "Unexpected instance or light count")
local floor = island.DistrictReservations.CommonerVillage.MarketSquare.FinishedSurface
local stone = place.MaterialService:FindFirstChild(floor.MaterialVariant)
assert(
	stone.BaseMaterial == floor.Material and stone.StudsPerTile == 8,
	"Invalid paving material or tile scale"
)
for property, key in
	{
		ColorMapContent = "rose-setts-color",
		NormalMapContent = "rose-setts-normal",
		RoughnessMapContent = "rose-setts-roughness",
	}
do
	assert(stone[property].Uri == "rbxassetid://" .. ids.images[key], "Wrong paving map")
end
print(
	"Verified twelve market meshes, shared atlases, lantern lights and paving in the serialized place."
)
