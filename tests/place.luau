--!strict

local fs = require("@lune/fs")
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local Layout = require("../src/server/Config/IslandLayout")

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

expectChild(server, "Island", "Script")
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

print("Binary place decoded successfully. All required Rojo mappings are present.")
