--!strict

local Players = game:GetService("Players")
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local gui = Instance.new("ScreenGui")
gui.Name = "MonsterCityArrival"
gui.ResetOnSpawn = false

local card = Instance.new("Frame")
card.Name = "ArrivalCard"
card.BackgroundColor3 = Color3.fromRGB(25, 23, 25)
card.BackgroundTransparency = 0.09
card.BorderSizePixel = 0
card.AnchorPoint = Vector2.new(0.5, 0)
card.Position = UDim2.new(0.5, 0, 0, 8)
card.Size = UDim2.new(0.78, 0, 0, 64)
card.Parent = gui

local limit = Instance.new("UISizeConstraint")
limit.MaxSize = Vector2.new(320, 64)
limit.Parent = card

local outline = Instance.new("UIStroke")
outline.Color = Color3.fromRGB(180, 154, 88)
outline.Thickness = 1
outline.Parent = card

local title = Instance.new("TextLabel")
title.Name = "CityName"
title.BackgroundTransparency = 1
title.Size = UDim2.new(1, -16, 0, 28)
title.Position = UDim2.fromOffset(8, 3)
title.Font = Enum.Font.Antique
title.Text = "MONSTER CITY"
title.TextColor3 = Color3.fromRGB(220, 190, 118)
title.TextSize = 21
title.Parent = card

local direction = Instance.new("TextLabel")
direction.Name = "PlotDirection"
direction.BackgroundTransparency = 1
direction.Size = UDim2.new(1, -16, 0, 29)
direction.Position = UDim2.fromOffset(8, 29)
direction.Font = Enum.Font.GothamMedium
direction.TextColor3 = Color3.fromRGB(241, 225, 193)
direction.TextWrapped = true
direction.TextSize = 13
direction.Parent = card

local function update()
	local plotId = player:GetAttribute("HotelPlotId")
	local side = player:GetAttribute("HotelPlotSide")
	if type(plotId) ~= "number" then
		direction.Text = "Checking for a hotel plot…"
	elseif plotId == 0 then
		direction.Text = "Plots are full. Explore while you wait."
	elseif type(side) == "string" then
		local crossing = ({ "North", "Plaza", "South" })[math.ceil(plotId / 2)]
		direction.Text = ("Hotel %02d  •  %s side, %s crossing"):format(plotId, side, crossing)
	end
end

player:GetAttributeChangedSignal("HotelPlotId"):Connect(update)
player:GetAttributeChangedSignal("HotelPlotSide"):Connect(update)
update()
gui.Parent = playerGui
