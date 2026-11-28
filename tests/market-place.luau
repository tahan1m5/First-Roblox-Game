local fs = require("@lune/fs")
local r = require("@lune/roblox")
local process = require("@lune/process")
local place = r.deserializePlace(fs.readFile(assert(process.args[1], "Pass place path")))
local island = place.Workspace.DarlingKingdomIsland
local court = assert(island:FindFirstChild("MarketArtCourt"), "Market art absent")
assert(court.ModelStreamingMode == r.Enum.ModelStreamingMode.Atomic, "Court should stream together")
local floor = island.DistrictReservations.CommonerVillage.MarketSquare.FinishedSurface
assert(
	floor.Material == r.Enum.Material.Cobblestone and floor.CanCollide,
	"Walkable cobblestone absent"
)
local count, lamps = 0, 0
local names = {}
for _, item in court:GetDescendants() do
	if item:IsA("MeshPart") or item:IsA("SurfaceAppearance") or item:IsA("MaterialVariant") then
		error("Court must use native parts")
	end
	if item:IsA("Part") then
		count += 1
		assert(item.Anchored and not item.CanTouch, "Loose or active court part")
		assert(
			item.CFrame.Position.X >= 10 and item.CFrame.Position.X <= 85,
			"Court outside east square"
		)
		assert(
			item.CFrame.Position.Z >= 794 and item.CFrame.Position.Z <= 843,
			"Court outside south square"
		)
		assert(
			not item.CanCollide
				or item.Name == "Foot"
				or item.Name == "BaseMoulding"
				or item.Name == "Basin",
			"Decoration obstructs walking"
		)
	end
	if item:IsA("PointLight") then
		lamps += 1
		assert(not item.Shadows and item.Range <= 18, "Mobile light budget exceeded")
	end
	if item:IsA("Model") then
		names[item.Name] = true
	end
end
assert(
	count > 250 and count < 550 and count == court:GetAttribute("PartCount"),
	"Unexpected market part budget"
)
assert(
	lamps == 2
		and names.PalmetteFountain
		and names.CarvedBench
		and names.WineBirch
		and names.GardenWillow
		and names.RosePlanters
		and names.GabledMarketArch,
	"Missing market details"
)
print(
	string.format(
		"Verified %d native market parts, cobblestone, two lights, and continuous collision.",
		count
	)
)
