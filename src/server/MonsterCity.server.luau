--!strict

local Lighting = game:GetService("Lighting")

local Config = require(script.Parent.Config.CityConfig)
local CityBuilder = require(script.Parent.WorldGeneration.CityBuilder)
local CityClock = require(script.Parent.Systems.CityClock)
local PlotService = require(script.Parent.Systems.PlotService)

local _, markers = CityBuilder.build({
	Instance = Instance,
	Vector2 = Vector2,
	Vector3 = Vector3,
	CFrame = CFrame,
	Color3 = Color3,
	Enum = Enum,
	UDim2 = UDim2,
}, workspace, Config, Config.plotSites(Config.PlotCount))
PlotService.start(markers)

local nightAmbient = Color3.fromRGB(75, 66, 111)
local dayAmbient = Color3.fromRGB(137, 119, 145)
local nightOutside = Color3.fromRGB(76, 83, 132)
local dayOutside = Color3.fromRGB(157, 146, 159)
local startedAt = workspace:GetServerTimeNow()

while true do
	local hour = CityClock.hourAt(
		workspace:GetServerTimeNow() - startedAt,
		Config.CycleSeconds,
		Config.InitialClockHour
	)
	local daylight = CityClock.daylightAt(hour)
	local cityMinutes = math.floor(hour * 60)
	-- TimeOfDay replicates to clients. ClockTime is a local derived property.
	Lighting.TimeOfDay = ("%02d:%02d:00"):format(math.floor(cityMinutes / 60), cityMinutes % 60)
	Lighting.Brightness = 0.8 + 1.35 * daylight
	Lighting.Ambient = nightAmbient:Lerp(dayAmbient, daylight)
	Lighting.OutdoorAmbient = nightOutside:Lerp(dayOutside, daylight)
	task.wait(Config.LightingUpdateSeconds)
end
