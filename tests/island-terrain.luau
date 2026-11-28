--!strict

local roblox = require("@lune/roblox")
local Layout = require("../src/server/Config/IslandLayout")
local RoadNetwork = require("../src/server/WorldGeneration/RoadNetwork")
local TerrainPlan = require("../src/server/WorldGeneration/IslandTerrain")
local Clearance = require("../src/server/WorldGeneration/SurfaceClearance")
local Builder = require("../src/server/WorldGeneration/IslandParts")

local roads = RoadNetwork.build(Layout)
local sample = TerrainPlan.make(Layout, roads, RoadNetwork.nearest)
local container = roblox.Instance.new("Folder")
local island = Builder.build(
	roblox,
	container,
	Layout,
	roads,
	sample,
	RoadNetwork.nearest,
	Clearance.forIsland
)
assert(sample(893, -884) > 189, "Mage summit must remain high")
sample = Clearance.protect(sample, Clearance.collect(island))
assert(sample(0, 1460) < 0 and sample(1390, 0) < 0, "Shore must transition to offshore water")

assert(sample(-439, 780) < 0 and sample(600, 304) < 49, "Bridge channels must remain open")

for _, road in roads do
	if road.bridge then
		continue
	end
	for _, section in road.segments do
		local nx = -(section.b.z - section.a.z) / section.length
		local nz = (section.b.x - section.a.x) / section.length
		for _, progress in { 0.1, 0.3, 0.5, 0.7, 0.9 } do
			local y = section.a.y + (section.b.y - section.a.y) * progress
			for _, side in { -1, 0, 1 } do
				local offset = (section.margin - 1) * side
				local x = section.a.x + (section.b.x - section.a.x) * progress + nx * offset
				local z = section.a.z + (section.b.z - section.a.z) * progress + nz * offset
				assert(
					sample(x, z) < y - 0.5,
					("Terrain blocks %s or its sidewalk"):format(road.id)
				)
			end
		end
	end
end

for _, pad in Layout.Pads do
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			assert(
				TerrainPlan.coastDistance(
					Layout.Coast,
					pad.x + sx * pad.width / 2,
					pad.z + sz * pad.depth / 2
				) >= 0,
				"Pad extends over sea: " .. pad.id
			)
		end
	end
end

for _, view in Layout.Views do
	for z = view.targetZ + 4, view.z - 4, 4 do
		local t = (view.z - z) / (view.z - view.targetZ)
		local eye = view.y + 5.5
		local sight = eye + (view.targetY - eye) * t
		assert(
			sample(view.x, z) <= sight - 0.5,
			("Terrain blocks the palace view at Z=%d"):format(z)
		)
		for _, pad in Layout.Pads do
			if
				math.abs(view.x - pad.x) <= pad.width / 2
				and math.abs(z - pad.z) <= pad.depth / 2
			then
				assert(pad.y + 0.5 < sight, pad.id .. " blocks the palace view")
			end
		end
		for _, road in roads do
			for _, s in road.segments do
				local d, y = RoadNetwork.nearest(s, view.x, z)
				if d <= s.margin then
					assert(y + 0.6 < sight, ("Road %s blocks view at Z=%d"):format(road.id, z))
				end
			end
		end
	end
end

-- Capture the native calls without relying on a Roblox runtime in CI.
local layers = { grass = false, saltWater = false, air = false }
local enum = roblox.Enum.Material
local fakeTerrain = {
	FillBlock = function(_, _cf, size, _material)
		assert(size.Y > 0 and size.Y % 4 == 0, "Solid bulk must align to the voxel grid")
	end,
	WriteVoxels = function(_, region, resolution, materials, occupancy)
		assert(
			resolution == 4 and region.Size.X == 8 and region.Size.Z == 8,
			"Incorrect voxel region"
		)
		assert(
			#materials == 2 and #materials[1] == region.Size.Y / 4 and #materials[1][1] == 2,
			"Incorrect voxel array dimensions"
		)
		for x, slice in materials do
			for y, row in slice do
				for z, cell in row do
					local fill = occupancy[x][y][z]
					assert(fill >= 0 and fill <= 1, "Terrain occupancy is out of range")
					if cell == enum.Water then
						layers.saltWater = true
					elseif cell == enum.Grass then
						layers.grass = true
					elseif cell == enum.Air then
						layers.air = true
					end
				end
			end
		end
	end,
}
TerrainPlan.writeTile(roblox, fakeTerrain, 0, 0, function(x: number)
	return if x < 4 then -6 else 5.5, if x < 4 then "Sand" else "Grass"
end, 8)
assert(layers.grass and layers.saltWater and layers.air, "Expected dry land, sea water, and air")

local bridges = assert(island:FindFirstChild("Bridges"), "Both bridges must be constructed")
assert(#bridges:GetChildren() == 2, "Expected two bridge models")
local reservations =
	assert(island:FindFirstChild("DistrictReservations"), "District reservation models missing")
assert(#reservations:GetChildren() == 9, "Every district needs a reservation model")
local parts, branches, foliage, scrub = 0, 0, 0, 0
for _, object in island:GetDescendants() do
	if object:IsA("BasePart") then
		assert(object.Anchored and not object.CanTouch, "World parts must be static")
		assert(
			object.Size.X > 0 and object.Size.Y > 0 and object.Size.Z > 0,
			"World part size must be positive"
		)
		parts += 1
		if object.Name == "FoliageLayer" then
			assert(
				object.Shape == roblox.Enum.PartType.Wedge
					or object.Shape == roblox.Enum.PartType.CornerWedge,
				"Canopies should use faceted foliage"
			)
			foliage += 1
		elseif object.Name == "Branch" then
			branches += 1
		elseif object.Name == "Briar" or object.Name == "Outcrop" then
			scrub += 1
		end
	end
end
assert(
	foliage > 0 and branches > 0 and scrub > 0,
	"Landscaping should have foliage, branches and understory"
)
assert(parts <= 3500, "The island exceeded the Phase 1 part budget")
print(
	("Generated %d static native parts. Verified coastal sampling, bridge channels, two view corridors, and the voxel writer."):format(
		parts
	)
)
