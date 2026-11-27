--!strict

export type PlotSite = {
	id: number,
	x: number,
	z: number,
	side: string,
}

local ROW_Z = { -78, 0, 78 }
local PLOT_X = 108
local PLOT_WIDTH = 48
local PLOT_DEPTH = 46

local function plotSites(count: number): { PlotSite }
	assert(
		count >= 1 and count <= 6 and count % 1 == 0,
		"Plot capacity must be an integer from 1 to 6"
	)
	local sites: { PlotSite } = {}
	for id = 1, count do
		local west = id % 2 == 1
		local row = math.ceil(id / 2)
		table.insert(sites, {
			id = id,
			x = if west then -PLOT_X else PLOT_X,
			z = ROW_Z[row],
			side = if west then "West" else "East",
		})
	end
	return sites
end

return table.freeze({
	PlotCount = 6,
	PlotWidth = PLOT_WIDTH,
	PlotDepth = PLOT_DEPTH,
	RowZ = table.freeze(ROW_Z),
	ArrivalZ = 112,
	CycleSeconds = 20 * 60,
	InitialClockHour = 16.5,
	LightingUpdateSeconds = 1,
	plotSites = plotSites,
})
