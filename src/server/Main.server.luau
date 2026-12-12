--!strict
-- Starts the game.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Remotes = require(Shared.Remotes)
local Format = require(Shared.Format)

local DataService = require(script.Parent.DataService)
local ShopService = require(script.Parent.ShopService)
local PlotService = require(script.Parent.PlotService)
local GearService = require(script.Parent.GearService)
local WorldBuilder = require(script.Parent.WorldBuilder)

-- Create every remote up front so clients can find them.
local DataRemote = Remotes.event("Data")
for _, name in { "Notify", "OpenShop", "Buy", "BuyGear", "Fire", "Swing", "Jet", "Rebirth", "Collect", "RequestData" } do
	Remotes.event(name)
end
local Notify = Remotes.event("Notify")

local world = WorldBuilder.build()
DataService.start()
ShopService.start()
PlotService.start(world)
GearService.start(world)

-- Robux products ----------------------------------------------------------------------
ShopService.grantProduct = function(player: Player, key: string): boolean
	local info = Config.Products[key]
	local data = DataService.get(player)
	if not info or not data then
		return false
	end
	if info.kind == "currency" then
		local amount = info.amount
		if info.currency ~= "voidsteel" then
			amount *= 1 + data.rebirths -- packs grow with you
		end
		DataService.add(player, info.currency, amount)
		Notify:FireClient(player, "+" .. Format.short(amount) .. " " .. info.name, Color3.fromRGB(255, 210, 80))
	elseif info.kind == "boost" then
		data.boostUntil = math.max(os.time(), data.boostUntil) + info.minutes * 60
		DataService.touch(player)
		Notify:FireClient(player, "OVERDRIVE! 3x income for " .. info.minutes .. " minutes", Color3.fromRGB(255, 210, 80))
	else
		return false
	end
	DataService.save(player)
	return true
end

-- Name tag over your head: rank, VIP in gold.
local function updateTag(player: Player)
	local char = player.Character
	local head = char and char:FindFirstChild("Head")
	local data = DataService.get(player)
	if not head or not data then
		return
	end
	local vip = ShopService.owns(player, "VIP")
	local tag = head:FindFirstChild("RankTag") :: BillboardGui?
	if not tag then
		local bb = Instance.new("BillboardGui")
		bb.Name = "RankTag"
		bb.Size = UDim2.fromOffset(180, 26)
		bb.StudsOffset = Vector3.new(0, 2.6, 0)
		bb.MaxDistance = 70
		local label = Instance.new("TextLabel")
		label.Name = "Label"
		label.Size = UDim2.fromScale(1, 1)
		label.BackgroundTransparency = 1
		label.TextScaled = true
		label.Font = Enum.Font.Michroma
		label.TextStrokeTransparency = 0.3
		label.Parent = bb
		bb.Parent = head
		tag = bb
	end
	local ranks = { "Cadet", "Foreman", "Overseer", "Warlord" }
	local rank = ranks[math.min(PlotService.highestFloor(player) + (if data.rebirths > 0 then 1 else 0), #ranks)]
	local parts = {}
	if vip then
		table.insert(parts, "COMMANDER")
	end
	table.insert(parts, rank)
	if data.rebirths > 0 then
		table.insert(parts, "Ascended x" .. data.rebirths)
	end
	local label = (tag :: BillboardGui):FindFirstChild("Label") :: TextLabel
	label.Text = table.concat(parts, " | ")
	label.TextColor3 = if vip then Color3.fromRGB(255, 210, 60) else Color3.fromRGB(150, 210, 255)
end

local function sendData(player: Player)
	local data = DataService.get(player)
	if not data then
		return
	end
	local state = PlotService.get(player)
	DataRemote:FireClient(player, {
		credits = math.floor(data.credits),
		marks = math.floor(data.marks),
		chits = math.floor(data.chits),
		voidsteel = math.floor(data.voidsteel),
		rebirths = data.rebirths,
		multiplier = PlotService.incomeMultiplier(player),
		boostLeft = math.max(0, data.boostUntil - os.time()),
		passes = ShopService.ownedList(player),
		gear = GearService.ownedList(player),
		floor = PlotService.highestFloor(player),
		canAscend = data.items["f3_beacon"] == true,
		hasBase = state ~= nil,
	})
	updateTag(player)
end

DataService.changed.Event:Connect(sendData)
ShopService.passesChanged.Event:Connect(sendData)
Remotes.event("RequestData").OnServerEvent:Connect(sendData)

local function onPlayer(player: Player)
	player.CharacterAdded:Connect(function(char)
		task.wait(0.3)
		local home = PlotService.homeCFrame(player)
		if home then
			char:PivotTo(home)
		end
		GearService.refresh(player)
		updateTag(player)
	end)
	DataService.load(player)
	PlotService.assign(player)
	if player.Character then
		GearService.refresh(player)
	end
	sendData(player)
end

Players.PlayerAdded:Connect(onPlayer)
for _, p in Players:GetPlayers() do
	task.spawn(onPlayer, p)
end

-- Keep the boost timer on everyone's screen honest.
task.spawn(function()
	while true do
		task.wait(5)
		for _, p in Players:GetPlayers() do
			local data = DataService.get(p)
			if data and data.boostUntil > os.time() - 6 and data.boostUntil <= os.time() + 5 then
				sendData(p)
			end
		end
	end
end)
