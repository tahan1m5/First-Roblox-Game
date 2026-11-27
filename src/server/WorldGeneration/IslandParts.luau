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

local function build(
	native: Native,
	parent: Instance,
	layout: Layout,
	roads: { Road },
	sample: (number, number) -> (number, string),
	nearest: (Section, number, number) -> (number, number)
)
	local new = native.Instance.new
	local v = native.Vector3.new
	local cf = native.CFrame.new
	local rgb = native.Color3.fromRGB
	local material = native.Enum.Material
	local shape = native.Enum.PartType
	local palette = {
		road = rgb(151, 137, 125),
		path = rgb(185, 172, 151),
		trail = rgb(143, 119, 98),
		grass = rgb(102, 115, 83),
		stone = rgb(156, 151, 143),
		edge = rgb(126, 116, 111),
		trunk = rgb(106, 81, 75),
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
		object.CastShadow = solid == true and size.Y > 4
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
					v(width, 3.5, length),
					line * cf(0, -1.87, 0),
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
					v(section.width, 3.1, length),
					line * cf(0, -1.55, 0),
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
				v(pad.width, 3, pad.depth),
				cf(pad.x, pad.y - 1.62, pad.z),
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

	local function tree(
		group: Model,
		x: number,
		y: number,
		z: number,
		size: number,
		color: Color3,
		dense: boolean
	)
		part(
			group,
			"Trunk",
			v(size * 0.12, size * 0.68, size * 0.13),
			cf(x, y + size * 0.28, z) * native.CFrame.Angles(0, 0, -0.09),
			palette.trunk,
			material.Wood
		)
		part(
			group,
			"Canopy",
			v(size * 0.83, size * (if dense then 0.92 else 0.59), size * 0.78),
			cf(x + size * 0.06, y + size * 0.69, z),
			color,
			material.SmoothPlastic,
			false,
			shape.Ball
		)
		part(
			group,
			"CanopyTip",
			v(size * 0.51, size * (if dense then 0.66 else 0.43), size * 0.47),
			cf(x - size * 0.21, y + size * 0.85, z - size * 0.07),
			color,
			material.SmoothPlastic,
			false,
			shape.Ball
		)
	end

	for gx = -27, 27 do
		for gz = -29, 29 do
			local x = gx * 45 + math.noise(gx * 0.63, gz * 0.28, 2.13) * 34
			local z = gz * 45 + math.noise(gz * 0.63, gx * 0.28, 7.31) * 34
			local forest = x > woodland.x0
				and x < woodland.x1 - 16
				and z > woodland.z0
				and z < woodland.z1
			local density = math.noise(gx * 0.118, gz * 0.124, 0.31)
			if density > (if forest then -0.31 else 0.20) then
				local y, surface = sample(x, z)
				if (surface == "Grass" or surface == "Slate") and canPlant(x, z, y) then
					local season = math.noise(gx * 0.199, gz * 0.231, 3.82)
					local tint = if season > 0.14
						then (if density > 0.31 then 5 else 4)
						else 1 + (math.abs(gx + gz * 3) % 3)
					tree(
						if forest then grove else clumps,
						x,
						y,
						z,
						(if forest then 23 else 17) + 9 * season,
						palette.leaves[tint],
						forest
					)
				end
			end
		end
	end

	island.Parent = parent
	return island
end

return table.freeze({ build = build })
