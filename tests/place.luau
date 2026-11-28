--!strict

local fs = require("@lune/fs")
local luau = require("@lune/luau")
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local Layout = require("../src/server/Config/IslandLayout")
local RoadNetwork = require("../src/server/WorldGeneration/RoadNetwork")
local IslandTerrain = require("../src/server/WorldGeneration/IslandTerrain")
local Clearance = require("../src/server/WorldGeneration/SurfaceClearance")

local path = assert(process.args[1], "pass the generated .rbxl path")
local place = roblox.deserializePlace(fs.readFile(path))

local function expectChild(parent: Instance, name: string, className: string): Instance
	local child = assert(parent:FindFirstChild(name), "Missing " .. parent.Name .. "." .. name)
	assert(child.ClassName == className, name .. " must have class " .. className)
	return child
end

local workspace = expectChild(place, "Workspace", "Workspace") :: Workspace
assert(workspace.StreamingEnabled, "Workspace streaming must be enabled")
local spawn = expectChild(workspace, "VillageSpawn", "SpawnLocation") :: SpawnLocation
assert(spawn.Neutral and spawn.Anchored and spawn.Enabled, "The village spawn must be usable")
local spawnPosition = spawn.CFrame.Position
assert(
	spawnPosition.X == Layout.Spawn.x and spawnPosition.Z == Layout.Spawn.z,
	"Spawn must match the village plan"
)
assert(
	math.abs((spawnPosition.Y + spawn.Size.Y / 2) - Layout.Spawn.y) < 0.5,
	"Spawn is not aligned to the square"
)
local island = expectChild(workspace, "DarlingKingdomIsland", "Model")
local reservations = expectChild(island, "DistrictReservations", "Model")
local village = expectChild(reservations, "CommonerVillage", "Model")
local market = expectChild(village, "MarketSquare", "Model") :: Model
assert(
	market.ModelStreamingMode == roblox.Enum.ModelStreamingMode.Persistent,
	"The spawn floor must persist with streaming"
)
local floor = expectChild(market, "FinishedSurface", "Part") :: Part
assert(floor.CanCollide and floor.Anchored, "Players need a solid floor before terrain generation")
local relativeSpawn = floor.CFrame:PointToObjectSpace(spawnPosition)
assert(
	math.abs(relativeSpawn.X) < floor.Size.X / 2 and math.abs(relativeSpawn.Z) < floor.Size.Z / 2,
	"The spawn must be above the baked floor"
)
local gap = relativeSpawn.Y + spawn.Size.Y / 2 - floor.Size.Y / 2
assert(gap >= 0 and gap < 0.6, "The spawn and baked floor must meet at walking height")

local roads = expectChild(island, "Circulation", "Model")
for _, name in { "MarketApproach", "MarketPromenade", "VillageWestMarket", "VillageEastMarket" } do
	local route = expectChild(roads, name, "Model")
	local roadbed = expectChild(route, "Roadbed", "Part") :: Part
	assert(
		roadbed.CanCollide and roadbed.Anchored,
		name .. " must be walkable before terrain generation"
	)
end
local bridges = expectChild(island, "Bridges", "Model")
expectChild(bridges, "ForestBridge", "Model")
expectChild(bridges, "TournamentBridge", "Model")

-- Exercise the shipped transforms, including turns and sidewalk edges. The
-- voxel writer is intercepted to check real occupied cell bounds around routes.
local surfaces = Clearance.collect(island)
local network = RoadNetwork.build(Layout)
local grouped = {}
for _, surface in surfaces do
	local parent = surface.part.Parent
	local group = grouped[parent.Name] or {}
	grouped[parent.Name] = group
	table.insert(group, surface)
