--!strict

type Point = { x: number, y: number, z: number }
type Section = {
	a: Point,
	b: Point,
	width: number,
	margin: number,
	walk: number,
	verge: number,
	length: number,
	bridge: boolean,
}
type Road = {
	id: string,
	from: string,
	to: string,
	kind: string,
	bridge: boolean,
	length: number,
	segments: { Section },
	maxGrade: number,
	minRadius: number,
}
type Pad = {
	id: string,
	kind: string,
	district: string,
	x: number,
	y: number,
	z: number,
	width: number,
	depth: number,
}
type District = { x0: number, x1: number, z0: number, z1: number, low: number, high: number }
type Layout = { read Pads: { Pad }, read Lots: { Pad }, read Districts: { [string]: District } }
type Native = {
	Instance: typeof(Instance),
	Vector3: typeof(Vector3),
	CFrame: typeof(CFrame),
	Color3: typeof(Color3),
	Enum: typeof(Enum),
}

type Height = (number, number) -> (number, string)

local function build(
	native: Native,
	parent: Instance,
	layout: Layout,
	roads: { Road },
	sample: Height,
	nearest: (Section, number, number) -> (number, number),
	gradeGround: (Height, Instance) -> Height
)
	local new = native.Instance.new
	local v = native.Vector3.new
	local cf = native.CFrame.new
	local rgb = native.Color3.fromRGB
	local material = native.Enum.Material
	local shape = native.Enum.PartType
	local palette = {
		road = rgb(147, 130, 127),
		path = rgb(193, 179, 164),
		trail = rgb(143, 119, 98),
		grass = rgb(101, 119, 93),
		stone = rgb(156, 151, 143),
		edge = rgb(126, 116, 111),
		trunk = rgb(83, 62, 67),
		leaves = {
			rgb(88, 106, 80),
			rgb(103, 119, 87),
			rgb(83, 102, 83),
			rgb(106, 62, 72),
			rgb(125, 72, 83),
		},
	}

	local function model(container: Instance?, name: string): Model
		local group = new("Model") :: Model
		group.Name = name
		group.Parent = container
		return group
	end

	local function part(
		container: Instance,
		name: string,
		size: Vector3,
		pose: CFrame,
		color: Color3,
		surface: Enum.Material,
		solid: boolean?,
		form: Enum.PartType?
	): Part
		local object = new("Part") :: Part
		object.Name = name
		object.Anchored = true
		object.Shape = form or shape.Block
		object.Size = size
		object.CFrame = pose
		object.Color = color
		object.Material = surface
		object.CanCollide = solid == true
		object.CanTouch = false
		object.CanQuery = solid == true
		object.CastShadow = solid == true and name == "StonePier"
		object.TopSurface = native.Enum.SurfaceType.Smooth
		object.BottomSurface = native.Enum.SurfaceType.Smooth
		object.Parent = container
		return object
	end

	local island = model(nil, "DarlingKingdomIsland")
	local roadModels = model(island, "Circulation")
	local bridgeModels = model(island, "Bridges")
	for _, road in roads do
		local group = model(if road.bridge then bridgeModels else roadModels, road.id)
		group:SetAttribute("SurfaceLength", math.floor(road.length + 0.5))
		for _, section in road.segments do
			local a = v(section.a.x, section.a.y, section.a.z)
			local b = v(section.b.x, section.b.y, section.b.z)
			local line = native.CFrame.lookAt((a + b) / 2, b)
			local width = section.margin * 2
			-- The panels overlap by three studs at both ends. At the maximum
			-- 11-degree chord turn this also covers the outer sidewalk corners.
			local length = (b - a).Magnitude + 6
			if section.walk > 0 then
				part(
					group,
					"Roadbed",
					v(width, 5.4, length),
					line * cf(0, -2.82, 0),
					if road.bridge then palette.stone else palette.grass,
					if road.bridge then material.Slate else material.Ground,
					true
				)
				part(
					group,
					"Carriageway",
					v(section.width, 0.48, length),
					line * cf(0, -0.24, 0),
					palette.road,
					material.Cobblestone,
					true
				)
				local offset = section.width / 2 + section.verge + section.walk / 2
				for _, side in { -1, 1 } do
					part(
						group,
						"Sidewalk",
						v(section.walk, 0.4, length),
						line * cf(side * offset, -0.1, 0),
						palette.path,
						material.Limestone,
						true
					)
					if road.bridge then
						part(
							group,
							"Parapet",
							v(1.5, 3.2, length),
							line * cf(side * (section.margin + 0.75), 1.1, 0),
							palette.stone,
							material.Limestone,
							true
						)
					end
				end
			else
				local trail = road.kind == "trail"
				part(
					group,
					if trail then "WoodlandPath" else "PedestrianPath",
					v(section.width, 5.0, length),
					line * cf(0, -2.5, 0),
					if trail then palette.trail else palette.path,
					if trail then material.Ground else material.Limestone,
					true
				)
			end
		end
		if road.bridge then
			local a = road.segments[1].a
			local b = road.segments[#road.segments].b
			for _, fraction in { 0.23, 0.77 } do
				local x, z = a.x + (b.x - a.x) * fraction, a.z + (b.z - a.z) * fraction
				local base, top = sample(x, z) - 6, a.y - 2
				local yaw = native.CFrame.lookAt(v(x, 0, z), v(x + b.x - a.x, 0, z + b.z - a.z))
				part(
					group,
					"StonePier",
					v(28, top - base, 7),
					cf(x, (base + top) / 2, z) * yaw.Rotation,
					palette.edge,
					material.Slate,
					true
				)
			end
		end
	end

	local districts = model(island, "DistrictReservations")
	local districtModels: { [string]: Model } = {}
	for name, district in layout.Districts do
		local group = model(districts, name)
		group:SetAttribute("WestX", district.x0)
		group:SetAttribute("EastX", district.x1)
		group:SetAttribute("NorthZ", district.z0)
		group:SetAttribute("SouthZ", district.z1)
		districtModels[name] = group
	end

	local function placePad(pad: Pad, isLot: boolean)
		local group = model(districtModels[pad.district], pad.id)
		if pad.id == "MarketSquare" then
			-- Keep the small spawn surface available even while other models stream.
			group.ModelStreamingMode = native.Enum.ModelStreamingMode.Persistent
		end
		group:SetAttribute("Use", pad.kind)
		group:SetAttribute("CentreX", pad.x)
		group:SetAttribute("CentreZ", pad.z)
		group:SetAttribute("GradeY", pad.y)
		group:SetAttribute("Width", pad.width)
		group:SetAttribute("Depth", pad.depth)
		if
			pad.kind == "square"
			or pad.kind == "quay"
			or pad.kind == "parking"
			or pad.kind == "event"
		then
			local green = pad.kind == "event"
			part(
				group,
				"FinishedSurface",
				v(pad.width, 5.4, pad.depth),
				cf(pad.x, pad.y - 2.82, pad.z),
				if green then palette.grass else palette.path,
				if green then material.Grass else material.Limestone,
				true
			)
			if pad.kind == "parking" then
				for index = 1, 6 do
					local x = pad.x - 41 + index * 12
					part(
						group,
						"BayDivider",
						v(0.65, 0.12, 29),
						cf(x, pad.y - 0.05, pad.z - 19),
						palette.edge,
						material.Slate
					)
				end
			end
		else
			-- Low survey stones mark an open reservation without blocking later doors.
			local marker = if isLot then 1.5 else 4.5
			for _, sx in { -1, 1 } do
				for _, sz in { -1, 1 } do
					local x, z =
						pad.x + sx * (pad.width / 2 - marker), pad.z + sz * (pad.depth / 2 - marker)
					local height = sample(x, z)
					part(
						group,
						"BoundaryStone",
						v(marker, 0.6, marker),
						cf(x, height + 0.25, z),
						palette.edge,
						material.Limestone
					)
				end
			end
		end
	end

	for _, pad in layout.Pads do
		placePad(pad, false)
	end
	for _, lot in layout.Lots do
		placePad(lot, true)
	end

	local ground = gradeGround(sample, island)
	local landscaping = model(island, "Landscaping")
	local grove = model(landscaping, "ForbiddenForest")
	local woodland = layout.Districts.ForbiddenForest
	local clumps = model(landscaping, "CoastAndDistricts")
	local reserved: { Pad } = table.clone(layout.Pads)
	for _, lot in layout.Lots do
		table.insert(reserved, lot)
	end
	local function canPlant(x: number, z: number, y: number): boolean
		if y < 12 or (math.abs(x) < 91 and z >= -434 and z <= 825) then
			return false
		end
		for _, pad in reserved do
			if
				math.abs(x - pad.x) < pad.width / 2 + 12
				and math.abs(z - pad.z) < pad.depth / 2 + 12
			then
				return false
			end
		end
		for _, road in roads do
			for _, segment in road.segments do
				if nearest(segment, x, z) < segment.margin + 14 then
					return false
				end
			end
		end
		return true
	end

	local function branch(group: Model, name: string, origin: Vector3, tip: Vector3, width: number)
		part(
			group,
			name,
			v(width, width, (tip - origin).Magnitude),
			native.CFrame.lookAt((origin + tip) / 2, tip),
			palette.trunk,
			material.Wood
		)
	end

	local function tree(
		group: Model,
		x: number,
		y: number,
		z: number,
		size: number,
		color: Color3,
		dense: boolean,
		turn: number
	)
		local base = cf(x, y - 1.6, z) * native.CFrame.Angles(0, turn, 0)
		local function at(a: number, b: number, c: number): Vector3
			return base:PointToWorldSpace(v(a * size, b * size, c * size))
		end
		branch(group, "Trunk", at(0, 0, 0), at(0.06, 0.87, 0), size * 0.108)
		branch(group, "Branch", at(0.01, 0.38, 0), at(-0.34, 0.75, 0.08), size * 0.064)
		if not dense then
			branch(group, "Branch", at(0.02, 0.50, 0), at(0.34, 0.80, -0.09), size * 0.057)
		end

		-- Offset the angular boughs in height and azimuth to leave gaps for the
		-- exposed branch tips. Dark lower layers give the crown a readable edge.
		local spread = if dense then 0.84 else 1
		for index, layer in
			{
				{ -0.21, 0.77, 0.08, 0.62, 0.40 },
				{ 0.24, 0.86, -0.08, 0.56, 0.45 },
				{ 0.03, 1.02, 0.04, 0.53, 0.51 },
			}
		do
			local tone = color:Lerp(
				if index == 1 then palette.trunk else rgb(151, 141, 124),
				if index == 1 then 0.23 else index * 0.045
			)
			part(
				group,
				"FoliageLayer",
				v(size * layer[4] * spread, size * layer[5], size * layer[4] * 0.88 * spread),
				base
					* cf(layer[1] * size, layer[2] * size, layer[3] * size)
					* native.CFrame.Angles(0, index * 2.05, (index - 2) * 0.14),
				tone,
				material.SmoothPlastic,
				false,
				if dense or index == 3 then shape.CornerWedge else shape.Wedge
			)
		end
	end

	local scrub = model(landscaping, "ScrubAndStone")
	for gx = -21, 21 do
		for gz = -22, 22 do
			local x = gx * 65 + math.noise(gx * 0.63, gz * 0.28, 2.13) * 48
			local z = gz * 65 + math.noise(gz * 0.63, gx * 0.28, 7.31) * 48
			local forest = x > woodland.x0
				and x < woodland.x1 - 16
				and z > woodland.z0
				and z < woodland.z1
			local density = math.noise(gx * 0.118, gz * 0.124, 0.31)
			local y, surface = ground(x, z)
			if
				(surface == "Grass" or surface == "Slate" or surface == "Rock")
				and canPlant(x, z, y)
			then
				local season = math.noise(gx * 0.199, gz * 0.231, 3.82)
				local tint = if season > 0.10
					then (if density > 0.28 then 5 else 4)
					else 1 + (math.abs(gx + gz * 3) % 3)
				local turn = math.abs(gx * 11 + gz * 17) % 23
				if surface == "Grass" and density > (if forest then -0.27 else 0.25) then
					tree(
						if forest then grove else clumps,
						x,
						y,
						z,
						(if forest then 23 else 18) + 11 * season,
						palette.leaves[tint],
						forest,
						turn
					)
				elseif
					(surface ~= "Grass" and season > -0.10)
					or (surface == "Grass" and density > 0.055 and season < -0.11)
				then
					local size = (if surface == "Grass" then 5 else 9) + 7 * (season + 0.5)
					part(
						scrub,
						"Outcrop",
						v(size, size * 0.66, size * 0.84),
						cf(x, y - 0.6, z) * native.CFrame.Angles(0.15, turn, -0.12),
						palette.edge:Lerp(palette.stone, season + 0.5),
						material.Slate,
						false,
						shape.CornerWedge
					)
				elseif surface == "Grass" and density > 0.12 then
					part(
						scrub,
						"Briar",
						v(6, 3.8, 5.5),
						cf(x, y + 0.7, z) * native.CFrame.Angles(0, turn, 0),
						palette.leaves[tint],
						material.SmoothPlastic,
						false,
						shape.CornerWedge
					)
					if tint >= 4 or forest then
						part(
							scrub,
							"Briar",
							v(4.2, 3.1, 4.5),
							cf(x + 2, y + 0.8, z - 1) * native.CFrame.Angles(0.14, turn + 2.4, 0),
							palette.leaves[tint]:Lerp(palette.grass, 0.24),
							material.SmoothPlastic,
							false,
							shape.Wedge
						)
					end
				end
			end
		end
	end

	island.Parent = parent
	return island
end

return table.freeze({ build = build })
