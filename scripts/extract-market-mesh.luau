-- Read only the mesh reference from the returned, unparented Roblox package.
local fs = require("@lune/fs")
local r = require("@lune/roblox")
local process = require("@lune/process")
local allowed =
	{ Folder = true, Model = true, MeshPart = true, SurfaceAppearance = true, PackageLink = true }
local descriptor
local id
local function inspect(item)
	assert(allowed[item.ClassName], "Unexpected import class: " .. item.ClassName)
	if item:IsA("MeshPart") then
		assert(not id, "Expected one mesh per reviewed GLB")
		local content = item.MeshContent.Uri or ""
		id = assert(
			content:match("^rbxassetid://([1-9]%d*)$")
				or content:match("^https?://www%.roblox%.com/asset/%?id=([1-9]%d*)$"),
			"Unexpected mesh URI"
		)
		local size = item.Size
		local initial = item.InitialSize
		assert(
			math.min(initial.X, initial.Y, initial.Z) > 0,
			"Roblox package lacks intrinsic mesh dimensions"
		)
		local components = { item.CFrame:GetComponents() }
		descriptor = {
			meshId = id,
			nativeSize = { size.X, size.Y, size.Z },
			initial = { initial.X, initial.Y, initial.Z },
			orientation = table.move(components, 4, 12, 1, {}),
		}
	end
end
for _, root in r.deserializeModel(fs.readFile(process.args[1])) do
	inspect(root)
	for _, item in root:GetDescendants() do
		inspect(item)
	end
end
assert(descriptor, "No MeshPart in imported package")
print(require("@lune/serde").encode("json", descriptor))
