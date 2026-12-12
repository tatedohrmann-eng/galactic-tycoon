--!strict
-- Every button in a base: what it builds, what it costs and what it needs first.
-- Positions are in "base space": the base is 90 x 90 studs, X runs left/right,
-- Z runs from the entrance (-45) to the back wall (+45). Each floor is stacked on top.
--
-- To add a button: copy a line, give it a new id, pick a kind, cost and `after`.

local TycoonData = {}

export type Item = {
	id: string,
	floor: number,
	kind: string,
	name: string,
	cost: number,
	currency: string, -- "credits" | "marks" | "chits" | "voidsteel"
	after: string?, -- button only shows once this item is bought
	auto: boolean?, -- built for free when its floor unlocks
	x: number?,
	value: number?, -- droppers: money per armor piece
	piece: string?, -- droppers: which armor piece they make
	mult: number?, -- upgraders / belt boost
	order: number,
}

-- The three armor lines -------------------------------------------------------------
TycoonData.Floors = {
	{
		name = "Legion Armor Works",
		about = "Clone-style soldier armor",
		currency = "credits",
		armor = { base = Color3.fromRGB(236, 236, 230), trim = Color3.fromRGB(230, 130, 40), visor = Color3.fromRGB(25, 30, 40), material = Enum.Material.SmoothPlastic },
		accent = Color3.fromRGB(80, 170, 255),
		floorColor = Color3.fromRGB(70, 78, 92),
	},
	{
		name = "Dominion Foundry",
		about = "White imperial-style armor",
		currency = "marks",
		armor = { base = Color3.fromRGB(248, 248, 250), trim = Color3.fromRGB(40, 42, 48), visor = Color3.fromRGB(15, 15, 20), material = Enum.Material.SmoothPlastic },
		accent = Color3.fromRGB(230, 235, 255),
		floorColor = Color3.fromRGB(58, 60, 68),
	},
	{
		name = "Eclipse Forge",
		about = "Dark elite armor",
		currency = "chits",
		armor = { base = Color3.fromRGB(28, 26, 32), trim = Color3.fromRGB(200, 30, 40), visor = Color3.fromRGB(255, 40, 40), material = Enum.Material.Metal },
		accent = Color3.fromRGB(255, 50, 60),
		floorColor = Color3.fromRGB(34, 30, 38),
	},
}

local list: { Item } = {}
local byId: { [string]: Item } = {}

local function add(floor: number, item: { [string]: any })
	item.floor = floor
	item.currency = item.currency or TycoonData.Floors[floor].currency
	item.cost = item.cost or 0
	item.order = #list + 1
	table.insert(list, item :: any)
	byId[item.id] = item :: any
end

-- Floor 1: Legion Armor Works (Credits) ------------------------------------------------
add(1, { id = "f1_belt", kind = "belt", name = "Assembly Belt", auto = true })
add(1, { id = "f1_collector", kind = "collector", name = "Shipping Bay", auto = true })
add(1, { id = "f1_pad", kind = "collectpad", name = "Vault", auto = true })
add(1, { id = "f1_lift", kind = "lift", name = "Gravity Lift", auto = true })
add(1, { id = "f1_d1", kind = "dropper", name = "Helmet Press", cost = 0, x = -26, value = 5, piece = "helmet" })
add(1, { id = "f1_wallback", kind = "wall", name = "Back Wall", cost = 100, after = "f1_d1", which = "back" })
add(1, { id = "f1_d2", kind = "dropper", name = "Chest Plate Press", cost = 250, x = -18, value = 12, piece = "chest", after = "f1_d1" })
add(1, { id = "f1_up1", kind = "upgrader", name = "Stripe Painter", cost = 700, x = 9, mult = 1.5, after = "f1_d2" })
add(1, { id = "f1_d3", kind = "dropper", name = "Gauntlet Press", cost = 1400, x = -10, value = 28, piece = "gauntlet", after = "f1_up1" })
add(1, { id = "f1_wallsides", kind = "wall", name = "Side Walls", cost = 2000, after = "f1_wallback", which = "sides" })
add(1, { id = "f1_lights", kind = "lights", name = "Hangar Lights", cost = 1500, after = "f1_d2" })
add(1, { id = "f1_armory", kind = "armory", name = "Armory Terminal", cost = 3000, after = "f1_d3" })
add(1, { id = "f1_d4", kind = "dropper", name = "Jump Pack Press", cost = 5500, x = -2, value = 65, piece = "pack", after = "f1_d3" })
add(1, { id = "f1_shield", kind = "shield", name = "Energy Shield Gate", cost = 4000, after = "f1_wallsides" })
add(1, { id = "f1_boost", kind = "beltboost", name = "Turbo Belt", cost = 8000, mult = 1.25, after = "f1_d4" })
add(1, { id = "f1_up2", kind = "upgrader", name = "Visor Fitter", cost = 11000, x = 20, mult = 2, after = "f1_boost" })
add(1, { id = "f1_wallfront", kind = "wall", name = "Front Wall", cost = 6000, after = "f1_shield", which = "front" })
add(1, { id = "f1_deco", kind = "deco", name = "Drop Shuttle", cost = 15000, after = "f1_up2", model = "shuttle" })
add(1, { id = "f2_deck", kind = "deck", name = "Build Floor 2", cost = 30000, after = "f1_up2", unlocks = 2 })

