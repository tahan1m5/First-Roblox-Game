--!strict

-- Use the same oriented parts that Roblox loads for clearance and validation.
type Surface = {
	part: BasePart,
	center: Vector3,
	right: Vector3,
	forward: Vector3,
	halfWidth: number,
	halfLength: number,
}
type Height = (number, number) -> (number, string)

local TILE = 128
local HALO = 7
local BANK = 36
local DROP = 4.5
local surfaceNames: { [string]: boolean } = {
	Roadbed = true,
	Carriageway = true,
	Sidewalk = true,
	PedestrianPath = true,
	WoodlandPath = true,
	FinishedSurface = true,
}

local function collect(island: Instance): { Surface }
	local surfaces = {}
	for _, part in island:GetDescendants() do
		if part:IsA("BasePart") and part.CanCollide and surfaceNames[part.Name] then
			local pose = part.CFrame
			table.insert(surfaces, {
				part = part,
				center = pose.Position + pose.UpVector * (part.Size.Y / 2),
				right = pose.RightVector,
				forward = pose.LookVector,
				halfWidth = part.Size.X / 2,
				halfLength = part.Size.Z / 2,
			})
		end
	end
	return surfaces
end

local function point(surface: Surface, lateral: number, along: number): Vector3
	return surface.center + surface.right * lateral + surface.forward * along
end

local function isBridge(surface: Surface): boolean
	local group = surface.part.Parent
	return group ~= nil and group.Parent ~= nil and group.Parent.Name == "Bridges"
end

local function protect(sample: Height, surfaces: { Surface }): Height
	local buckets: { [number]: { [number]: { Surface } } } = {}
	for _, surface in surfaces do
		-- The spans must keep the waterways, including terrain under their decks.
		if isBridge(surface) then
			continue
		end
		local c, r, f = surface.center, surface.right, surface.forward
		local reachX = math.abs(r.X) * surface.halfWidth
			+ math.abs(f.X) * surface.halfLength
			+ HALO
			+ BANK
		local reachZ = math.abs(r.Z) * surface.halfWidth
			+ math.abs(f.Z) * surface.halfLength
			+ HALO
			+ BANK
		for tx = math.floor((c.X - reachX) / TILE), math.floor((c.X + reachX) / TILE) do
			local row = buckets[tx] or {}
			buckets[tx] = row
			for tz = math.floor((c.Z - reachZ) / TILE), math.floor((c.Z + reachZ) / TILE) do
				local list = row[tz] or {}
				row[tz] = list
				table.insert(list, surface)
			end
		end
	end

	return function(x: number, z: number): (number, string)
		local height, material = sample(x, z)
		local row = buckets[math.floor(x / TILE)]
		local nearby = if row then row[math.floor(z / TILE)] else nil
		if not nearby then
			return height, material
		end

		local limit = height
		for _, surface in nearby do
			local c, r, f = surface.center, surface.right, surface.forward
			local dx, dz = x - c.X, z - c.Z
			local lateral = (dx * r.X + dz * r.Z) / (r.X ^ 2 + r.Z ^ 2)
			local along = (dx * f.X + dz * f.Z) / (f.X ^ 2 + f.Z ^ 2)
			local a = math.max(0, math.abs(lateral) - surface.halfWidth)
			local b = math.max(0, math.abs(along) - surface.halfLength)
			local distance = math.sqrt(a * a + b * b)
			if distance < HALO + BANK then
				local deck = c.Y
					+ r.Y * math.clamp(lateral, -surface.halfWidth, surface.halfWidth)
					+ f.Y * math.clamp(along, -surface.halfLength, surface.halfLength)
				local blend = math.clamp((distance - HALO) / BANK, 0, 1)
				blend = blend * blend * (3 - 2 * blend)
				limit = math.min(limit, deck - DROP + (height - deck + DROP) * blend)
			end
		end
		return limit, material
	end
end

-- Runs once on the Roblox server after the actual Terrain writes. The Include
-- filter checks Terrain even where the baked deck is higher than the ground.
local function audit(
	world: Workspace,
	terrain: Terrain,
	surfaces: { Surface }
): (number, number, { string })
	local filter = RaycastParams.new()
	filter.FilterType = Enum.RaycastFilterType.Include
	filter.FilterDescendantsInstances = { terrain }
	filter.IgnoreWater = true
	local count, blocked = 0, 0
	local examples = {}
	for _, surface in surfaces do
		if surface.part.Name ~= "Roadbed" then
			for _, fraction in { -0.85, 0, 0.85 } do
				for _, lateral in { -0.8, 0, 0.8 } do
					local p =
						point(surface, surface.halfWidth * lateral, surface.halfLength * fraction)
					local hit =
						world:Raycast(p + Vector3.new(0, 256, 0), Vector3.new(0, -258, 0), filter)
					count += 1
					if hit and hit.Position.Y > p.Y - 0.2 then
						blocked += 1
						if #examples < 8 then
							table.insert(
								examples,
								("%s at %.0f, %.0f (terrain %+0.1f studs)"):format(
									surface.part:GetFullName(),
									p.X,
									p.Z,
									hit.Position.Y - p.Y
								)
							)
						end
					end
				end
			end
			if count % 288 == 0 then
				task.wait()
			end
		end
	end
	return count, blocked, examples
end

local function forIsland(sample: Height, island: Instance): Height
	return protect(sample, collect(island))
end

return table.freeze({
	collect = collect,
	point = point,
	protect = protect,
	forIsland = forIsland,
	audit = audit,
})
