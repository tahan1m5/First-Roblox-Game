--!strict

local fs = require("@lune/fs")
local luau = require("@lune/luau")
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local Layout = require("../src/server/Config/IslandLayout")
local RoadNetwork = require("../src/server/WorldGeneration/RoadNetwork")
local IslandTerrain = require("../src/server/WorldGeneration/IslandTerrain")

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
