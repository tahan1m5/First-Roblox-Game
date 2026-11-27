--!strict

local function hourAt(elapsedSeconds: number, cycleSeconds: number, initialHour: number): number
	return (initialHour + (elapsedSeconds % cycleSeconds) / cycleSeconds * 24) % 24
end

local function daylightAt(hour: number): number
	-- Sunrise and sunset ease through twilight instead of switching abruptly.
	local sun = math.clamp(math.cos((hour - 12) * math.pi / 12) * 2 + 0.25, 0, 1)
	return sun * sun * (3 - 2 * sun)
end

return table.freeze({ hourAt = hourAt, daylightAt = daylightAt })
