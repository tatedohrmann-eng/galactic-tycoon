--!strict
-- Runs the bases: gives each player a base, builds what they bought, runs the droppers,
-- belts, upgraders and vaults, and handles rebirth (Ascend).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Debris = game:GetService("Debris")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local TycoonData = require(Shared.TycoonData)
local Models = require(Shared.Models)
local Format = require(Shared.Format)
local Remotes = require(Shared.Remotes)

local DataService = require(script.Parent.DataService)
local ShopService = require(script.Parent.ShopService)
local PlotBuilder = require(script.Parent.PlotBuilder)
local WorldBuilder = require(script.Parent.WorldBuilder)

local PlotService = {}

type Dropper = { item: TycoonData.Item, at: Vector3, nextDrop: number }

type PlotState = {
	plot: WorldBuilder.Plot,
	owner: Player?,
	models: { [string]: Model },
	buttons: { [string]: BasePart },
	droppers: { Dropper },
	vault: { [string]: number },
	vaultScreens: { TextLabel },
	beltMult: { [number]: number },
	drops: number,
	built: Folder,
	buttonFolder: Folder,
	dropFolder: Folder,
}

local states: { PlotState } = {}
local byPlayer: { [Player]: PlotState } = {}
local notify: RemoteEvent
local openShop: RemoteEvent
local debounce: { [Player]: { [string]: number } } = {}

local CURRENCY_SHORT: { [string]: string } = {}
for _, c in Config.Currencies do
	CURRENCY_SHORT[c.key] = c.short
end

local function cooldown(player: Player, key: string, seconds: number): boolean
	local now = os.clock()
	local t = debounce[player]
	if not t then
		t = {}
		debounce[player] = t
	end
	if (t[key] or 0) > now then
		return false
	end
	t[key] = now + seconds
	return true
end

local function playerFromHit(hit: BasePart): Player?
	local model = hit:FindFirstAncestorOfClass("Model")
	if not model then
		return nil
	end
	local hum = model:FindFirstChildOfClass("Humanoid")
	if not hum or hum.Health <= 0 then
		return nil
	end
	return Players:GetPlayerFromCharacter(model)
end

-- Income bonus: rebirths, 2x pass, VIP, Overdrive boost.
function PlotService.incomeMultiplier(player: Player): number
	local data = DataService.get(player)
	if not data then
		return 1
	end
	local m = 1 + data.rebirths * Config.RebirthBonus
	if ShopService.owns(player, "DoubleCash") then
		m *= 2
	end
	if ShopService.owns(player, "VIP") then
		m *= Config.VipMultiplier
	end
	if data.boostUntil > os.time() then
		m *= Config.BoostMultiplier
	end
	return m
end

function PlotService.highestFloor(player: Player): number
	local data = DataService.get(player)
	if not data then
		return 1
	end
	if data.items["f3_deck"] then
		return 3
	elseif data.items["f2_deck"] then
		return 2
	end
	return 1
end

local function floorUnlocked(data: DataService.PlayerData, floor: number): boolean
	return floor == 1 or data.items["f" .. floor .. "_deck"] == true
end

local function owned(state: PlotState, id: string): boolean
	return state.models[id] ~= nil
end

local function available(state: PlotState, data: DataService.PlayerData, item: TycoonData.Item): boolean
	if item.auto or owned(state, item.id) then
		return false
	end
	if not floorUnlocked(data, item.floor) then
		return false
	end
	return item.after == nil or owned(state, item.after :: string)
end

-- Vault ----------------------------------------------------------------------------------

local function vaultText(state: PlotState): string
	local lines = { "VAULT" }
	for _, c in Config.Currencies do
		local v = state.vault[c.key] or 0
		if v > 0 then
			table.insert(lines, Format.short(v) .. " " .. c.short)
		end
	end
	if #lines == 1 then
		table.insert(lines, "empty")
	end
	return table.concat(lines, "\n")
end

local function updateVault(state: PlotState)
	local text = vaultText(state)
	for _, l in state.vaultScreens do
		l.Text = text
	end
	if state.owner then
		state.owner:SetAttribute("Vault", text)
	end
