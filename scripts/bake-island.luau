--!strict

local fs = require("@lune/fs")
local process = require("@lune/process")
local roblox = require("@lune/roblox")

local Layout = require("../src/server/Config/IslandLayout")
local IslandParts = require("../src/server/WorldGeneration/IslandParts")
local RoadNetwork = require("../src/server/WorldGeneration/RoadNetwork")
local IslandTerrain = require("../src/server/WorldGeneration/IslandTerrain")
local Clearance = require("../src/server/WorldGeneration/SurfaceClearance")

local input = assert(process.args[1], "Pass the Rojo-built place path")
local output = assert(process.args[2], "Pass the final place path")
local place = roblox.deserializePlace(fs.readFile(input))
local workspace = assert(place:FindFirstChildOfClass("Workspace"), "The place is missing Workspace")
assert(not workspace:FindFirstChild("DarlingKingdomIsland"), "The island model is already present")

local roads = RoadNetwork.build(Layout)
local sample = IslandTerrain.make(Layout, roads, RoadNetwork.nearest)
IslandParts.build(
	roblox,
	workspace,
	Layout,
	roads,
	sample,
	RoadNetwork.nearest,
	Clearance.forIsland
)
if process.args[3] then
	local buildCourt = require("./market-showcase")
	buildCourt(place, process.args[3])
end
fs.writeFile(output, roblox.serializePlace(place))