-- Floor 2: Dominion Foundry (Dominion Marks) --------------------------------------------
add(2, { id = "f2_belt", kind = "belt", name = "Assembly Belt", auto = true })
add(2, { id = "f2_collector", kind = "collector", name = "Shipping Bay", auto = true })
add(2, { id = "f2_pad", kind = "collectpad", name = "Vault", auto = true })
add(2, { id = "f2_lift", kind = "lift", name = "Gravity Lift", auto = true })
add(2, { id = "f2_d1", kind = "dropper", name = "Helmet Press", auto = true, x = -26, value = 20, piece = "helmet" })
add(2, { id = "f2_wallback", kind = "wall", name = "Back Wall", cost = 300, after = "f2_d1", which = "back" })
add(2, { id = "f2_d2", kind = "dropper", name = "Chest Plate Press", cost = 800, x = -18, value = 45, piece = "chest", after = "f2_d1" })
add(2, { id = "f2_up1", kind = "upgrader", name = "Gloss Sprayer", cost = 2000, x = 9, mult = 1.5, after = "f2_d2" })
add(2, { id = "f2_d3", kind = "dropper", name = "Shoulder Plate Press", cost = 4000, x = -10, value = 110, piece = "gauntlet", after = "f2_up1" })
add(2, { id = "f2_wallsides", kind = "wall", name = "Side Walls", cost = 6000, after = "f2_wallback", which = "sides" })
add(2, { id = "f2_lights", kind = "lights", name = "Command Lights", cost = 5000, after = "f2_d2" })
add(2, { id = "f2_d4", kind = "dropper", name = "Utility Belt Press", cost = 12000, x = -2, value = 260, piece = "pack", after = "f2_d3" })
add(2, { id = "f2_boost", kind = "beltboost", name = "Turbo Belt", cost = 18000, mult = 1.25, after = "f2_d4" })
add(2, { id = "f2_up2", kind = "upgrader", name = "Lens Polisher", cost = 25000, x = 20, mult = 2, after = "f2_boost" })
add(2, { id = "f2_wallfront", kind = "wall", name = "Front Wall", cost = 9000, after = "f2_wallsides", which = "front" })
add(2, { id = "f2_deco", kind = "deco", name = "Holo War Table", cost = 35000, after = "f2_up2", model = "holotable" })
add(2, { id = "f3_deck", kind = "deck", name = "Build Floor 3", cost = 80000, after = "f2_up2", unlocks = 3 })

-- Floor 3: Eclipse Forge (Eclipse Chits) -------------------------------------------------
add(3, { id = "f3_belt", kind = "belt", name = "Assembly Belt", auto = true })
add(3, { id = "f3_collector", kind = "collector", name = "Shipping Bay", auto = true })
add(3, { id = "f3_pad", kind = "collectpad", name = "Vault", auto = true })
add(3, { id = "f3_lift", kind = "lift", name = "Gravity Lift", auto = true })
add(3, { id = "f3_d1", kind = "dropper", name = "Helmet Forge", auto = true, x = -26, value = 60, piece = "helmet" })
add(3, { id = "f3_wallback", kind = "wall", name = "Back Wall", cost = 800, after = "f3_d1", which = "back" })
add(3, { id = "f3_d2", kind = "dropper", name = "Chest Plate Forge", cost = 2500, x = -18, value = 140, piece = "chest", after = "f3_d1" })
add(3, { id = "f3_up1", kind = "upgrader", name = "Crimson Etcher", cost = 6000, x = 9, mult = 1.5, after = "f3_d2" })
add(3, { id = "f3_d3", kind = "dropper", name = "Gauntlet Forge", cost = 12000, x = -10, value = 330, piece = "gauntlet", after = "f3_up1" })
add(3, { id = "f3_wallsides", kind = "wall", name = "Side Walls", cost = 15000, after = "f3_wallback", which = "sides" })
add(3, { id = "f3_lights", kind = "lights", name = "Red Alert Lights", cost = 10000, after = "f3_d2" })
add(3, { id = "f3_d4", kind = "dropper", name = "Cape & Pack Forge", cost = 30000, x = -2, value = 800, piece = "pack", after = "f3_d3" })
add(3, { id = "f3_boost", kind = "beltboost", name = "Turbo Belt", cost = 45000, mult = 1.25, after = "f3_d4" })
add(3, { id = "f3_up2", kind = "upgrader", name = "Dark Tempering Coil", cost = 65000, x = 20, mult = 2, after = "f3_boost" })
add(3, { id = "f3_wallfront", kind = "wall", name = "Front Wall", cost = 20000, after = "f3_wallsides", which = "front" })
add(3, { id = "f3_dome", kind = "dome", name = "Observatory Roof", cost = 60000, after = "f3_wallfront" })
add(3, { id = "f3_deco", kind = "deco", name = "Warlord Throne", cost = 90000, after = "f3_up2", model = "throne" })
add(3, { id = "f3_beacon", kind = "beacon", name = "Ascension Beacon", cost = 200000, after = "f3_up2" })

-- Where each floor's buy buttons go: two rows near the entrance.
do
	local counts = { 0, 0, 0 }
	for _, item in list do
		if not item.auto then
			local f = item.floor
			counts[f] += 1
			local i = counts[f] - 1
			local col = i % 10
			local row = i // 10;
			(item :: any).buttonPos = Vector3.new(-36 + col * 8, 0, -20 - row * 10)
		end
	end
end

TycoonData.List = list
TycoonData.ById = byId

-- Items that every rebirth requires
TycoonData.RebirthItem = "f3_beacon"

return TycoonData
