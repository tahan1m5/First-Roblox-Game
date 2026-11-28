-- Static native scenery baked with the island, with no Roblox asset IDs.
local r = require("@lune/roblox")
local I, V, C, E = r.Instance, r.Vector3, r.CFrame, r.Enum
local stone = r.Color3.fromRGB(199, 181, 170)
local pale = r.Color3.fromRGB(230, 211, 191)
local slate = r.Color3.fromRGB(75, 72, 84)
local brass = r.Color3.fromRGB(174, 135, 78)
local wine = r.Color3.fromRGB(117, 59, 78)
local green = r.Color3.fromRGB(74, 103, 76)
local function build(place)
	local island = place.Workspace.DarlingKingdomIsland
	local floor = island.DistrictReservations.CommonerVillage.MarketSquare.FinishedSurface
	local y = floor.CFrame.Position.Y + floor.Size.Y / 2
	floor.Material = E.Material.Cobblestone
	floor.Color = r.Color3.fromRGB(164, 149, 146)
	local court = I.new("Model")
	court.Name = "MarketArtCourt"
	court.ModelStreamingMode = E.ModelStreamingMode.Atomic
	court.Parent = island
	local count = 0
	local function part(parent, name, position, size, color, material, shape, collide, yaw)
		local p = I.new("Part")
		p.Name = name
		p.Anchored = true
		p.CanCollide = collide == true
		p.CanTouch = false
		p.CanQuery = collide == true
		p.Size = size
		p.CFrame = C.new(position) * C.Angles(0, math.rad(yaw or 0), 0)
		p.Color = color
		p.Material = material or E.Material.SmoothPlastic
		p.Shape = shape or E.PartType.Block
		p.TopSurface = E.SurfaceType.Smooth
		p.BottomSurface = E.SurfaceType.Smooth
		p.CastShadow = collide == true or name == "Crown"
		p.Parent = parent
		count += 1
		return p
	end
	local function block(parent, name, x, h, z, sx, sy, sz, color, material, collide, yaw)
		return part(
			parent,
			name,
			V.new(x, y + h, z),
			V.new(sx, sy, sz),
			color,
			material,
			nil,
			collide,
			yaw
		)
	end
	local function cylinder(parent, name, x, h, z, radius, thick, color, material, collide)
		return part(
			parent,
			name,
			V.new(x, y + h, z),
			V.new(radius * 2, thick, radius * 2),
			color,
			material,
			E.PartType.Cylinder,
			collide
		)
	end
	local function ring(parent, name, x, h, z, radius, segments, color, width)
		for i = 1, segments do
			local a = (i - 0.5) * math.pi * 2 / segments
			block(
				parent,
				name,
				x + radius * math.sin(a),
				h,
				z + radius * math.cos(a),
				width or 0.5,
				0.18,
				2 * radius * math.sin(math.pi / segments) - 0.12,
				color,
				E.Material.Marble,
				false,
				math.deg(a)
			)
		end
	end
	local function beam(parent, name, a, b, width, color)
		local p = part(
			parent,
			name,
			(a + b) / 2,
			V.new(width, width, (b - a).Magnitude),
			color,
			E.Material.Wood
		)
		local up = if math.abs((b - a).Unit.Y) > 0.99 then V.xAxis else V.yAxis
		p.CFrame = C.lookAt((a + b) / 2, b, up)
	end
	-- Fan setts use shallow noncolliding courses on the continuous square floor.
	local paving = I.new("Model")
	paving.Name = "FanSetts"
	paving.Parent = court
	for row = 0, 4 do
		for col = 0, 5 do
			for step = 1, 5 do
				local angle = (step - 3) * 13
				local x = 24 + col * 9 + (row % 2) * 4
				local z = 800 + row * 8
				block(
					paving,
					"InsetSett",
					x + math.sin(math.rad(angle)) * 3,
					0.045,
					z + math.cos(math.rad(angle)) * 2.5,
					1.25,
					0.08,
					4.2,
					if (row + col + step) % 4 == 0 then pale else stone,
					E.Material.Cobblestone,
					false,
					angle
				)
			end
		end
	end
	ring(court, "CourtBorder", 47, 0.09, 816, 10.5, 24, pale, 0.6)
	ring(court, "OuterBorder", 47, 0.08, 816, 17, 28, slate, 0.4)
	local f = I.new("Model")
	f.Name = "PalmetteFountain"
	f.Parent = court
	cylinder(f, "Foot", 47, 0.34, 816, 7.8, 0.68, slate, E.Material.Slate, true)
	cylinder(f, "BaseMoulding", 47, 0.73, 816, 7.45, 0.24, pale, E.Material.Marble, true)
	cylinder(f, "Basin", 47, 1.16, 816, 6.8, 0.7, stone, E.Material.Marble, true)
	cylinder(
		f,
		"StillWater",
		47,
		1.55,
		816,
		5.9,
		0.06,
		r.Color3.fromRGB(110, 154, 158),
		E.Material.Glass
	)
	ring(f, "BasinLip", 47, 1.6, 816, 6.72, 28, pale, 0.6)
	cylinder(f, "StemFoot", 47, 2.03, 816, 1.8, 0.86, slate, E.Material.Slate)
	cylinder(f, "FlutedStem", 47, 3.3, 816, 0.86, 2.35, pale, E.Material.Marble)
	for i = 1, 12 do
		local a = i * math.pi / 6
		cylinder(
			f,
			"Flute",
			47 + 0.76 * math.cos(a),
			3.3,
			816 + 0.76 * math.sin(a),
			0.11,
			2,
			stone,
			E.Material.Marble
		)
	end
	cylinder(f, "UpperBowl", 47, 4.6, 816, 3.35, 0.4, pale, E.Material.Marble)
	ring(f, "UpperLip", 47, 4.85, 816, 3.3, 20, stone, 0.4)
	cylinder(f, "Finial", 47, 5.55, 816, 0.58, 1.2, brass, E.Material.Metal)
	local function lantern(x, z)
		local m = I.new("Model")
		m.Name = "VictorianLantern"
		m.Parent = court
		cylinder(m, "Foot", x, 0.35, z, 0.85, 0.7, slate, E.Material.Metal)
		cylinder(m, "Post", x, 4.9, z, 0.22, 9.1, slate, E.Material.Metal)
		for j = 1, 3 do
			cylinder(m, "Collar", x, 1 + j * 2.4, z, 0.34, 0.14, brass, E.Material.Metal)
		end
		local lamp = block(
			m,
			"AmberGlass",
			x,
			10.75,
			z,
			1.25,
			1.7,
			1.25,
			r.Color3.fromRGB(247, 197, 139),
			E.Material.Glass
		)
		for dx = -1, 1, 2 do
			for dz = -1, 1, 2 do
				block(
					m,
					"IronMullion",
					x + dx * 0.61,
					10.75,
					z + dz * 0.61,
					0.12,
					1.8,
					0.12,
					slate,
					E.Material.Metal
				)
			end
		end
		for j = 0, 1 do
			block(m, "GiltBand", x, 9.82 + j * 1.85, z, 1.5, 0.14, 1.5, brass, E.Material.Metal)
		end
		for side = 1, 4 do
			local a = (side - 0.5) * math.pi / 2
			block(
				m,
				"RoofTile",
				x + math.cos(a) * 0.34,
				12,
				z + math.sin(a) * 0.34,
				0.9,
				0.5,
				1.3,
				slate,
				E.Material.Slate,
				false,
				math.deg(a) * 1
			)
		end
		cylinder(m, "Finial", x, 12.45, z, 0.2, 0.55, brass, E.Material.Metal)
		local light = I.new("PointLight")
		light.Color = r.Color3.fromRGB(255, 203, 145)
		light.Range = 18
		light.Brightness = 1.2
		light.Shadows = false
		light.Parent = lamp
	end
	lantern(25, 802)
	lantern(69, 802)
	local function bench(x, z, angle)
		local m = I.new("Model")
		m.Name = "CarvedBench"
		m.Parent = court
		local pose = C.new(x, y, z) * C.Angles(0, math.rad(angle), 0)
		local function element(name, dx, h, dz, sx, sy, sz, color)
			local p = block(m, name, 0, 0, 0, sx, sy, sz, color, E.Material.Wood)
			p.CFrame = pose * C.new(dx, h, dz)
		end
		element("Seat", 0, 1.5, 0, 7, 0.3, 2.1, stone)
		element("Trim", 0, 1.31, 0, 7.3, 0.16, 2.35, brass)
		element("Back", 0, 2.5, 0.93, 7, 0.3, 1.6, r.Color3.fromRGB(103, 72, 66))
		for dx = -3, 3, 6 do
			for dz = -0.7, 0.7, 1.4 do
				element("TurnedLeg", dx, 0.75, dz, 0.34, 1.5, 0.34, slate)
			end
		end
		for dx = -2, 2, 4 do
			element("BackFlute", dx, 2.5, 0.76, 0.16, 1.6, 0.16, brass)
		end
	end
	bench(33, 816, 90)
	bench(61, 816, -90)
	local function tree(x, z, burgundy, seed)
		local m = I.new("Model")
		m.Name = if burgundy then "WineBirch" else "GardenWillow"
		m.Parent = court
		local bark = if burgundy then pale else r.Color3.fromRGB(92, 69, 66)
		beam(m, "Trunk", V.new(x, y, z), V.new(x, y + 11, z), 1.2, bark)
		for side = 1, 6 do
			local a = side * math.pi / 3 + seed
			local tip = V.new(x + 7 * math.cos(a), y + 19 + (side % 3) * 2, z + 7 * math.sin(a))
			beam(m, "Branch", V.new(x, y + 10, z), tip, 0.38, bark)
			for layer = 1, 3 do
				local p = tip
					+ V.new(math.cos(a + layer) * 2, (layer - 2) * 2, math.sin(a + layer) * 2)
				part(
					m,
					"Crown",
					p,
					V.new(5.6, 6.6, 5),
					if burgundy
						then (if layer == 2 then wine else r.Color3.fromRGB(153, 79, 99))
						else green,
					E.Material.Grass,
					if burgundy then E.PartType.Wedge else E.PartType.CornerWedge,
					false,
					side * 37 + layer * 28
				)
			end
		end
	end
	tree(68, 829, true, 0.2)
	tree(26, 831, false, 0.6)
	local pots = I.new("Model")
	pots.Name = "RosePlanters"
	pots.Parent = court
	for _, spot in { { 24, 821 }, { 28, 826 }, { 31, 831 }, { 63, 831 }, { 68, 827 }, { 72, 820 } } do
		local x, z = spot[1], spot[2]
		cylinder(pots, "LimestonePot", x, 0.61, z, 1.3, 1.2, stone, E.Material.Marble)
		cylinder(pots, "PotLip", x, 1.24, z, 1.5, 0.17, pale, E.Material.Marble)
		for j = 1, 3 do
			local a = j * math.pi * 2 / 3 + x
			local tip = V.new(x + math.cos(a) * 0.75, y + 2.25, z + math.sin(a) * 0.75)
			beam(pots, "RoseCane", V.new(x, y + 1.2, z), tip, 0.14, green)
			part(
				pots,
				"RoseLeaf",
				tip,
				V.new(1.7, 1.1, 1),
				green,
				E.Material.Grass,
				E.PartType.Wedge
			)
			cylinder(
				pots,
				"RoseCup",
				tip.X,
				tip.Y - y + 0.45,
				tip.Z,
				0.5,
				0.3,
				if j % 2 == 0 then wine else r.Color3.fromRGB(181, 99, 116),
				E.Material.SmoothPlastic
			)
		end
	end
	-- A small roofed entrance frames the fountain from the village approach.
	local gate = I.new("Model")
	gate.Name = "GabledMarketArch"
	gate.Parent = court
	for _, z in { 795.5, 800.5 } do
		for _, x in { 40, 54 } do
			block(gate, "Plinth", x, 0.38, z, 2.2, 0.76, 2.2, slate, E.Material.Slate)
			block(gate, "LimestonePier", x, 4.2, z, 1.35, 7.7, 1.35, pale, E.Material.Marble)
			block(gate, "CarvedCapital", x, 8.15, z, 2.1, 0.55, 2.1, stone, E.Material.Marble)
		end
		for section = 1, 10 do
			local a = math.pi - (section - 1) * math.pi / 10
			local b = math.pi - section * math.pi / 10
			local p1 = V.new(47 + 7 * math.cos(a), y + 8 + 5 * math.sin(a), z)
			local p2 = V.new(47 + 7 * math.cos(b), y + 8 + 5 * math.sin(b), z)
			local arch = part(
				gate,
				"Voussoir",
				(p1 + p2) / 2,
				V.new(0.9, 0.9, (p2 - p1).Magnitude),
				pale,
				E.Material.Marble
			)
			arch.CFrame = C.lookAt((p1 + p2) / 2, p2)
		end
	end
	for _, x in { 39.5, 54.5 } do
		block(gate, "GiltSpandrel", x, 10, 798, 0.16, 2, 5.8, brass, E.Material.Metal)
	end
	block(gate, "Cornice", 47, 13.1, 798, 16.5, 0.42, 8, stone, E.Material.Marble)
	for side = -1, 1, 2 do
		local roof = block(
			gate,
			"LayeredSlateRoof",
			47 + side * 3.8,
			14.6,
			798,
			8.7,
			0.45,
			8.5,
			slate,
			E.Material.Slate
		)
		roof.CFrame = C.new(47 + side * 3.8, y + 14.6, 798) * C.Angles(0, 0, math.rad(-side * 20))
		block(gate, "GableEave", 47 + side * 7.5, 12.7, 798, 0.55, 0.6, 9, brass, E.Material.Metal)
	end
	block(gate, "Ridge", 47, 16.1, 798, 0.5, 0.55, 9, brass, E.Material.Metal)
	for _, z in { 794.4, 801.6 } do
		cylinder(gate, "BudFinial", 47, 16.4, z, 0.28, 0.9, brass, E.Material.Metal)
	end
	court:SetAttribute("PartCount", count)
	assert(count < 550, "Market art exceeds mobile part budget")
end
return build
