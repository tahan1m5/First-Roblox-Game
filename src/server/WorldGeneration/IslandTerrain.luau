--!strict

type Point = { x: number, z: number, y: number }
type Segment = {
	a: Point,
	b: Point,
	width: number,
	margin: number,
	walk: number,
	verge: number,
	length: number,
	bridge: boolean,
}
type Road = { read segments: { Segment } }
type District = { x0: number, x1: number, z0: number, z1: number, low: number, high: number }
type Pad = {
	id: string,
	district: string,
	kind: string,
	x: number,
	z: number,
	y: number,
	width: number,
	depth: number,
}
type View = { x: number, z: number, y: number, targetZ: number, targetY: number }
type Layout = {
	read Coast: { { number } },
	read Districts: { [string]: District },
	read Pads: { Pad },
	read Lots: { Pad },
	read Views: { View },
}

local TILE = 128
local BED = -16
local SEA = 0
local DISTRICT_ORDER = {
	"RoyalPalace",
	"RoseGarden",
	"CommonerVillage",
	"ForbiddenForest",
	"NobleDistrict",
	"Church",
	"MageTower",
	"TournamentGrounds",
	"Harbour",
}

local function ease(t: number): number
	t = math.clamp(t, 0, 1)
	return t * t * (3 - 2 * t)
end

local function mix(a: number, b: number, t: number): number
	return a + (b - a) * t
end

local function distanceToBox(
	x: number,
	z: number,
	x0: number,
	x1: number,
	z0: number,
	z1: number
): number
	return math.sqrt(math.max(x0 - x, x - x1, 0) ^ 2 + math.max(z0 - z, z - z1, 0) ^ 2)
end