end

local function collect(state: PlotState)
	local owner = state.owner
	if not owner then
		return
	end
	local data = DataService.get(owner)
	if not data then
		return
	end
	local any = false
	for key, v in state.vault do
		if v > 0 then
			(data :: any)[key] = ((data :: any)[key] or 0) + v
			state.vault[key] = 0
			any = true
		end
	end
	if any then
		DataService.touch(owner)
		updateVault(state)
	end
end

-- Drops ---------------------------------------------------------------------------------

local function spawnDrop(state: PlotState, d: Dropper)
	if state.drops >= Config.MaxDropsPerPlot then
		return
	end
	local item = d.item
	local voidsteel = math.random() < Config.VoidsteelChance[item.floor]
	local drop = if voidsteel then Models.voidsteelIngot() else Models.armorPiece(item.floor, item.piece or "helmet")
	drop.CFrame = CFrame.new(d.at) * CFrame.Angles(0, math.rad(math.random(0, 359)), 0)
	drop:SetAttribute("Value", item.value or 1)
	drop:SetAttribute("Currency", TycoonData.Floors[item.floor].currency)
	drop:SetAttribute("Floor", item.floor)
	if voidsteel then
		drop:SetAttribute("Voidsteel", 1)
	end
	drop.Parent = state.dropFolder
	pcall(function()
		drop:SetNetworkOwner(nil)
	end)
	state.drops += 1
	drop.Destroying:Connect(function()
		state.drops -= 1
	end)
	Debris:AddItem(drop, 40)
end

local function dropFromHit(hit: BasePart): BasePart?
	if hit:GetAttribute("Value") ~= nil then
		return hit
	end
	local parent = hit.Parent
	if parent and parent:IsA("BasePart") and parent:GetAttribute("Value") ~= nil then
		return parent
	end
	return nil
end

local function shipDrop(state: PlotState, drop: BasePart)
	if drop:GetAttribute("Shipped") then
		return
	end
	drop:SetAttribute("Shipped", true)
	local owner = state.owner
	if owner then
		local floor = drop:GetAttribute("Floor") :: number
		local value = (drop:GetAttribute("Value") :: number) * (state.beltMult[floor] or 1) * PlotService.incomeMultiplier(owner)
		local currency = drop:GetAttribute("Currency") :: string
		local voidsteel = drop:GetAttribute("Voidsteel") :: number?
		if ShopService.owns(owner, "AutoCollect") then
			DataService.add(owner, currency, value)
			if voidsteel then
				DataService.add(owner, "voidsteel", voidsteel)
			end
		else
			state.vault[currency] = (state.vault[currency] or 0) + value
			if voidsteel then
				state.vault.voidsteel = (state.vault.voidsteel or 0) + voidsteel
			end
			updateVault(state)
		end
		if voidsteel then
			notify:FireClient(owner, "A Voidsteel ingot came off the line! +" .. voidsteel .. " Voidsteel", Color3.fromRGB(190, 120, 255))
		end
	end
	drop:Destroy()
end

-- Building -------------------------------------------------------------------------------

local refreshButtons: (state: PlotState) -> ()
local buildItem: (state: PlotState, item: TycoonData.Item) -> ()

local function teleport(player: Player, cf: CFrame)
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if root then
		root.AssemblyLinearVelocity = Vector3.zero;
		(char :: Model):PivotTo(cf)
	end
end

local function liftArrival(state: PlotState, floor: number): CFrame
	return state.plot.cf * CFrame.new(-33, PlotBuilder.floorY(floor) + 3.5, 28)
end