end
local seams = 0
for _, road in network do
	for index, section in road.segments do
		if index == #road.segments then
			continue
		end
		local nx = -(section.b.z - section.a.z) / section.length
		local nz = (section.b.x - section.a.x) / section.length
		local offsets = if section.walk > 0
			then { 0, section.margin - section.walk / 2, -section.margin + section.walk / 2 }
			else { 0 }
		for _, offset in offsets do
			local x, y, z = section.b.x + nx * offset, section.b.y, section.b.z + nz * offset
			local best = -math.huge
			for _, surface in grouped[road.id] do
				if surface.part.Name == "Roadbed" then
					continue
				end
				local right, forward = surface.right, surface.forward
				local dx, dz = x - surface.center.X, z - surface.center.Z
				local a = dx * right.X + dz * right.Z
				local b = (dx * forward.X + dz * forward.Z) / (forward.X ^ 2 + forward.Z ^ 2)
				if math.abs(a) <= surface.halfWidth and math.abs(b) <= surface.halfLength then
					best = math.max(best, surface.center.Y + a * right.Y + b * forward.Y)
				end
			end
			assert(
				math.abs(best - y) <= 0.8,
				("Serialized panels have a gap or step on %s section %d, offset %.1f at %.1f,%.1f (delta %.2f)"):format(
					road.id,
					index,
					offset,
					x,
					z,
					best - y
				)
			)
			seams += 1
		end
	end
end
print(("Verified %d joined road and sidewalk stations in the serialized geometry."):format(seams))

local rawHeight = IslandTerrain.make(Layout, network, RoadNetwork.nearest)
local protectedHeight = Clearance.protect(rawHeight, surfaces)
local probeTiles = {}
local tested = 0
for index, surface in surfaces do
	if surface.part.Name == "Roadbed" or surface.part.Parent.Parent.Name == "Bridges" then
		continue
	end
	for _, along in { -0.85, 0, 0.85 } do
		for _, lateral in { -0.8, 0, 0.8 } do
			local point =
				Clearance.point(surface, surface.halfWidth * lateral, surface.halfLength * along)
			local x = math.floor(point.X / 4) * 4 + 2
			local z = math.floor(point.Z / 4) * 4 + 2
			for dx = -4, 4, 4 do
				for dz = -4, 4, 4 do
					local height = protectedHeight(x + dx, z + dz)
					assert(
						height < point.Y - 2.6,
						("Mesh buffer is too shallow at %s (%.1f, %.1f)"):format(
							surface.part:GetFullName(),
							point.X,
							point.Z
						)
					)
				end
			end
			tested += 1
			if index % 47 == 0 or surface.part.Name == "FinishedSurface" then
				local size = IslandTerrain.TileSize
				local x0, z0 = math.floor(x / size) * size, math.floor(z / size) * size
				local key = ("%d,%d"):format(x0, z0)
				local tile = probeTiles[key] or { x = x0, z = z0, probes = {} }
				probeTiles[key] = tile
				table.insert(
					tile.probes,
					{ x = (x - x0 - 2) / 4 + 1, z = (z - z0 - 2) / 4 + 1, y = point.Y }
				)
			end
		end
	end
end
local redrawn = 0
for _, tile in probeTiles do
	local capture = {
		FillBlock = function(_, pose, size)
			for _, probe in tile.probes do
				assert(
					pose.Position.Y + size.Y / 2 < probe.y - 0.4,
					"Bulk rock intersects a serialized surface"
				)
			end
		end,
		WriteVoxels = function(_, region, resolution, materials, occupancy)
			local bottom = region.CFrame.Position.Y - region.Size.Y / 2
			for _, probe in tile.probes do
				for y, slice in occupancy[probe.x] do
					local material = materials[probe.x][y][probe.z]
					if slice[probe.z] > 0 and material ~= roblox.Enum.Material.Water then
						assert(
							bottom + y * resolution < probe.y - 0.4,
							"An occupied voxel intersects a serialized surface"
						)
					end
				end
			end
		end,
	}
	IslandTerrain.writeTile(roblox, capture, tile.x, tile.z, protectedHeight)
	redrawn += 1
