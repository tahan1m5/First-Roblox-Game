--!strict

local Players = game:GetService("Players")

local PlotRegistry = require(script.Parent.PlotRegistry)

type Marker = { model: Model, label: TextLabel }

local function start(markers: { [number]: Marker })
	local registry = PlotRegistry.new(#markers)
	local players: { [number]: Player } = {}

	local function updateMarker(plotId: number, player: Player?)
		local marker = markers[plotId]
		marker.model:SetAttribute("OwnerUserId", if player then player.UserId else 0)
		marker.label.Text = ("HOTEL %02d\n%s"):format(
			plotId,
			if player then player.DisplayName else "AVAILABLE"
		)
		if player then
			player:SetAttribute("HotelPlotSide", marker.model:GetAttribute("PlotSide"))
			player:SetAttribute("HotelPlotId", plotId)
		end
	end

	local function onJoin(player: Player)
		if players[player.UserId] == player then
			return
		end
		players[player.UserId] = player
		local plotId = registry.join(player.UserId)
		if plotId then
			updateMarker(plotId, player)
		else
			player:SetAttribute("HotelPlotId", 0)
		end
	end

	local function onLeave(player: Player)
		if players[player.UserId] ~= player then
			return
		end
		players[player.UserId] = nil
		local plotId, nextOwner = registry.leave(player.UserId)
		if plotId then
			updateMarker(plotId, if nextOwner then players[nextOwner] else nil)
		end
	end

	Players.PlayerAdded:Connect(onJoin)
	Players.PlayerRemoving:Connect(onLeave)
	for _, player in Players:GetPlayers() do
		onJoin(player)
	end
end

return table.freeze({ start = start })