local function rebirth(player: Player)
	local state = byPlayer[player]
	local data = DataService.get(player)
	if not state or not data then
		return
	end
	if not owned(state, TycoonData.RebirthItem) then
		notify:FireClient(player, "Build the Ascension Beacon on floor 3 to Ascend.", Color3.fromRGB(255, 120, 120))
		return
	end
	data.rebirths += 1
	local reward = Config.RebirthVoidsteel * data.rebirths
	data.voidsteel += reward
	data.credits = Config.StartingCredits
	data.marks = 0
	data.chits = 0
	data.items = {}
	DataService.touch(player)
	PlotService.reset(state)
	PlotService.restore(state, player)
	teleport(player, state.plot.cf * CFrame.new(0, 4, -36))
	for _, p in Players:GetPlayers() do
		notify:FireClient(p, player.DisplayName .. " ASCENDED! (x" .. data.rebirths .. ")", Color3.fromRGB(190, 120, 255))
	end
	notify:FireClient(player, string.format("Ascended! +%d Voidsteel, income now x%.1f", reward, 1 + data.rebirths * Config.RebirthBonus), Color3.fromRGB(190, 120, 255))
end

local function wire(state: PlotState, item: TycoonData.Item, model: Model)
	local kind = item.kind
	if kind == "belt" then
		local belt = model:FindFirstChild("Belt") :: BasePart
		local speed = belt:GetAttribute("Speed") :: number
		belt.AssemblyLinearVelocity = state.plot.cf.RightVector * speed
	elseif kind == "beltboost" then
		state.beltMult[item.floor] = item.mult or 1
		local beltModel = state.models["f" .. item.floor .. "_belt"]
		local belt = beltModel and beltModel:FindFirstChild("Belt") :: BasePart?
		if belt then
			belt.AssemblyLinearVelocity = state.plot.cf.RightVector * 15
		end
	elseif kind == "collector" then
		local intake = model:FindFirstChild("Intake") :: BasePart
		intake.Touched:Connect(function(hit)
			local drop = dropFromHit(hit)
			if drop and drop:IsDescendantOf(state.dropFolder) then
				shipDrop(state, drop)
			end
		end)
	elseif kind == "collectpad" then
		local pad = model:FindFirstChild("CollectPad") :: BasePart
		local screen = model:FindFirstChild("VaultScreen")
		local text = screen and screen:FindFirstChild("VaultText", true) :: TextLabel?
		if text then
			table.insert(state.vaultScreens, text)
			text.Text = vaultText(state)
		end
		pad.Touched:Connect(function(hit)
			local p = playerFromHit(hit)
			if p and p == state.owner and cooldown(p, "collect", 0.5) then
				collect(state)
			end
		end)
	elseif kind == "lift" then
		for _, pad in model:GetChildren() do
			local dir = pad:GetAttribute("Lift")
			if pad:IsA("BasePart") and dir then
				pad.Touched:Connect(function(hit)
					local p = playerFromHit(hit)
					if not p or not cooldown(p, "lift", 1.2) then
						return
					end
					local target = item.floor + (dir :: number)
					local ownerData = state.owner and DataService.get(state.owner)
					if target < 1 or target > 3 or not ownerData then
						return
					end
					if not floorUnlocked(ownerData, target) then
						if p == state.owner then
							notify:FireClient(p, "Build Floor " .. target .. " first!", Color3.fromRGB(255, 200, 90))
						end
						return
					end
					teleport(p, liftArrival(state, target))
				end)
			end
		end
	elseif kind == "dropper" then
		local at = model:GetAttribute("DropAt") :: Vector3
		table.insert(state.droppers, { item = item, at = at, nextDrop = os.clock() + math.random() })
	elseif kind == "upgrader" then
		local scanner = model:FindFirstChild("Scanner") :: BasePart
		local tag = "U_" .. item.id
		scanner.Touched:Connect(function(hit)
			local drop = dropFromHit(hit)
			if drop and not drop:GetAttribute(tag) then
				drop:SetAttribute(tag, true)
				drop:SetAttribute("Value", (drop:GetAttribute("Value") :: number) * (item.mult or 1))
				local sparkle = Instance.new("Sparkles")
				sparkle.SparkleColor = TycoonData.Floors[item.floor].accent
				sparkle.Parent = drop
				Debris:AddItem(sparkle, 1)
			end
		end)
	elseif kind == "shield" then
		local shield = model:FindFirstChild("Shield") :: BasePart
		shield.Touched:Connect(function(hit)
			local p = playerFromHit(hit)
			if p and p ~= state.owner and cooldown(p, "shield", 0.5) then
				teleport(p, state.plot.cf * CFrame.new(0, 4, -58) * CFrame.Angles(0, math.rad(180), 0))
				notify:FireClient(p, "This base's energy shield pushed you back!", Color3.fromRGB(120, 200, 255))
			end
		end)
	elseif kind == "armory" then
		local prompt = model:FindFirstChild("ArmoryPrompt", true) :: ProximityPrompt?
		if prompt then
			prompt.Triggered:Connect(function(p)
				openShop:FireClient(p, "Blasters")
			end)
		end
	elseif kind == "beacon" then
		local prompt = model:FindFirstChild("AscendPrompt", true) :: ProximityPrompt?
		if prompt then
			prompt.Triggered:Connect(function(p)
				if p == state.owner then
					openShop:FireClient(p, "Ascend")
				end
			end)
		end
	end
