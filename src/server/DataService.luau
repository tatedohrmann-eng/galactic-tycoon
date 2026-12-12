--!strict
-- Loads and saves each player's money, base progress, gear and rebirths.
-- To test saving in Studio: Game Settings > Security > "Enable Studio Access to API Services".

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Format = require(Shared.Format)

export type PlayerData = {
	credits: number,
	marks: number,
	chits: number,
	voidsteel: number,
	rebirths: number,
	items: { [string]: boolean }, -- buttons bought in the base
	gear: { [string]: boolean }, -- blasters bought with in-game money
	testPasses: { [string]: boolean }, -- passes "bought" for free while testing in Studio
	boostUntil: number, -- os.time() when the Overdrive boost ends
	equipped: string?,
}

local DataService = {}
DataService.changed = Instance.new("BindableEvent") -- fires (player) when data changes

local store: DataStore? = nil
pcall(function()
	store = DataStoreService:GetDataStore(Config.DataStoreName)
end)

local profiles: { [Player]: PlayerData } = {}
local canSave: { [Player]: boolean } = {}

local function key(player: Player): string
	return "player_" .. player.UserId
end

local function fresh(): PlayerData
	return {
		credits = Config.StartingCredits,
		marks = 0,
		chits = 0,
		voidsteel = 0,
		rebirths = 0,
		items = {},
		gear = {},
		testPasses = {},
		boostUntil = 0,
	}
end

function DataService.get(player: Player): PlayerData?
	return profiles[player]
end

function DataService.load(player: Player)
	local data = fresh()
	local ok = store == nil
	if store then
		local success, result = pcall(function()
			return (store :: DataStore):GetAsync(key(player))
		end)
		ok = success
		if success and type(result) == "table" then
			for _, field in { "credits", "marks", "chits", "voidsteel", "rebirths", "boostUntil" } do
				local v = tonumber(result[field])
				if v then
					(data :: any)[field] = v
				end
			end
			if type(result.items) == "table" then
				data.items = result.items
			end
			if type(result.gear) == "table" then
				data.gear = result.gear
			end
		elseif not success then
			warn("[Data] Could not load", player.Name, result)
		end
	end
	profiles[player] = data
	canSave[player] = ok and store ~= nil

	local stats = Instance.new("Folder")
	stats.Name = "leaderstats"
	local credits = Instance.new("StringValue")
	credits.Name = "Credits"
	credits.Value = Format.short(data.credits)
	credits.Parent = stats
	local rebirths = Instance.new("IntValue")
	rebirths.Name = "Ascends"
	rebirths.Value = data.rebirths
	rebirths.Parent = stats
	stats.Parent = player
	DataService.changed:Fire(player)
end

-- Call after changing a player's data, to update leaderstats and the client.
function DataService.touch(player: Player)
	local data = profiles[player]
	local stats = player:FindFirstChild("leaderstats")
	if data and stats then
		(stats :: any).Credits.Value = Format.short(data.credits);
		(stats :: any).Ascends.Value = data.rebirths
	end
	DataService.changed:Fire(player)
end

function DataService.add(player: Player, currency: string, amount: number)
	local data = profiles[player]
	if not data then
		return
	end
	(data :: any)[currency] = ((data :: any)[currency] or 0) + amount
	DataService.touch(player)
end

-- Takes money if the player has enough. Returns true if it worked.
function DataService.spend(player: Player, currency: string, amount: number): boolean
	local data = profiles[player]
	if not data then
		return false
	end
	local have = (data :: any)[currency] or 0
	if have < amount then
		return false
	end
	(data :: any)[currency] = have - amount
	DataService.touch(player)
	return true
end

function DataService.save(player: Player)
	local data = profiles[player]
	if not data or not canSave[player] or not store then
		return
	end
	local payload = {
		credits = math.floor(data.credits),
		marks = math.floor(data.marks),
		chits = math.floor(data.chits),
		voidsteel = math.floor(data.voidsteel),
		rebirths = data.rebirths,
		items = data.items,
		gear = data.gear,
		boostUntil = data.boostUntil,
	}
	local ok, err = pcall(function()
		(store :: DataStore):SetAsync(key(player), payload)
	end)
	if not ok then
		warn("[Data] Could not save", player.Name, err)
	end
end

function DataService.start()
	Players.PlayerRemoving:Connect(function(player)
		DataService.save(player)
		profiles[player] = nil
		canSave[player] = nil
	end)
	game:BindToClose(function()
		for _, player in Players:GetPlayers() do
			task.spawn(DataService.save, player)
		end
		task.wait(2)
	end)
	task.spawn(function()
		while true do
			task.wait(90)
			for _, player in Players:GetPlayers() do
				task.spawn(DataService.save, player)
			end
		end
	end)
end

return DataService
