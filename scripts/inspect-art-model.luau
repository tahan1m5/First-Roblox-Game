--!strict
-- Offline inspection of a quarantined Roblox model. Never parent it to a game.
local fs = require("@lune/fs")
local process = require("@lune/process")
local roblox = require("@lune/roblox")

local input = assert(process.args[1], "Pass a quarantined .rbxm or .rbxmx file")
assert(input:lower():match("%.rbxmx?$"), "Expected a Roblox model file")
local bytes = fs.readFile(input)
assert(#bytes <= 20 * 1024 * 1024, "Review large packs as individual models")
local roots = roblox.deserializeModel(bytes)
local problems = {}
local ids = {}
local meshCount = 0
local classes = { Model = true, Folder = true, MeshPart = true, SurfaceAppearance = true }
local channels = {
	MeshPart = { "MeshContent", "TextureContent" },
	SurfaceAppearance = {
		"ColorMapContent",
		"NormalMapContent",
		"RoughnessMapContent",
		"MetalnessMapContent",
		"EmissiveMaskContent",
	},
}

local function inspect(item)
	local path = item:GetFullName()
	if not classes[item.ClassName] then
		table.insert(problems, path .. " contains " .. item.ClassName)
		return
	end
	if #item:GetTags() > 0 or next(item:GetAttributes()) then
		table.insert(problems, path .. " carries tags or attributes")
	end
	if item:IsA("MeshPart") then
		meshCount += 1
		if not item.Anchored or item.CanCollide or item.CanTouch then
			table.insert(problems, path .. " needs static, decorative physics settings")
		end
		if item.MaterialVariant ~= "" then
			table.insert(problems, path .. " references a separate material variant")
		end
	end
	for _, key in channels[item.ClassName] or {} do
		local content = item[key]
		if content.SourceType.Name == "None" and key ~= "MeshContent" then
			continue
		end
		local id = (content.Uri or ""):match("^rbxassetid://([1-9]%d*)$")
		if not id then
			table.insert(problems, path .. "." .. key .. " needs an explicit Roblox asset ID")
		else
			ids[id] = true
			print(path .. "." .. key .. " = " .. id)
		end
	end
end

for _, root in roots do
	inspect(root)
	for _, item in root:GetDescendants() do
		inspect(item)
	end
end
assert(#problems == 0, table.concat(problems, "\n"))
assert(meshCount > 0, "No mesh geometry to review")
local count = 0
for _ in ids do
	count += 1
end
print(
	string.format(
		"Static inventory: %d meshes, %d referenced IDs to verify with the owner.",
		meshCount,
		count
	)
)
