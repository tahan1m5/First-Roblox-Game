-- Build a small streamed courtyard from reviewed geometry and Roblox-issued IDs.
local r = require("@lune/roblox")
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local I, V, C, E = r.Instance, r.Vector3, r.CFrame, r.Enum
local function uri(id)
	assert(type(id) == "string" and id:match("^[1-9]%d*$"), "Missing Roblox asset ID")
	return r.Content.fromUri("rbxassetid://" .. id)
end

-- X/Z in island studs, yaw in degrees, scale and ground offset.
local composition = {
	{ "palmette-fountain", 47, 816, 0, 1, 0 },
	{ "wine-birch", 64, 823, 28, 0.85, 0 },
	{ "garden-willow", 30, 831, -38, 0.62, 0 },
	{ "vesper-lantern", 29, 802, 30, 1, 0 },
	{ "vesper-lantern", 67, 805, -30, 1, 0 },
	{ "market-bench", 34, 815, -90, 1, 0 },
	{ "market-bench", 60, 815, 90, 1, 0 },
	{ "coastal-schist", 63, 831, 7, 0.34, -1.9 },
	{ "rose-briar", 58, 832, -20, 1, 0 },
	{ "rose-briar", 68, 829, 48, 0.85, 0 },
	{ "rose-briar", 32, 827, 16, 0.8, 0 },
	{ "rose-briar", 26, 823, -38, 1, 0 },
}

local function build(place, bindings)
	local workspace = place:GetService("Workspace")
	local island = workspace.DarlingKingdomIsland
	local floor = island.DistrictReservations.CommonerVillage.MarketSquare.FinishedSurface
	local baseY = floor.CFrame.Position.Y + floor.Size.Y / 2
	local variant = I.new("MaterialVariant")
	variant.Name = "MarketFanSetts"
	variant.BaseMaterial = floor.Material
	variant.StudsPerTile = 8
	variant.ColorMapContent = uri(bindings.images["rose-setts-color"])
	variant.NormalMapContent = uri(bindings.images["rose-setts-normal"])
	variant.RoughnessMapContent = uri(bindings.images["rose-setts-roughness"])
	variant.Parent = place:GetService("MaterialService")
	floor.MaterialVariant = variant.Name
	floor.Color = r.Color3.new(1, 1, 1)

	local court = I.new("Model")
	court.Name = "MarketArtCourt"
	court.ModelStreamingMode = E.ModelStreamingMode.Atomic
	court.Parent = island
	local references = {}
	for _, source in bindings.models do
		table.insert(references, uri(source.meshId).Uri)
	end
	for _, id in bindings.images do
		table.insert(references, uri(id).Uri)
	end
	table.sort(references)
	court:SetAttribute("ContentIds", table.concat(references, ","))
	court:AddTag("MarketArtReview")
	for _, spec in composition do
		local name, x, z, angle, scale, offset = table.unpack(spec)
		local source = assert(bindings.models[name], "Missing model " .. name)
		local part = I.new("MeshPart")
		part.Name = name
		part.MeshContent = uri(source.meshId)
		local orientation = C.new(0, 0, 0, table.unpack(source.orientation))
		local nativeSize = V.new(table.unpack(source.nativeSize))
		local expected = V.new(table.unpack(source.size))
		local function extent(axis)
			return math.abs(axis.X) * nativeSize.X
				+ math.abs(axis.Y) * nativeSize.Y
				+ math.abs(axis.Z) * nativeSize.Z
		end
		local inverse = orientation:Inverse()
		local bounds =
			V.new(extent(inverse.RightVector), extent(inverse.UpVector), extent(inverse.LookVector))
		local factor = expected.Y / bounds.Y
		assert(
			(bounds * factor - expected).Magnitude < expected.Magnitude * 0.05,
			"Imported proportions differ for " .. name
		)
		part.InitialSize = V.new(table.unpack(source.initial))
		part.Size = nativeSize * factor * scale
		part.CFrame = C.new(x, baseY + offset + expected.Y * scale / 2, z)
			* C.Angles(0, math.rad(angle), 0)
			* orientation
		part.Anchored = true
		part.CanCollide = false
		part.CanTouch = false
		part.CanQuery = false
		part.DoubleSided = source.foliage
		part.RenderFidelity = E.RenderFidelity.Automatic
		local finish = I.new("SurfaceAppearance")
		finish.ColorMapContent =
			uri(bindings.images[if source.foliage then "foliage-atlas" else "kingdom-palette"])
		finish.AlphaMode = if source.foliage then E.AlphaMode.Transparency else E.AlphaMode.Overlay
		finish.Parent = part
		part.Parent = court
		if name == "palmette-fountain" then
			local basin = I.new("Part")
			basin.Name = "BasinCollision"
			basin.Shape = E.PartType.Cylinder
			basin.Size = V.new(1.25, expected.X * 0.95, expected.Z * 0.95)
			basin.CFrame = C.new(x, baseY + 0.625, z) * C.Angles(0, 0, math.pi / 2)
			basin.Anchored = true
			basin.Transparency = 1
			basin.CanTouch = false
			basin.CastShadow = false
			basin.Parent = part
			local water = basin:Clone()
			water.Name = "BasinWater"
			water.CanCollide = false
			water.CanQuery = false
			water.Transparency = 0.23
			water.Size = V.new(0.07, expected.X * 0.855, expected.Z * 0.855)
			water.CFrame = C.new(x, baseY + 1.02, z) * C.Angles(0, 0, math.pi / 2)
			water.Material = E.Material.Glass
			water.Color = r.Color3.fromRGB(116, 151, 149)
			water.Reflectance = 0.12
			water.Parent = part
		elseif name == "vesper-lantern" then
			local wick = I.new("Attachment")
			wick.Position = orientation:VectorToObjectSpace(V.new(0, expected.Y * scale * 0.27, 0))
			wick.Parent = part
			local glow = I.new("PointLight")
			glow.Color = r.Color3.fromRGB(255, 205, 145)
			glow.Range = 19
			glow.Brightness = 1.35
			glow.Shadows = false
			glow.Parent = wick
		end
	end
end
return function(place, path)
	build(place, serde.decode("json", fs.readFile(path)))
end
