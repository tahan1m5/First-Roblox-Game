--!strict

local fs = require("@lune/fs")
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local Config = require("../src/server/Config/CityConfig")

local path = assert(process.args[1], "pass the generated .rbxl path")
local place = roblox.deserializePlace(fs.readFile(path))

local function expectChild(parent: Instance, name: string, className: string): Instance
	local child = assert(parent:FindFirstChild(name), "Missing " .. parent.Name .. "." .. name)
	assert(child.ClassName == className, name .. " must have class " .. className)
	return child
end

local workspace = expectChild(place, "Workspace", "Workspace") :: Workspace
local arrival = expectChild(workspace, "CityArrival", "SpawnLocation") :: SpawnLocation
assert(workspace.StreamingEnabled, "World streaming must be enabled")
assert(
	arrival.Neutral and arrival.Enabled and arrival.Anchored,
	"Arrival must support every player"
)
assert(
	arrival.CFrame.Position == roblox.Vector3.new(0, 0.25, Config.ArrivalZ),
	"Spawn must match the arrival square"
)
local lighting = expectChild(place, "Lighting", "Lighting")
expectChild(lighting, "CityHaze", "Atmosphere")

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
for _, name in { "Config", "Systems", "WorldGeneration", "Utilities" } do
	expectChild(server, name, "Folder")
end

expectChild(server, "MonsterCity", "Script")
local config = expectChild(server, "Config", "Folder")
expectChild(config, "CityConfig", "ModuleScript")
local systems = expectChild(server, "Systems", "Folder")
expectChild(systems, "PlotRegistry", "ModuleScript")
expectChild(systems, "PlotService", "ModuleScript")
expectChild(systems, "CityClock", "ModuleScript")
local generation = expectChild(server, "WorldGeneration", "Folder")
expectChild(generation, "CityBuilder", "ModuleScript")

local starterPlayer = expectChild(place, "StarterPlayer", "StarterPlayer")
local playerScripts = expectChild(starterPlayer, "StarterPlayerScripts", "StarterPlayerScripts")
local client = expectChild(playerScripts, "Client", "Folder")
local ui = expectChild(client, "UI", "Folder")
expectChild(ui, "ArrivalNotice", "LocalScript")

print("Binary place decoded successfully. All required Rojo mappings are present.")
