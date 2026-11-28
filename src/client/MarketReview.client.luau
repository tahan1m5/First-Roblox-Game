--!strict
-- One client receipt when the private showcase streams in near the village.
local tags = game:GetService("CollectionService")
local provider = game:GetService("ContentProvider")
local started = false
local function verify(court: Instance)
	if started then
		return
	end
	local ids = court:GetAttribute("ContentIds")
	if typeof(ids) ~= "string" then
		return
	end
	started = true
	local references = string.split(ids, ",")
	local loaded = 0
	local ok = pcall(function()
		provider:PreloadAsync(references, function(id, status)
			if status == Enum.AssetFetchStatus.Success then
				loaded += 1
			else
				warn("[Market art] " .. id .. " " .. status.Name)
			end
		end)
	end)
	print(
		string.format(
			"[Market art] client fetch: %d/%d succeeded (completed=%s)",
			loaded,
			#references,
			tostring(ok)
		)
	)
end
tags:GetInstanceAddedSignal("MarketArtReview"):Connect(verify)
for _, court in tags:GetTagged("MarketArtReview") do
	task.spawn(verify, court)
end
