--!strict

type Point = { x: number, z: number, y: number }
type Route = {
	id: string,
	from: string,
	to: string,
	kind: string,
	bridge: boolean?,
	via: { { number } }?,
}
type Layout = { read Nodes: { [string]: Point }, read Routes: { Route } }
export type Segment = {
	a: Point,
	b: Point,
	width: number,
	margin: number,
	walk: number,
	verge: number,
	length: number,
	bridge: boolean,
}
export type Road = {
	id: string,
	from: string,
	to: string,
	kind: string,
	bridge: boolean,
	segments: { Segment },
	length: number,
	maxGrade: number,
	minRadius: number,
}
type Horizontal = { x: number, z: number }
local styles: { [string]: { width: number, walk: number, verge: number, radius: number } } = {
	primary = { width = 30, walk = 8, verge = 4, radius = 48 },
	district = { width = 22, walk = 6, verge = 3, radius = 36 },
	path = { width = 12, walk = 0, verge = 0, radius = 14 },
	alley = { width = 6, walk = 0, verge = 0, radius = 10 },
	trail = { width = 8, walk = 0, verge = 0, radius = 12 },
}

local function distance(a: Horizontal, b: Horizontal): number
	return math.sqrt((a.x - b.x) ^ 2 + (a.z - b.z) ^ 2)
end

-- The grade eases to zero at intersections, so roads meet at a shared level.
local function riseFraction(at: number, length: number): number
	local ease = math.min(44, length / 4)
	local effective = length - ease
	if at < ease then
		return at ^ 2 / (2 * ease * effective)
	elseif at > length - ease then
		return 1 - (length - at) ^ 2 / (2 * ease * effective)
	end
	return (at - ease / 2) / effective
end

local function compileRoute(layout: Layout, route: Route): Road
	local from, to =
		assert(layout.Nodes[route.from], "Missing route start"),
		assert(layout.Nodes[route.to], "Missing route end")
	local style = assert(styles[route.kind], "Unknown road style")
	local controls: { Horizontal } = { from }
	for _, point in route.via or {} do
		table.insert(controls, { x = point[1], z = point[2] })
	end
	table.insert(controls, to)

	local trace: { Horizontal } = { from }
	local function straight(endpoint: Horizontal)
		local last = trace[#trace]
		local length = distance(last, endpoint)
		if length > 0.001 then
			local count = math.ceil(length / 44)
			for index = 1, count do
				local t = index / count
				table.insert(trace, {
					x = last.x + (endpoint.x - last.x) * t,
					z = last.z + (endpoint.z - last.z) * t,
				})
			end
		end
	end

	local minRadius = math.huge
	local previousTangent = 0
	for index = 2, #controls - 1 do
		local a, pivot, b = controls[index - 1], controls[index], controls[index + 1]
		local l1, l2 = distance(a, pivot), distance(pivot, b)
		assert(l1 > 0 and l2 > 0, "Duplicate road controls in " .. route.id)
		local ix, iz = (pivot.x - a.x) / l1, (pivot.z - a.z) / l1
		local ox, oz = (b.x - pivot.x) / l2, (b.z - pivot.z) / l2
		local angle = math.acos(math.clamp(ix * ox + iz * oz, -1, 1))
		if angle < 0.001 then
			straight(pivot)
			previousTangent = 0
		else
			local turn = if ix * oz - iz * ox > 0 then 1 else -1
			local tangent = style.radius * math.tan(angle / 2)
			assert(
				previousTangent + tangent < l1 and tangent < l2,
				"Corner is too tight for " .. route.id
			)
			previousTangent = tangent
			local startX, startZ = pivot.x - tangent * ix, pivot.z - tangent * iz
			local cx, cz = startX - turn * iz * style.radius, startZ + turn * ix * style.radius
			local startAngle = math.atan2(startZ - cz, startX - cx)
			straight({ x = startX, z = startZ })
			local count = math.ceil(angle / math.rad(11))
			for step = 1, count do
				local arc = startAngle + turn * angle * step / count
				table.insert(
					trace,
					{ x = cx + math.cos(arc) * style.radius, z = cz + math.sin(arc) * style.radius }
				)
			end
			minRadius = math.min(minRadius, style.radius)
		end
	end
	straight(to)

	local offsets = { 0 }
	for index = 2, #trace do
		offsets[index] = offsets[index - 1] + distance(trace[index - 1], trace[index])
	end
	local length = offsets[#offsets]
	assert(length > 0, "Road has no length")
	local slope = math.abs(to.y - from.y) / (length - math.min(44, length / 4))
	assert(
		style.walk == 0 or slope <= 0.08,
		("Carriage grade %.2f%% on %s"):format(slope * 100, route.id)
	)

	local function point(index: number): Point
		return {
			x = trace[index].x,
			z = trace[index].z,
			y = from.y + (to.y - from.y) * riseFraction(offsets[index], length),
		}
	end

	local segments: { Segment } = {}
	for index = 2, #trace do
		table.insert(segments, {
			a = point(index - 1),
			b = point(index),
			width = style.width,
			margin = style.width / 2 + style.walk + style.verge,
			walk = style.walk,
			verge = style.verge,
			length = offsets[index] - offsets[index - 1],
			bridge = route.bridge == true,
		})
	end
	return {
		id = route.id,
		from = route.from,
		to = route.to,
		kind = route.kind,
		bridge = route.bridge == true,
		segments = segments,
		length = length,
		maxGrade = slope,
		minRadius = minRadius,
	}
end

local function build(layout: Layout): { Road }
	local roads = {}
	for _, route in layout.Routes do
		table.insert(roads, compileRoute(layout, route))
	end
	return roads
end

local function nearest(segment: Segment, x: number, z: number): (number, number)
	local a, b = segment.a, segment.b
	local dx, dz = b.x - a.x, b.z - a.z
	local t = math.clamp(((x - a.x) * dx + (z - a.z) * dz) / (segment.length ^ 2), 0, 1)
	local offsetX, offsetZ = x - a.x - dx * t, z - a.z - dz * t
	return math.sqrt(offsetX ^ 2 + offsetZ ^ 2), a.y + (b.y - a.y) * t
end

return table.freeze({ build = build, nearest = nearest })
