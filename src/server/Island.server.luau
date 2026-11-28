--!strict

local native = {
	Instance = Instance,
	CFrame = CFrame,
	Vector3 = Vector3,
	Region3 = Region3,
	Color3 = Color3,
	Enum = Enum,
}

local extent = 1536
local ocean = 4096
local stage = "initialization"

local function generateTerrain()
	local Layout = require(script.Parent.Config.IslandLayout)
	local Network = require(script.Parent.WorldGeneration.RoadNetwork)
	local TerrainPlan = require(script.Parent.WorldGeneration.IslandTerrain)
	local Clearance = require(script.Parent.WorldGeneration.SurfaceClearance)
	local size = TerrainPlan.TileSize
	local roads = Network.build(Layout)
	local sample = TerrainPlan.make(Layout, roads, Network.nearest)

	-- The build packages a persistent market floor and the roads. Generate
	-- them here only for a raw Rojo build or a Rojo sync session.
	local island = workspace:FindFirstChild("DarlingKingdomIsland")
	if not island then
		stage = "assembling static scenery"
		local Builder = require(script.Parent.WorldGeneration.IslandParts)
		island = Builder.build(
			native,
			workspace,
			Layout,
			roads,
			sample,
			Network.nearest,
			Clearance.forIsland
		)
	end

	local surfaces = Clearance.collect(island)
	sample = Clearance.protect(sample, surfaces)
	local terrain = workspace.Terrain
	local configured, problem = pcall(function()
		terrain.WaterColor = Color3.fromRGB(53, 88, 109)
		terrain.WaterTransparency = 0.33
		terrain.WaterReflectance = 0.14
		terrain.WaterWaveSize = 0.13
		terrain.Decoration = false
		terrain:SetMaterialColor(Enum.Material.Grass, Color3.fromRGB(108, 125, 96))
		terrain:SetMaterialColor(Enum.Material.Slate, Color3.fromRGB(117, 109, 121))
		terrain:SetMaterialColor(Enum.Material.Rock, Color3.fromRGB(109, 103, 107))
	end)
	if not configured then
		warn("[Darling Kingdom] Terrain appearance could not be set:", problem)
	end

	local lastYield = os.clock()
	local function yieldIfOverBudget()
		if os.clock() - lastYield >= 1 / 60 then
			task.wait()
			lastYield = os.clock()
		end
	end

	-- Start from the village so terrain appears first where players join.
	local tiles = {}
	for x = -extent, extent - size, size do
		for z = -extent, extent - size, size do
			local dx = x + size / 2 - Layout.Spawn.x
			local dz = z + size / 2 - Layout.Spawn.z
			table.insert(tiles, { x = x, z = z, distanceSquared = dx * dx + dz * dz })
		end
	end
	table.sort(tiles, function(a, b)
		return a.distanceSquared < b.distanceSquared
	end)
	for _, tile in tiles do
		stage = ("writing Terrain tile X=%d Z=%d"):format(tile.x, tile.z)
		TerrainPlan.writeTile(native, terrain, tile.x, tile.z, sample)
		yieldIfOverBudget()
	end

	-- Build the flat offshore water after the island tiles.
	local function water(x0: number, x1: number, z0: number, z1: number)
		for x = x0, x1 - 1, 512 do
			for z = z0, z1 - 1, 512 do
				local width, depth = math.min(x1 - x, 512), math.min(z1 - z, 512)
				stage = ("filling offshore water X=%d Z=%d"):format(x, z)
				terrain:FillBlock(
					CFrame.new(x + width / 2, -8, z + depth / 2),
					Vector3.new(width, 16, depth),
					Enum.Material.Water
				)
				yieldIfOverBudget()
			end
		end
	end
	water(-ocean, -extent, -ocean, ocean)
	water(extent, ocean, -ocean, ocean)
	water(-extent, extent, -ocean, -extent)
	water(-extent, extent, extent, ocean)
	stage = "checking road and plaza clearance"
	local checked, blocked, examples = Clearance.audit(workspace, terrain, surfaces)
	island:SetAttribute("SurfaceAuditSamples", checked)
	island:SetAttribute("SurfaceAuditObstructions", blocked)
	local summary = ("[Darling Kingdom] Live terrain audit: %d obstructions in %d surface samples"):format(
		blocked,
		checked
	)
	if blocked > 0 then
		warn(summary, table.concat(examples, "; "))
	else
		print(summary)
	end
end

workspace:SetAttribute("IslandTerrainState", "Generating")
local ok, problem = xpcall(generateTerrain, debug.traceback)
workspace:SetAttribute("IslandTerrainState", if ok then "Ready" else "Failed")
if ok then
	print("[Darling Kingdom] Island terrain ready")
else
	warn(
		("[Darling Kingdom] Island initialization failed while %s: %s"):format(
			stage,
			tostring(problem)
		)
	)
end
