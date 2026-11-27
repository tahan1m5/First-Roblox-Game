--!strict

local Players = game:GetService("Players")

local Layout = require(script.Parent.Config.IslandLayout)
local Builder = require(script.Parent.WorldGeneration.IslandParts)
local Network = require(script.Parent.WorldGeneration.RoadNetwork)
local TerrainPlan = require(script.Parent.WorldGeneration.IslandTerrain)

Players.CharacterAutoLoads = false
local roads = Network.build(Layout)
local sample = TerrainPlan.make(Layout, roads, Network.nearest)
local terrain = workspace.Terrain
local size = TerrainPlan.TileSize
local native = {
	Instance = Instance,
	CFrame = CFrame,
	Vector3 = Vector3,
	Region3 = Region3,
	Color3 = Color3,
	Enum = Enum,
}

terrain.WaterColor = Color3.fromRGB(53, 88, 109)
terrain.WaterTransparency = 0.33
terrain.WaterReflectance = 0.14
terrain.WaterWaveSize = 0.13
terrain.Decoration = false
terrain:SetMaterialColor(Enum.Material.Grass, Color3.fromRGB(112, 125, 90))
terrain:SetMaterialColor(Enum.Material.Slate, Color3.fromRGB(112, 108, 120))
terrain:SetMaterialColor(Enum.Material.Rock, Color3.fromRGB(109, 103, 107))

-- Offshore water is flat; only the inner rectangle needs heightfield sampling.
local ocean = 4096
local innerX, innerZ = 1536, 1536
local function water(x0: number, x1: number, z0: number, z1: number)
	for x = x0, x1 - 1, 512 do
		for z = z0, z1 - 1, 512 do
			local width, depth = math.min(x1 - x, 512), math.min(z1 - z, 512)
			terrain:FillBlock(
				CFrame.new(x + width / 2, -8, z + depth / 2),
				Vector3.new(width, 16, depth),
				Enum.Material.Water
			)
		end
	end
end
water(-ocean, -innerX, -ocean, ocean)
water(innerX, ocean, -ocean, ocean)
water(-innerX, innerX, -ocean, -innerZ)
water(-innerX, innerX, innerZ, ocean)

local written = 0
for x = -innerX, innerX - size, size do
	for z = -innerZ, innerZ - size, size do
		TerrainPlan.writeTile(native, terrain, x, z, sample)
		written += 1
		if written % 8 == 0 then
			task.wait()
		end
	end
end
Builder.build(native, workspace, Layout, roads, sample)

Players.CharacterAutoLoads = true
for _, player in Players:GetPlayers() do
	task.defer(function()
		if player.Parent == Players and not player.Character then
			local ok, problem = pcall(function()
				player:LoadCharacterAsync()
			end)
			if not ok and player.Parent == Players then
				warn(problem)
			end
		end
	end)
end