end

buildItem = function(state: PlotState, item: TycoonData.Item)
	if state.models[item.id] then
		return
	end
	local model = PlotBuilder.build(state.built, state.plot.cf, item)
	state.models[item.id] = model
	wire(state, item, model)
	-- A new floor builds its free starter machines.
	local unlocks = (item :: any).unlocks
	if unlocks then
		for _, other in TycoonData.List do
			if other.floor == unlocks and other.auto then
				buildItem(state, other)
			end
		end
	end
end

local function priceText(item: TycoonData.Item): string
	if item.cost <= 0 then
		return "FREE"
	end
	return Format.short(item.cost) .. " " .. CURRENCY_SHORT[item.currency]
end

local function buy(state: PlotState, item: TycoonData.Item)
	local owner = state.owner
	local data = owner and DataService.get(owner)
	if not owner or not data or not available(state, data, item) then
		return
	end
	if not DataService.spend(owner, item.currency, item.cost) then
		if cooldown(owner, "poor", 1.5) then
			notify:FireClient(owner, "Not enough " .. item.currency .. " for " .. item.name, Color3.fromRGB(255, 120, 120))
		end
		return
	end
	data.items[item.id] = true
	buildItem(state, item)
	refreshButtons(state)
	DataService.touch(owner)
	if (item :: any).unlocks then
		notify:FireClient(owner, TycoonData.Floors[(item :: any).unlocks].name .. " unlocked! Take the Gravity Lift up.", Color3.fromRGB(120, 255, 170))
	end
end

refreshButtons = function(state: PlotState)
	local owner = state.owner
	local data = owner and DataService.get(owner)
	if not owner or not data then
		return
	end
	for _, item in TycoonData.List do
		local should = available(state, data, item)
		local pad = state.buttons[item.id]
		if should and not pad then
			pad = PlotBuilder.button(state.buttonFolder, state.plot.cf, item, priceText(item))
			state.buttons[item.id] = pad;
			(pad :: BasePart).Touched:Connect(function(hit)
				local p = playerFromHit(hit)
				if p and p == state.owner and cooldown(p, "btn_" .. item.id, 0.6) then
					buy(state, item)
				end
			end)
		elseif not should and pad then
			pad:Destroy()
			state.buttons[item.id] = nil
		end
	end
	-- color: green if you can afford it, red if not
	for id, pad in state.buttons do
		local item = TycoonData.ById[id]
		local afford = ((data :: any)[item.currency] or 0) >= item.cost
		pad.Color = if afford then Color3.fromRGB(80, 255, 120) else Color3.fromRGB(255, 70, 70)
	end
end

-- Owning a base --------------------------------------------------------------------------

function PlotService.reset(state: PlotState)
	state.built:ClearAllChildren()
	state.buttonFolder:ClearAllChildren()
	state.dropFolder:ClearAllChildren()
	state.models = {}
	state.buttons = {}
	state.droppers = {}
	state.vaultScreens = {}
	state.beltMult = {}
	state.drops = 0
	for _, c in Config.Currencies do
		state.vault[c.key] = 0
	end
