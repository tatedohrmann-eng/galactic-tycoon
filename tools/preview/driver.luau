-- What to dump for the preview pictures.
local Models = __req("Models")
local GearData = __req("GearData")
local TycoonData = __req("TycoonData")
local PlotBuilder = __req("PlotBuilder")
local WorldBuilder = __req("WorldBuilder")

for f = 1, 3 do
	for _, piece in { "helmet", "chest", "gauntlet", "pack" } do
		dumpParts(Models.armorPiece(f, piece), "armor_" .. f .. "_" .. piece)
	end
end
dumpParts(Models.voidsteelIngot(), "armor_void")
for _, g in GearData.List do
	dumpParts(Models.tool(g.id), "gear_" .. g.id)
end
dumpParts(Models.rocketPack(), "rocketpack")

local function base(maxFloor: number, label: string)
	local folder = Instance.new("Folder")
	local pad = Instance.new("Part")
	pad.Size = Vector3.new(92, 2, 92)
	pad.CFrame = CFrame.new(0, -1, 0)
	pad.Color = Color3.fromRGB(70, 78, 92)
	pad.Material = "DiamondPlate"
	pad.Parent = folder
	for _, item in TycoonData.List do
		local f = item.floor
		local unlocks = (item :: any).unlocks
		if f <= maxFloor and (not unlocks or unlocks <= maxFloor) then
			PlotBuilder.build(folder, CFrame.new(), item)
		end
	end
	dumpParts(folder, label)
end
base(1, "base_floor1")
base(3, "base_full")

local world = WorldBuilder.build()
dumpParts(world.folder, "world")