-- Use signed distance so the same irregular shoreline controls surf and cliffs.
local function coastDistance(coast: { { number } }, x: number, z: number): number
	local inside = false
	local nearestSquared = math.huge
	local previous = coast[#coast]
	for _, point in coast do
		local ax, az = previous[1], previous[2]
		local dx, dz = point[1] - ax, point[2] - az
		local t = math.clamp(((x - ax) * dx + (z - az) * dz) / (dx ^ 2 + dz ^ 2), 0, 1)
		local offsetX, offsetZ = x - ax - dx * t, z - az - dz * t
		nearestSquared = math.min(nearestSquared, offsetX ^ 2 + offsetZ ^ 2)
		if (az > z) ~= (point[2] > z) and x < ax + (z - az) * dx / dz then
			inside = not inside
		end
		previous = point
	end
	return math.sqrt(nearestSquared) * (if inside then 1 else -1)
end

local function make(
	layout: Layout,
	roads: { Road },
	nearest: (Segment, number, number) -> (number, number)
)
	local roadTiles: { [number]: { [number]: { Segment } } } = {}
	for _, route in roads do
		for _, s in route.segments do
			if s.bridge then
				continue
			end
			local falloff = s.margin + 34
			for tx = math.floor((math.min(s.a.x, s.b.x) - falloff) / TILE), math.floor((math.max(s.a.x, s.b.x) + falloff) / TILE) do
				local column = roadTiles[tx] or {}
				roadTiles[tx] = column
				for tz = math.floor((math.min(s.a.z, s.b.z) - falloff) / TILE), math.floor((math.max(s.a.z, s.b.z) + falloff) / TILE) do
					local bucket = column[tz] or {}
					column[tz] = bucket
					table.insert(bucket, s)
				end
			end
		end
	end

	local pads: { Pad } = table.clone(layout.Pads)
	for _, lot in layout.Lots do
		table.insert(pads, lot)
	end

	local function sample(x: number, z: number): (number, string)
		local edge = coastDistance(layout.Coast, x, z)
		if edge < 0 then
			return math.max(BED, edge * 0.48), "Sand"
		end

		local waves = math.noise(x / 150, z / 150, 0.68) * 14 + math.noise(x / 39, z / 39, 1.28) * 3
		local inland = 16 + ease((1170 - z) / 1770) * 112 + waves
		local hill = 1 - math.sqrt(((x - 895) / 530) ^ 2 + ((z + 830) / 500) ^ 2)
		inland += ease(hill) * 84
		local shoreBlend = ease((z - 865) / 240)
		local headland = math.noise(x / 210, z / 210, 4.2)
		local cliffWidth = mix(38 + 28 * headland, 93, shoreBlend)
		-- A wave-cut shelf runs below the upper face; its height and width
		-- undulate around headlands while the shoreline stays in its envelope.
		local toe = ease(edge / (14 + 6 * headland))
		local bluff = ease((edge - 8) / cliffWidth)
		local coastWeight = 0.20 * toe + 0.80 * bluff
		local height = mix(0, inland, coastWeight)
		local surface = if edge < 13
			then "Sand"
			elseif edge < cliffWidth + 3 then "Slate"
			else "Grass"

		local districtWeight, districtSum, strongestDistrict = 0, 0, 0
		for _, name in DISTRICT_ORDER do
			local district = layout.Districts[name]
			local d = distanceToBox(x, z, district.x0, district.x1, district.z0, district.z1)
			local weight = 1 - ease(d / 156)
			local middle = (district.low + district.high) / 2
			districtSum += math.clamp(middle + waves, district.low, district.high) * weight
			districtWeight += weight
			strongestDistrict = math.max(strongestDistrict, weight)
		end
		if districtWeight > 0 then
			height = mix(
				height,
				districtSum / districtWeight,
				strongestDistrict * ease(edge / (cliffWidth + 10))
			)
		end

		local padWeight, padSum, strongestPad = 0, 0, 0
		for _, pad in pads do
			local d = distanceToBox(
				x,
				z,
				pad.x - pad.width / 2,
				pad.x + pad.width / 2,
				pad.z - pad.depth / 2,
				pad.z + pad.depth / 2
			)
			local weight = 1 - ease(d / 36)
			padWeight += weight
			padSum += (pad.y - 0.85) * weight
			strongestPad = math.max(strongestPad, weight)
		end
		if padWeight > 0 then
			height = mix(height, padSum / padWeight, strongestPad)
		end

		-- Carve natural drainage before applying road cuts. The two bridge decks are
		-- intentionally excluded from road grading so the channels remain open.
		if z > 320 and z < 1300 then
			local westX = -439 + math.sin((z - 780) / 143) * 21
			local fade = ease((z - 320) / 100) * ease((1300 - z) / 92)
			local weight = (1 - ease((math.abs(x - westX) - 12) / 34)) * fade
			height = mix(height, -4, weight)
			if weight > 0.18 then
				surface = "Rock"
			end
		end
		if z > -205 and z < 550 then
			local eastX = 600 + math.sin((z - 304) / 144) * 37
			local fade = ease((z + 205) / 145) * ease((550 - z) / 124)
			local weight = (1 - ease((math.abs(x - eastX) - 15) / 34)) * fade
			height = mix(height, 37 + waves * 0.4, weight)
			if weight > 0.18 then
				surface = "Rock"
			end
		end

		local column = roadTiles[math.floor(x / TILE)]
		local nearby = if column then column[math.floor(z / TILE)] else nil
		if nearby then
			local level, weightSum, strongest = 0, 0, 0
			for _, segment in nearby do
				local d, roadY = nearest(segment, x, z)
				local weight = 1 - ease((d - segment.margin) / 34)
				level += (roadY - 1.15) * weight
				weightSum += weight
				strongest = math.max(strongest, weight)
			end
			if weightSum > 0 then
				height = mix(height, level / weightSum, strongest)
			end
		end

		-- Keep the axial approach below both view lines. Use a soft lateral
		-- blend so the view reserve reads as terrain, with no artificial trench.
		for _, view in layout.Views do
			if z >= 112 and z <= view.z then
				local eye = view.y + 5.5
				local sight = mix(eye, view.targetY, (view.z - z) / (view.z - view.targetZ))
				local fade = 1 - ease((math.abs(x - view.x) - 27) / 58)
				height = mix(height, math.min(height, sight - 2), fade)
			end
		end
		return height, surface
	end

	return sample
end

type Native = {
	Vector3: typeof(Vector3),
	CFrame: typeof(CFrame),
	Enum: typeof(Enum),
	Region3: typeof(Region3),
}

-- Fill the solid bulk once, then use four-stud voxels only for the changing top.
local function writeTile(
	native: Native,
	terrain: Terrain,
	x0: number,
	z0: number,
	sample: (number, number) -> (number, string),
	span: number?
)
	local size = span or TILE
	local cells = size / 4
	local v = native.Vector3.new
	local material = native.Enum.Material
	local materialsByName = {
		Grass = material.Grass,
		Sand = material.Sand,
		Slate = material.Slate,
		Rock = material.Rock,
	}
	local heights = {}
	local surfaces = {}
	local minimum, maximum = math.huge, SEA
	for ix = 1, cells do
		local rowHeights, rowSurfaces = {}, {}
		heights[ix], surfaces[ix] = rowHeights, rowSurfaces
		for iz = 1, cells do
			local h, surface = sample(x0 + (ix - 0.5) * 4, z0 + (iz - 0.5) * 4)
			rowHeights[iz], rowSurfaces[iz] =
				h, assert(materialsByName[surface], "Unknown island terrain material")
			minimum = math.min(minimum, h)
			maximum = math.max(maximum, h)
		end
	end

	-- Retain at least one surface voxel above the rock fill in every column.
	local bottom = math.floor((minimum - 4) / 4) * 4
	local top = math.ceil(maximum / 4) * 4 + 8
	local rockDepth = bottom - BED
	if rockDepth > 0 then
		terrain:FillBlock(
			native.CFrame.new(x0 + size / 2, BED + rockDepth / 2, z0 + size / 2),
			v(size, rockDepth, size),
			material.Rock
		)
	end

	local voxelMaterials, voxelOccupancy = {}, {}
	for ix = 1, cells do
		local sliceMaterials, sliceOccupancy = {}, {}
		voxelMaterials[ix], voxelOccupancy[ix] = sliceMaterials, sliceOccupancy
		for iy = 1, (top - bottom) / 4 do
			local rowMaterials, rowOccupancy = {}, {}
			sliceMaterials[iy], sliceOccupancy[iy] = rowMaterials, rowOccupancy
			local base = bottom + (iy - 1) * 4
			for iz = 1, cells do
				local height = heights[ix][iz]
				local land = math.clamp((height - base) / 4, 0, 1)
				if land > 0 then
					rowMaterials[iz], rowOccupancy[iz] =
						if height - base > 12 then material.Rock else surfaces[ix][iz], land
				elseif base < SEA then
					rowMaterials[iz], rowOccupancy[iz] = material.Water, 1
				else
					rowMaterials[iz], rowOccupancy[iz] = material.Air, 0
				end
			end
		end
	end
	local region = native.Region3.new(v(x0, bottom, z0), v(x0 + size, top, z0 + size))
	terrain:WriteVoxels(region, 4, voxelMaterials, voxelOccupancy)
end

return table.freeze({
	make = make,
	writeTile = writeTile,
	coastDistance = coastDistance,
	TileSize = TILE,
})
