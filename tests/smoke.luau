--!strict

local function sum(values: { number }): number
	local total = 0
	for _, value in values do
		total += value
	end
	return total
end

assert(sum({}) == 0, "empty input must sum to zero")
assert(sum({ 2, -3, 7 }) == 6, "typed Luau iteration produced the wrong result")
print("Standalone Luau smoke test passed (2 assertions).")
