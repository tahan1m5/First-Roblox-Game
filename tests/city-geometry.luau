--!strict

local roblox = require("@lune/roblox")
local Builder = require("../src/server/WorldGeneration/CityBuilder")
local Config = require("../src/server/Config/CityConfig")

local sandbox = roblox.Instance.new("Folder")
local sites = Config.plotSites(Config.PlotCount)
local city, markers = Builder.build({
	Instance = roblox.Instance,
	Vector2 = roblox.Vector2,
	Vector3 = roblox.Vector3,
	CFrame = roblox.CFrame,
	Color3 = roblox.Color3,
	Enum = roblox.Enum,
	UDim2 = roblox.UDim2,
}, sandbox, Config, sites)
assert(city.Parent == sandbox, "City must be parented after assembly")

local function child(parent: Instance, name: string): Instance
	return assert(parent:FindFirstChild(name), parent.Name .. " is missing " .. name)
end

local streets = child(city, "Streets")
local plaza = child(city, "MoonwellPlaza")
local shops = child(city, "Shops")
local plots = child(city, "HotelPlots")
local arrival = child(city, "ArrivalSquare")
child(plaza, "FountainRim")
child(arrival, "Welcome")
for _, name in
	{ "Crooked Cabinet Furniture", "Moss & Mortar Hardware", "Second Shift Hiring Agency" }
do
	child(child(shops, name), "ShopSign")
end

assert(#plots:GetChildren() == #sites, "The city must have one build pad per configured site")
local padWidth, padDepth = Config.PlotWidth, Config.PlotDepth
for _, site in sites do
	local marker = assert(markers[site.id], "The plot service needs a marker for every site")
	local pad = child(marker.model, "BuildPad") :: Part
	local entrance = child(marker.model, "EntrancePath") :: Part
	assert(marker.model:GetAttribute("PlotId") == site.id, "Plot marker ID mismatch")
	assert(marker.model:GetAttribute("OwnerUserId") == 0, "Plots must start unowned")
	assert(
		pad.CFrame.Position.X == site.x and pad.CFrame.Position.Z == site.z,
		"Build pad drifted off its planned site"
	)
	assert(
		pad.Size.X == padWidth and pad.Size.Z == padDepth and pad.CanCollide,
		"Plots must start with equally sized walkable pads"
	)
	assert(
		math.abs(entrance.CFrame.Position.X) < math.abs(site.x)
			and entrance.CFrame.Position.Z == site.z,
		"Every entrance must face its cross-street"
	)
end
assert((child(streets, "MainRoad") :: Part).CanCollide, "The main road must be walkable")

local parts, lights = 0, 0
for _, item in city:GetDescendants() do
	if item:IsA("BasePart") then
		assert(item.Anchored and not item.CanTouch, "City geometry should be static")
		parts += 1
	elseif item:IsA("PointLight") then
		assert(not item.Shadows, "Wisp lighting should avoid local shadow maps")
		lights += 1
	end
end
assert(parts <= 500 and lights <= 8, "City exceeds the Phase 2 part or lighting budget")
print(
	("Native city generated with %d anchored parts, %d local lights, and %d hotel plots."):format(
		parts,
		lights,
		#sites
	)
)
