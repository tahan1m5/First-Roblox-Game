--!strict

-- Native constructors are injected so the exact same city can be inspected in Lune.
type Native = {
	Instance: typeof(Instance),
	Vector3: typeof(Vector3),
	Vector2: typeof(Vector2),
	CFrame: typeof(CFrame),
	Color3: typeof(Color3),
	Enum: typeof(Enum),
	UDim2: typeof(UDim2),
}

type Site = { id: number, x: number, z: number, side: string }
type Settings = {
	PlotWidth: number,
	PlotDepth: number,
	RowZ: { number },
	ArrivalZ: number,
}

local function build(native: Native, parent: Instance, settings: Settings, sites: { Site })
	local create = native.Instance.new
	local v = native.Vector3.new
	local cf = native.CFrame.new
	local rgb = native.Color3.fromRGB
	local enums = native.Enum
	local material = enums.Material
	local palette = {
		ink = rgb(30, 25, 39),
		road = rgb(54, 51, 62),
		stone = rgb(78, 67, 91),
		trim = rgb(119, 102, 130),
		gold = rgb(200, 160, 91),
		glow = rgb(255, 197, 105),
		mint = rgb(141, 220, 184),
		wood = rgb(69, 45, 57),
		grass = rgb(58, 75, 57),
		roof = rgb(58, 38, 77),
	}

	local function model(container: Instance?, name: string): Model
		local item = create("Model") :: Model
		item.Name = name
		item.Parent = container
		return item
	end

	local function part(
		container: Instance,
		name: string,
		size: Vector3,
		pose: CFrame,
		color: Color3,
		surface: Enum.Material,
		solid: boolean?,
		shape: Enum.PartType?
	): Part
		local item = create("Part") :: Part
		item.Name = name
		item.Anchored = true
		item.Size = size
		item.CFrame = pose
		item.Color = color
		item.Material = surface
		item.Shape = shape or enums.PartType.Block
		item.CanCollide = solid == true
		item.CanTouch = false
		item.CanQuery = solid == true
		item.CastShadow = solid == true
		item.TopSurface = enums.SurfaceType.Smooth
		item.BottomSurface = enums.SurfaceType.Smooth
		item.Parent = container
		return item
	end

	local function slab(
		container: Instance,
		name: string,
		x: number,
		z: number,
		width: number,
		depth: number,
		y: number,
		color: Color3,
		surface: Enum.Material
	)
		return part(container, name, v(width, 0.5, depth), cf(x, y, z), color, surface, true)
	end

	local function sign(
		container: Instance,
		name: string,
		pose: CFrame,
		width: number,
		height: number,
		words: string,
		color: Color3
	): TextLabel
		local board =
			part(container, name, v(width, height, 0.32), pose, palette.ink, material.Wood)
		local face = create("SurfaceGui") :: SurfaceGui
		face.Face = enums.NormalId.Front
		face.SizingMode = enums.SurfaceGuiSizingMode.FixedSize
		face.CanvasSize = native.Vector2.new(math.floor(width * 35), math.floor(height * 35))
		face.LightInfluence = 0.2
		face.MaxDistance = 105
		face.Parent = board

		local label = create("TextLabel") :: TextLabel
		label.Name = "Lettering"
		label.Size = native.UDim2.fromScale(0.94, 0.9)
		label.Position = native.UDim2.fromScale(0.03, 0.05)
		label.BackgroundTransparency = 1
		label.Text = words
		label.TextColor3 = color
		label.Font = enums.Font.Antique
		label.TextScaled = true
		label.TextWrapped = true
		label.Parent = face
		return label
	end

	local function lamp(
		container: Instance,
		x: number,
		z: number,
		color: Color3,
		lightEnabled: boolean
	)
		local fixture = model(container, "WispLamp")
		part(fixture, "Pedestal", v(2, 0.6, 2), cf(x, 0.5, z), palette.stone, material.Slate)
		part(fixture, "Post", v(0.6, 7, 0.6), cf(x, 4, z), palette.ink, material.Metal)
		part(fixture, "CageBase", v(1.8, 0.35, 1.8), cf(x, 7.65, z), palette.gold, material.Metal)
		for _, offset in { -0.77, 0.77 } do
			part(
				fixture,
				"CageBar",
				v(0.12, 1.5, 0.12),
				cf(x + offset, 8.4, z),
				palette.gold,
				material.Metal
			)
		end
		local flame = part(
			fixture,
			"Wisp",
			v(1.4, 1.4, 1.4),
			cf(x, 8.25, z),
			color,
			material.Neon,
			false,
			enums.PartType.Ball
		)
		part(fixture, "Cap", v(2.2, 0.25, 2.2), cf(x, 9.15, z), palette.roof, material.Slate)
		if lightEnabled then
			local light = create("PointLight") :: PointLight
			light.Color = color
			light.Range = 16
			light.Brightness = 1.15
			light.Shadows = false
			light.Parent = flame
		end
	end

	local function tree(container: Instance, x: number, z: number, turn: number, color: Color3)
		local item = model(container, "CrookedTree")
		local pose = cf(x, 0, z) * native.CFrame.Angles(0, turn, 0)
		local function branch(start: Vector3, tip: Vector3, width: number)
			local from = pose:PointToWorldSpace(start)
			local to = pose:PointToWorldSpace(tip)
			part(
				item,
				"Wood",
				v(width, width, (to - from).Magnitude),
				native.CFrame.lookAt((from + to) / 2, to),
				palette.wood,
				material.Wood
			)
		end
		branch(v(0, 0, 0), v(0.6, 5, 0), 1.6)
		branch(v(0.6, 5, 0), v(-1.2, 9.5, 0), 1.15)
		branch(v(0.3, 4, 0), v(3.5, 7.5, 0.6), 0.7)
		branch(v(-1, 7.5, 0), v(-4.2, 10.3, -0.9), 0.6)
		for _, leaf in { { -2.1, 10.7, 0, 5.5 }, { -4.7, 10.3, -1, 4 }, { 3.8, 8.1, 0.8, 4.5 } } do
			part(
				item,
				"Crown",
				v(leaf[4], leaf[4] * 0.73, leaf[4]),
				pose * cf(leaf[1], leaf[2], leaf[3]),
				color,
				material.SmoothPlastic,
				false,
				enums.PartType.Ball
			)
		end
	end

	local function storefront(
		container: Instance,
		name: string,
		x: number,
		z: number,
		turn: number,
		wall: Color3,
		accent: Color3,
		floors: number
	)
		local item = model(container, name)
		local origin = cf(x, 0, z) * native.CFrame.Angles(0, turn, 0)
		local height = 12 + floors * 5
		local function detail(
			label: string,
			size: Vector3,
			offset: CFrame,
			color: Color3,
			surface: Enum.Material,
			solid: boolean?
		)
			return part(item, label, size, origin * offset, color, surface, solid)
		end
		detail(
			"Foundation",
			v(24, 1.4, 21),
			cf(0, 0.7, 0),
			palette.stone,
			material.Cobblestone,
			true
		)
		detail("Masonry", v(22, height, 19), cf(0, height / 2, 0), wall, material.Brick, true)
		for _, columnX in { -10.5, 10.5 } do
			detail(
				"Pilaster",
				v(1.1, height, 0.65),
				cf(columnX, height / 2, -9.7),
				palette.trim,
				material.Slate
			)
		end
		detail("Cornice", v(23, 1.1, 20), cf(0, height, 0), palette.ink, material.Slate)
		detail("Loft", v(14, 3.2, 18), cf(0, height + 1.1, 0), wall, material.Brick)
		detail(
			"RoofWest",
			v(14, 1.1, 22),
			cf(-5.45, height + 3.5, 0) * native.CFrame.Angles(0, 0, math.rad(29)),
			palette.roof,
			material.Slate
		)
		detail(
			"RoofEast",
			v(14, 1.1, 22),
			cf(5.45, height + 3.8, 0) * native.CFrame.Angles(0, 0, math.rad(-31)),
			palette.roof,
			material.Slate
		)
		detail(
			"Chimney",
			v(2.7, 6, 2.5),
			cf(6.1, height + 4.7, 4.5) * native.CFrame.Angles(0, 0, math.rad(9)),
			palette.wood,
			material.Brick
		)
		detail("DoorFrame", v(4.8, 7.4, 0.7), cf(0, 3.9, -9.7), palette.ink, material.WoodPlanks)
		detail("Door", v(3.7, 6.5, 0.44), cf(0, 3.5, -10.05), palette.wood, material.WoodPlanks)
		detail("Knob", v(0.35, 0.35, 0.25), cf(1.2, 3.3, -10.36), palette.gold, material.Metal)
		for floor = 1, floors do
			local y = if floor == 1 then 5 else 8 + floor * 4.3
			for _, windowX in { -6.4, 6.4 } do
				detail(
					"WindowFrame",
					v(4.4, 5.4, 0.6),
					cf(windowX, y, -9.7),
					palette.ink,
					material.Wood
				)
				detail("Window", v(3.45, 4.5, 0.26), cf(windowX, y, -10.08), accent, material.Neon)
				detail(
					"MullionV",
					v(0.25, 4.5, 0.16),
					cf(windowX, y, -10.25),
					palette.wood,
					material.Wood
				)
				detail(
					"MullionH",
					v(3.6, 0.27, 0.16),
					cf(windowX, y + 0.45, -10.25),
					palette.wood,
					material.Wood
				)
				detail(
					"Sill",
					v(5, 0.42, 0.95),
					cf(windowX, y - 2.65, -10.02),
					palette.trim,
					material.Slate
				)
			end
		end
		sign(item, "ShopSign", origin * cf(0, 9.65, -10.3), 16.8, 3.2, name, palette.gold)
		return item
	end

	local city = model(nil, "MonsterCity")
	local terrain = model(city, "Streets")
	slab(terrain, "CityBase", 0, 0, 272, 264, -0.3, palette.grass, material.Ground)
	slab(terrain, "MainSidewalk", 0, 0, 29, 256, -0.05, palette.stone, material.Cobblestone)
	slab(terrain, "MainRoad", 0, 0, 17, 256, 0.04, palette.road, material.Cobblestone)
	for row, z in settings.RowZ do
		slab(terrain, "Crosswalk", 0, z, 171, 15, 0.12, palette.stone, material.Cobblestone)
		slab(terrain, "CrossStreet", 0, z, 169, 9, 0.22, palette.road, material.Cobblestone)
		for _, x in { -15, 15 } do
			lamp(terrain, x, z + 9, palette.mint, z == 0)
		end
		if sites[row * 2 - 1] then
			local left = ("%02d"):format(row * 2 - 1)
			local right = if sites[row * 2] then ("  |  %02d EAST →"):format(row * 2) else ""
			sign(
				terrain,
				"HotelDirections",
				cf(11, 2.3, z + 7) * native.CFrame.Angles(0, math.pi, 0),
				8.5,
				1.9,
				"← WEST " .. left .. right,
				palette.gold
			)
		end
	end
	for _, x in { -43, 43 } do
		slab(terrain, "ShopPromenade", x, 0, 28, 118, -0.05, palette.stone, material.Cobblestone)
		for _, shopZ in { -32, 34 } do
			slab(
				terrain,
				"ShopApproach",
				x / 2,
				shopZ,
				15,
				6,
				0.03,
				palette.trim,
				material.Cobblestone
			)
		end
	end

	local perimeter = model(city, "CityBoundary")
	for _, side in { -1, 1 } do
		part(
			perimeter,
			"SideWall",
			v(2, 2.7, 260),
			cf(side * 135, 1.35, 0),
			palette.stone,
			material.Cobblestone,
			true
		)
		part(
			perimeter,
			"EndWall",
			v(268, 2.7, 2),
			cf(0, 1.35, side * 130),
			palette.stone,
			material.Cobblestone,
			true
		)
		for _, offset in { -95, -48, 0, 48, 95 } do
			part(
				perimeter,
				"SidePillar",
				v(2.75, 4.1, 2.75),
				cf(side * 135, 2.05, offset),
				palette.ink,
				material.Slate
			)
			part(
				perimeter,
				"EndPillar",
				v(2.75, 4.1, 2.75),
				cf(offset, 2.05, side * 130),
				palette.ink,
				material.Slate
			)
		end
	end

	local plaza = model(city, "MoonwellPlaza")
	local horizontal = native.CFrame.Angles(0, 0, math.pi / 2)
	part(
		plaza,
		"PlazaCircle",
		v(0.6, 39, 39),
		cf(0, 0.22, 0) * horizontal,
		palette.trim,
		material.Cobblestone,
		true,
		enums.PartType.Cylinder
	)
	part(
		plaza,
		"FountainRim",
		v(1.3, 10.8, 10.8),
		cf(0, 1.03, 0) * horizontal,
		palette.ink,
		material.Slate,
		true,
		enums.PartType.Cylinder
	)
	part(
		plaza,
		"Moonwater",
		v(0.27, 9.4, 9.4),
		cf(0, 1.75, 0) * horizontal,
		palette.mint,
		material.Neon,
		false,
		enums.PartType.Cylinder
	)
	part(plaza, "Pedestal", v(1.7, 3.2, 1.7), cf(0, 3.1, 0), palette.stone, material.Slate)
	part(
		plaza,
		"Moon",
		v(3.2, 3.2, 3.2),
		cf(0, 5.2, 0),
		palette.glow,
		material.Neon,
		false,
		enums.PartType.Ball
	)
	for _, x in { -13.5, 13.5 } do
		part(
			plaza,
			"BenchSeat",
			v(5.6, 0.45, 1.4),
			cf(x, 1.4, 5),
			palette.wood,
			material.WoodPlanks
		)
		for _, offset in { -1.9, 1.9 } do
			part(
				plaza,
				"BenchLeg",
				v(0.46, 1.3, 1.3),
				cf(x + offset, 0.9, 5),
				palette.ink,
				material.Metal
			)
		end
	end
	sign(
		plaza,
		"PlazaSign",
		cf(0, 2.6, 12.6) * native.CFrame.Angles(0, math.pi, 0),
		8,
		1.8,
		"MOONWELL PLAZA",
		palette.gold
	)

	local shops = model(city, "Shops")
	storefront(
		shops,
		"Crooked Cabinet Furniture",
		-43,
		-32,
		-math.pi / 2,
		rgb(111, 61, 92),
		palette.glow,
		2
	)
	storefront(
		shops,
		"Moss & Mortar Hardware",
		43,
		-32,
		math.pi / 2,
		rgb(64, 105, 93),
		palette.mint,
		1
	)
	storefront(
		shops,
		"Second Shift Hiring Agency",
		-43,
		34,
		-math.pi / 2,
		rgb(111, 76, 62),
		palette.glow,
		1
	)
	storefront(shops, "Bellwether House", 43, 34, math.pi / 2, rgb(90, 73, 112), palette.glow, 2)

	local arrival = model(city, "ArrivalSquare")
	local z = settings.ArrivalZ
	slab(arrival, "ArrivalPaving", 0, z, 42, 28, 0.15, palette.stone, material.Cobblestone)
	for _, x in { -10.6, 10.6 } do
		part(arrival, "GateFoot", v(4.2, 1.2, 4.2), cf(x, 0.6, z - 9), palette.ink, material.Slate)
		part(
			arrival,
			"GateColumn",
			v(2.4, 10.5, 2.7),
			cf(x, 5.4, z - 9) * native.CFrame.Angles(0, 0, math.rad(x / 3)),
			palette.stone,
			material.Slate,
			true
		)
		part(arrival, "GateCap", v(4, 0.8, 4), cf(x, 10.8, z - 9), palette.ink, material.Slate)
		part(
			arrival,
			"GateOrb",
			v(2.4, 2.4, 2.4),
			cf(x, 12, z - 9),
			palette.mint,
			material.Neon,
			false,
			enums.PartType.Ball
		)
	end
	part(arrival, "GateLintel", v(23, 3.2, 2.1), cf(0, 10, z - 9), palette.roof, material.Slate)
	sign(
		arrival,
		"Welcome",
		cf(0, 10, z - 7.74) * native.CFrame.Angles(0, math.pi, 0),
		18,
		2.8,
		"MONSTER CITY",
		palette.gold
	)
	sign(
		arrival,
		"PlazaDirection",
		cf(0, 2.4, z + 9),
		11,
		2.3,
		"CITY ARRIVALS  /  PLAZA NORTH",
		palette.mint
	)
	for _, x in { -16, 16 } do
		lamp(arrival, x, z - 2, palette.glow, true)
	end

	local gardens = model(city, "Gardens")
	for index, location in
		{
			{ -25, 97 },
			{ 25, 97 },
			{ -68, 56 },
			{ 67, 53 },
			{ -72, -54 },
			{ 69, -54 },
			{ -28, -105 },
			{ 27, -103 },
			{ 63, 104 },
			{ -63, 106 },
		}
	do
		local foliage = if index % 2 == 0 then rgb(98, 65, 116) else rgb(77, 102, 72)
		tree(gardens, location[1], location[2], index * 0.82, foliage)
	end

	local plots = model(city, "HotelPlots")
	local markers: { [number]: { model: Model, label: TextLabel } } = {}
	for _, site in sites do
		local x, plotZ = site.x, site.z
		local inward = if x > 0 then -1 else 1
		local plot = model(plots, ("HotelPlot%02d"):format(site.id))
		plot:SetAttribute("PlotId", site.id)
		plot:SetAttribute("PlotSide", site.side)
		plot:SetAttribute("OwnerUserId", 0)
		slab(
			plot,
			"BuildPad",
			x,
			plotZ,
			settings.PlotWidth,
			settings.PlotDepth,
			0.18,
			palette.grass,
			material.Grass
		)
		slab(
			plot,
			"FoundationOutline",
			x,
			plotZ,
			settings.PlotWidth - 8,
			settings.PlotDepth - 8,
			0.25,
			palette.stone,
			material.Slate
		)
		slab(
			plot,
			"FutureHotelFootprint",
			x,
			plotZ,
			settings.PlotWidth - 12,
			settings.PlotDepth - 12,
			0.33,
			rgb(111, 96, 97),
			material.Slate
		)
		local edge = x + inward * (settings.PlotWidth / 2)
		slab(
			plot,
			"EntrancePath",
			edge + inward * 1.5,
			plotZ,
			9,
			7,
			0.3,
			palette.trim,
			material.Cobblestone
		)
		for _, offset in { -6, 6 } do
			part(
				plot,
				"Gatepost",
				v(0.95, 3.7, 0.95),
				cf(edge, 2, plotZ + offset),
				palette.ink,
				material.Slate
			)
			part(
				plot,
				"Finial",
				v(1.4, 0.4, 1.4),
				cf(edge, 3.95, plotZ + offset),
				palette.gold,
				material.Metal
			)
		end
		local label = sign(
			plot,
			"PlotSign",
			cf(edge - inward * 0.5, 2.85, plotZ + 9.5)
				* native.CFrame.Angles(0, -inward * math.pi / 2, 0),
			8,
			2.5,
			("HOTEL %02d\nAVAILABLE"):format(site.id),
			palette.gold
		)
		markers[site.id] = { model = plot, label = label }
	end
	city.Parent = parent
	return city, markers
end

return table.freeze({ build = build })
