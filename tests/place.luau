--!strict

local fs = require("@lune/fs")
local process = require("@lune/process")
local roblox = require("@lune/roblox")

local path = assert(process.args[1], "pass the generated .rbxl path")
local place = roblox.deserializePlace(fs.readFile(path))

local function expectChild(parent: Instance, name: string, className: string): Instance
	local child = assert(parent:FindFirstChild(name), "Missing " .. parent.Name .. "." .. name)
	assert(child.ClassName == className, name .. " must have class " .. className)
	return child
end

local workspace = expectChild(place, "Workspace", "Workspace") :: Workspace
assert(workspace.StreamingEnabled, "Workspace streaming must be enabled")
expectChild(place, "Lighting", "Lighting")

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

local starterPlayer = expectChild(place, "StarterPlayer", "StarterPlayer")
local playerScripts = expectChild(starterPlayer, "StarterPlayerScripts", "StarterPlayerScripts")
local client = expectChild(playerScripts, "Client", "Folder")
expectChild(client, "Input", "Folder")
expectChild(client, "UI", "Folder")

print("Binary place decoded successfully. All required Rojo mappings are present.")
