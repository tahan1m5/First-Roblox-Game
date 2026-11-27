--!strict

local Layout = require("../src/server/Config/IslandLayout")
local RoadNetwork = require("../src/server/WorldGeneration/RoadNetwork")

type Box = { x0: number, x1: number, z0: number, z1: number }

local function overlaps(a: Box, b: Box): boolean
	return a.x0 < b.x1 and b.x0 < a.x1 and a.z0 < b.z1 and b.z0 < a.z1
end

local function enclosing(x: number, z: number, width: number, depth: number): Box
	return { x0 = x - width / 2, x1 = x + width / 2, z0 = z - depth / 2, z1 = z + depth / 2 }
end

local function contains(outer: Box, inner: Box): boolean
	return outer.x0 <= inner.x0
		and inner.x1 <= outer.x1
		and outer.z0 <= inner.z0
		and inner.z1 <= outer.z1
end

local allDistricts = Layout.Districts
local count = 0
for name, district in allDistricts do
	count += 1
	assert(contains(Layout.Bounds, district), name .. " extends outside island bounds")
	for otherName, other in allDistricts do
		assert(
			name == otherName or not overlaps(district, other),
			name .. " overlaps " .. otherName
		)
	end
end
assert(count == 9, "All nine districts must have reserved ground")
local village = Layout.Districts.CommonerVillage
assert(village.z1 - village.z0 == 650, "The village must be 650 studs deep")

local roads = RoadNetwork.build(Layout)
local graph: { [string]: { string } } = {}
local routeIndex: { [string]: RoadNetwork.Road } = {}
local maxGrade = 0
for _, road in roads do
	assert(not routeIndex[road.id], "Duplicate road " .. road.id)
	routeIndex[road.id] = road
	if road.kind == "primary" or road.kind == "district" then
		local from, to = graph[road.from] or {}, graph[road.to] or {}
		table.insert(from, road.to)
		table.insert(to, road.from)
		graph[road.from], graph[road.to] = from, to
		assert(road.maxGrade <= 0.08, "Carriage grade exceeds 8 percent")
		maxGrade = math.max(maxGrade, road.maxGrade)
		local primary = road.kind == "primary"
		for index, section in road.segments do
			assert(section.width == (if primary then 30 else 22), "Incorrect carriage width")
			assert(section.margin * 2 == (if primary then 54 else 40), "Incorrect corridor width")
			local prev = road.segments[index - 1]
			if prev then
				assert(
					prev.b.x == section.a.x and prev.b.z == section.a.z and prev.b.y == section.a.y,
					"Road panels must join continuously"
				)
			end
			assert(
				math.abs(section.b.y - section.a.y) / section.length <= 0.08,
				"Panel is too steep"
			)
		end
		if primary then
			assert(road.minRadius >= 48, "Primary corner radius is too tight")
		end
	end
end

local reachable: { [string]: boolean } = { Market = true }
local queue = { "Market" }
local index = 1
while index <= #queue do
	for _, name in graph[queue[index]] or {} do
		if not reachable[name] then
			reachable[name] = true
			table.insert(queue, name)
		end
	end
	index += 1
end
for _, name in
	{
		"Quay",
		"Forecourt",
		"Church",
		"Garden",
		"MageHill",
		"ForestGate",
		"Tournament",
		"CarriageCourt",
		"NobleSquare",
	}
do
	assert(reachable[name], "Carriage network cannot reach " .. name)
end
assert(
	routeIndex.ForestBridge.bridge and routeIndex.ForestBridge.length == 96,
	"Expected the western 96-stud bridge"
)
assert(
	routeIndex.TournamentBridge.bridge and routeIndex.TournamentBridge.length == 104,
	"Expected the eastern 104-stud bridge"
)

-- Distinct roads can cross only at a compatible surface height.
for roadIndex, road in roads do
	for otherIndex = roadIndex + 1, #roads do
		local other = roads[otherIndex]
		for _, s in road.segments do
			local dx, dz = s.b.x - s.a.x, s.b.z - s.a.z
			for _, b in other.segments do
				local ex, ez = b.b.x - b.a.x, b.b.z - b.a.z
				local cross = dx * ez - dz * ex
				if math.abs(cross) < 0.001 then
					continue
				end
				local x, z = b.a.x - s.a.x, b.a.z - s.a.z
				local t, u = (x * ez - z * ex) / cross, (x * dz - z * dx) / cross
				if t >= 0 and t <= 1 and u >= 0 and u <= 1 then
					local y1, y2 = s.a.y + (s.b.y - s.a.y) * t, b.a.y + (b.b.y - b.a.y) * u
					assert(
						math.abs(y1 - y2) <= 0.28,
						("Surface mismatch at %s / %s"):format(road.id, other.id)
					)
				end
			end
		end
	end
end

local villageLots = 0
for _, pad in Layout.Pads do
	assert(
		contains(allDistricts[pad.district], enclosing(pad.x, pad.z, pad.width, pad.depth)),
		"Pad outside its district: " .. pad.id
	)
	if pad.id == "PalaceFootprint" then
		assert(pad.width == 512 and pad.depth == 288, "Palace reservation changed")
	end
end
for lotIndex, lot in Layout.Lots do
	local bounds = enclosing(lot.x, lot.z, lot.width, lot.depth)
	assert(contains(allDistricts[lot.district], bounds), "Lot outside its district: " .. lot.id)
	if lot.district == "CommonerVillage" then
		villageLots += 1
	end
	for _, pad in Layout.Pads do
		assert(
			not overlaps(bounds, enclosing(pad.x, pad.z, pad.width, pad.depth)),
			"Lot overlaps a pad: " .. lot.id
		)
	end
	for i = lotIndex + 1, #Layout.Lots do
		local other = Layout.Lots[i]
		assert(
			not overlaps(bounds, enclosing(other.x, other.z, other.width, other.depth)),
			"Lot overlaps another lot: " .. lot.id
		)
	end
	for _, road in roads do
		for _, s in road.segments do
			for step = 0, 10 do
				local t = step / 10
				local x, z = s.a.x + (s.b.x - s.a.x) * t, s.a.z + (s.b.z - s.a.z) * t
				local dx, dz =
					math.max(bounds.x0 - x, x - bounds.x1, 0),
					math.max(bounds.z0 - z, z - bounds.z1, 0)
				assert(
					dx ^ 2 + dz ^ 2 > (s.margin + 2) ^ 2,
					("Lot %s intrudes on %s"):format(lot.id, road.id)
				)
			end
		end
	end
end
assert(villageLots == 25 and #Layout.Lots == 29, "Future building reserves changed")
assert(
	contains(village, enclosing(Layout.Spawn.x, Layout.Spawn.z, 12, 12)),
	"Spawn must be in the village"
)
print(
	("Verified %d non-overlapping districts, %d lots, %d routes, and %.2f%% maximum carriage grade."):format(
		count,
		#Layout.Lots,
		#roads,
		maxGrade * 100
	)
)