end
print(
	("Verified %d serialized surface probes and captured Roblox voxel buffers from %d tiles."):format(
		tested,
		redrawn
	)
)

local light = expectChild(place, "Lighting", "Lighting")
expectChild(light, "CoastalHaze", "Atmosphere")

local replicated = expectChild(place, "ReplicatedStorage", "ReplicatedStorage")
local shared = expectChild(replicated, "Shared", "Folder")
expectChild(shared, "Config", "Folder")
expectChild(shared, "Utilities", "Folder")

local assets = expectChild(replicated, "Assets", "Folder")
for _, name in { "Models", "VFX", "SFX", "Animations" } do
	expectChild(assets, name, "Folder")
end

local serverScripts = expectChild(place, "ServerScriptService", "ServerScriptService")
local server = expectChild(serverScripts, "Server", "Folder")
for _, name in { "Config", "Persistence", "Systems", "WorldGeneration", "Utilities" } do
	expectChild(server, name, "Folder")
end

local bootstrap = expectChild(server, "Island", "Script") :: Script
local world = expectChild(server, "WorldGeneration", "Folder")
expectChild(world, "IslandTerrain", "ModuleScript")
expectChild(world, "RoadNetwork", "ModuleScript")
expectChild(world, "IslandParts", "ModuleScript")
expectChild(expectChild(server, "Config", "Folder"), "IslandLayout", "ModuleScript")

local starterPlayer = expectChild(place, "StarterPlayer", "StarterPlayer")
local playerScripts = expectChild(starterPlayer, "StarterPlayerScripts", "StarterPlayerScripts")
local client = expectChild(playerScripts, "Client", "Folder")
expectChild(client, "Input", "Folder")
expectChild(client, "UI", "Folder")

-- Run the shipped server entry point with a failing Terrain API and the
-- already-baked Workspace. A fault must leave Roblox in charge of spawning.
local players = { CharacterAutoLoads = true }
local state, warningText = "", ""
local bakedWorkspace = {
	Terrain = {
		SetMaterialColor = function() end,
		FillBlock = function() end,
		WriteVoxels = function()
			error("simulated terrain write failure")
		end,
	},
	FindFirstChild = function(_, name: string)
		return workspace:FindFirstChild(name)
	end,
	SetAttribute = function(_, name: string, value: string)
		assert(name == "IslandTerrainState", "Unexpected status attribute")
		state = value
	end,
}
local function loadModule(module: string)
	if module == "layout" then
		return Layout
	elseif module == "network" then
		return RoadNetwork
	elseif module == "terrain" then
		return IslandTerrain
	elseif module == "clearance" then
		return Clearance
	end
	error("The baked place should not regenerate static geometry")
end
local run = luau.load(bootstrap.Source, {
	environment = {
		workspace = bakedWorkspace,
		game = {
			GetService = function(_, name: string)
				assert(name == "Players", "Unexpected engine service")
				return players
			end,
		},
		script = {
			Parent = {
				Config = { IslandLayout = "layout" },
				WorldGeneration = {
					RoadNetwork = "network",
					IslandTerrain = "terrain",
					SurfaceClearance = "clearance",
					IslandParts = "parts",
				},
			},
		},
		require = loadModule,
		Instance = roblox.Instance,
		CFrame = roblox.CFrame,
		Vector3 = roblox.Vector3,
		Region3 = roblox.Region3,
		Color3 = roblox.Color3,
		Enum = roblox.Enum,
		warn = function(message: string)
			warningText = message
		end,
	},
})
run()
assert(players.CharacterAutoLoads, "A terrain failure must leave standard Roblox spawning enabled")
assert(
	state == "Failed" and warningText:find("simulated terrain write failure", 1, true),
	"Terrain failures must be reported"
)
assert(warningText:find("X=-128 Z=768", 1, true), "Build terrain around the village first")

print(
	"Binary place verified. Market, roads, and avatar spawning remain available if terrain generation fails."
)
