--!strict

-- Session-scoped allocation. A full city keeps late arrivals in FIFO order.
local function new(capacity: number)
	assert(capacity >= 1 and capacity % 1 == 0, "Plot capacity must be a positive integer")

	local owners: { [number]: number } = {}
	local plotsByOwner: { [number]: number } = {}
	local queue: { number } = {}
	local waiting: { [number]: boolean } = {}

	local function assign(userId: number, plotId: number)
		owners[plotId] = userId
		plotsByOwner[userId] = plotId
	end

	local function join(userId: number): number?
		if plotsByOwner[userId] or waiting[userId] then
			return plotsByOwner[userId]
		end
		for plotId = 1, capacity do
			if owners[plotId] == nil then
				assign(userId, plotId)
				return plotId
			end
		end
		table.insert(queue, userId)
		waiting[userId] = true
		return nil
	end

	local function leave(userId: number): (number?, number?)
		if waiting[userId] then
			local index = table.find(queue, userId)
			if index then
				table.remove(queue, index)
			end
			waiting[userId] = nil
			return nil, nil
		end

		local plotId = plotsByOwner[userId]
		if not plotId then
			return nil, nil
		end
		plotsByOwner[userId] = nil
		owners[plotId] = nil

		local nextOwner = table.remove(queue, 1)
		if nextOwner then
			waiting[nextOwner] = nil
			assign(nextOwner, plotId)
		end
		return plotId, nextOwner
	end

	return table.freeze({ join = join, leave = leave })
end

return table.freeze({ new = new })