end

function PlotService.restore(state: PlotState, player: Player)
	local data = DataService.get(player)
	if not data then
		return
	end
	for _, item in TycoonData.List do
		if item.floor == 1 and item.auto then
			buildItem(state, item)
		end
	end
	-- Build bought items in list order so belts exist before belt boosts.
	for _, item in TycoonData.List do
		if data.items[item.id] then
			buildItem(state, item)
		end
	end
	refreshButtons(state)
	updateVault(state)
end

function PlotService.get(player: Player): PlotState?
	return byPlayer[player]
end

function PlotService.homeCFrame(player: Player): CFrame?
	local state = byPlayer[player]
	return state and state.plot.cf * CFrame.new(0, 4, -36)
end

-- Is this position inside the player's own base?
function PlotService.inOwnBase(player: Player, pos: Vector3): boolean
	local state = byPlayer[player]
	if not state then
		return false
	end
	local localPos = state.plot.cf:PointToObjectSpace(pos)
	return math.abs(localPos.X) < 47 and math.abs(localPos.Z) < 47 and localPos.Y > -5 and localPos.Y < Config.FloorHeight * 3 + 10
end

function PlotService.assign(player: Player)
	if byPlayer[player] then
		return
	end
	for _, state in states do
		if state.owner == nil then
			state.owner = player
			byPlayer[player] = state
			state.plot.sign.Text = player.DisplayName .. "'s Base"
			player:SetAttribute("BaseIndex", state.plot.index)
			PlotService.restore(state, player)
			teleport(player, state.plot.cf * CFrame.new(0, 4, -36))
			return
		end
	end
	notify:FireClient(player, "All bases are taken. Explore the station!", Color3.fromRGB(255, 200, 90))
end

function PlotService.release(player: Player)
	local state = byPlayer[player]
	if not state then
		return
	end
	byPlayer[player] = nil
	state.owner = nil
	PlotService.reset(state)
	state.plot.sign.Text = "EMPTY BASE"
end

function PlotService.start(world: WorldBuilder.World)
	notify = Remotes.event("Notify")
	openShop = Remotes.event("OpenShop")
	for _, plot in world.plots do
		local state: PlotState = {
			plot = plot,
			owner = nil,
			models = {},
			buttons = {},
			droppers = {},
			vault = {},
			vaultScreens = {},
			beltMult = {},
			drops = 0,
			built = plot.folder:WaitForChild("Built") :: Folder,
			buttonFolder = plot.folder:WaitForChild("Buttons") :: Folder,
			dropFolder = plot.folder:WaitForChild("Drops") :: Folder,
		}
		table.insert(states, state)
	end

	Remotes.event("Rebirth").OnServerEvent:Connect(function(player)
		if cooldown(player, "rebirth", 3) then
			rebirth(player)
		end
	end)
	Remotes.event("Collect").OnServerEvent:Connect(function(player)
		local state = byPlayer[player]
		-- The HUD button only works while you're inside your base.
		local char = player.Character
		local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
		if state and root and PlotService.inOwnBase(player, root.Position) and cooldown(player, "collect", 0.5) then
			collect(state)
		end
	end)

	-- Repaint buttons when money changes.
	DataService.changed.Event:Connect(function(player: Player)
		local state = byPlayer[player]
		if state then
			refreshButtons(state)
		end
	end)

	-- Droppers
	RunService.Heartbeat:Connect(function()
		local now = os.clock()
		for _, state in states do
			local owner = state.owner
			if owner then
				local interval = if ShopService.owns(owner, "FastPresses") then Config.FastDropSeconds else Config.DropSeconds
				for _, d in state.droppers do
					if now >= d.nextDrop then
						d.nextDrop = now + interval
						spawnDrop(state, d)
					end
				end
			end
		end
	end)

	Players.PlayerRemoving:Connect(function(player)
		PlotService.release(player)
		debounce[player] = nil
	end)
end

return PlotService
