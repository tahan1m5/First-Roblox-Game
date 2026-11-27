--!strict

local Config = require("../src/server/Config/CityConfig")
local Clock = require("../src/server/Systems/CityClock")
local PlotRegistry = require("../src/server/Systems/PlotRegistry")

local function close(actual: number, expected: number)
	assert(math.abs(actual - expected) < 1e-7, ("Expected %.5f, got %.5f"):format(expected, actual))
end

local plots = Config.plotSites(Config.PlotCount)
assert(#plots == 6, "Six plots should be enabled by default")
for row = 1, 3 do
	local west, east = plots[2 * row - 1], plots[2 * row]
	assert(
		west.x == -east.x and west.z == east.z,
		"Each road must serve matching west and east plots"
	)
	assert(
		west.side == "West" and east.side == "East",
		"Wayfinding must match the plot coordinates"
	)
end
assert(#Config.plotSites(2) == 2, "Capacity should be configurable below six")

local slots = PlotRegistry.new(#plots)
for id = 1, #plots do
	assert(slots.join(100 + id) == id, "Each player must receive a distinct slot")
end
assert(slots.join(103) == 3, "Reprocessing a player must retain their assignment")
assert(
	slots.join(107) == nil and slots.join(108) == nil and slots.join(109) == nil,
	"Full servers must waitlist"
)
assert(slots.join(107) == nil, "Repeated enrollment cannot duplicate a waiting player")
assert(slots.leave(107) == nil, "A waiter who leaves has no assigned slot")
local slot, nextOwner = slots.leave(103)
assert(
	slot == 3 and nextOwner == 108 and slots.join(108) == 3,
	"First connected waiter must receive the freed slot"
)
slot, nextOwner = slots.leave(101)
assert(
	slot == 1 and nextOwner == 109 and slots.join(109) == 1,
	"The queue must promote exactly one player per slot"
)
slot, nextOwner = slots.leave(108)
assert(slot == 3 and nextOwner == nil and slots.join(110) == 3, "A freed slot must be reusable")

local cycle = Config.CycleSeconds
assert(cycle == 1200, "The default cycle must last twenty minutes")
close(Clock.hourAt(0, cycle, 16.5), 16.5)
close(Clock.hourAt(cycle / 4, cycle, 16.5), 22.5)
close(Clock.hourAt(cycle / 2, cycle, 16.5), 4.5)
close(Clock.hourAt(2 * cycle + cycle / 2, cycle, 16.5), 4.5)
close(Clock.daylightAt(0), 0)
close(Clock.daylightAt(12), 1)
assert(Clock.daylightAt(6) > 0 and Clock.daylightAt(6) < 1, "Dawn must transition through twilight")

print("City configuration, plot allocation, overflow, and day/night tests passed.")
