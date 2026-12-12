--!strict
-- All the numbers you might want to tweak live here.

local Config = {}

-- Money ------------------------------------------------------------------------
-- Each floor earns its own currency. Voidsteel is the rare top metal.
Config.Currencies = {
	{ key = "credits", name = "Credits", short = "CR", color = Color3.fromRGB(110, 200, 255) },
	{ key = "marks", name = "Dominion Marks", short = "DM", color = Color3.fromRGB(235, 235, 245) },
	{ key = "chits", name = "Eclipse Chits", short = "EC", color = Color3.fromRGB(255, 80, 90) },
	{ key = "voidsteel", name = "Voidsteel", short = "VS", color = Color3.fromRGB(190, 120, 255) },
}

Config.StartingCredits = 50
Config.DropSeconds = 2.2 -- every dropper spits out one armor piece this often
Config.FastDropSeconds = 1.1 -- with the Hyperdrive Presses pass
Config.MaxDropsPerPlot = 70 -- safety limit so servers don't lag
Config.VoidsteelChance = { 0.004, 0.006, 0.012 } -- chance a drop is a Voidsteel ingot, per floor
Config.FloorHeight = 26

-- Rebirth (Ascend) ---------------------------------------------------------------
-- Needs the Ascension Beacon on floor 3. Resets your base and money (not Voidsteel or gear)
-- and gives Voidsteel plus a permanent income bonus.
Config.RebirthBonus = 0.5 -- +50% income for every rebirth
Config.RebirthVoidsteel = 15 -- times (rebirths + 1)

-- Combat -------------------------------------------------------------------------
Config.SafeInOwnBase = true -- you can't be hurt inside your own base
Config.DroneCount = 10
Config.DroneHealth = 60
Config.DroneRespawn = 15
Config.DroneReward = 120 -- credits, times your highest floor, times income bonus

-- Robux items. Put the real IDs here after you create them on the Creator Dashboard.
-- While an ID is 0, clicking it inside Studio gives it to you for free (for testing),
-- and it stays hidden in the live game.
Config.StudioFreePurchases = true

-- order = where it shows in the store. priceHint = the price to set on the Creator Dashboard.
Config.GamePasses = {
	PlasmaSword = { id = 0, order = 1, name = "Plasma Sword", priceHint = 199, about = "A humming energy sword. Big damage, deflects nothing, looks amazing." },
	RocketPack = { id = 0, order = 2, name = "Rocket Pack", priceHint = 249, about = "Hold SPACE in the air to fly. Flames and all." },
	RotaryCannon = { id = 0, order = 3, name = "Tempest Rotary Cannon", priceHint = 349, about = "Six spinning barrels. Hold to shred everything." },
	DoubleCash = { id = 0, order = 4, name = "2x Income", priceHint = 149, about = "Every floor earns double, forever." },
	FastPresses = { id = 0, order = 5, name = "Hyperdrive Presses", priceHint = 129, about = "Your droppers make armor twice as fast." },
	AutoCollect = { id = 0, order = 6, name = "Auto Collect", priceHint = 79, about = "Money goes straight to your wallet. No walking to the vault." },
	VIP = { id = 0, order = 7, name = "Commander VIP", priceHint = 199, about = "+25% income, gold name tag and the gold Commander sidearm." },
}

-- kind: currency = gives an amount of a currency (scaled by your rebirths), boost = 3x income for some minutes
Config.Products = {
	CreditsSmall = { id = 0, order = 1, kind = "currency", currency = "credits", amount = 10000, name = "Credit Crate", priceHint = 25, about = "+10K Credits" },
	CreditsBig = { id = 0, order = 2, kind = "currency", currency = "credits", amount = 75000, name = "Credit Vault", priceHint = 99, about = "+75K Credits" },
	MarksPack = { id = 0, order = 3, kind = "currency", currency = "marks", amount = 25000, name = "Dominion War Chest", priceHint = 79, about = "+25K Dominion Marks" },
	ChitsPack = { id = 0, order = 4, kind = "currency", currency = "chits", amount = 50000, name = "Eclipse Hoard", priceHint = 129, about = "+50K Eclipse Chits" },
	VoidsteelSmall = { id = 0, order = 5, kind = "currency", currency = "voidsteel", amount = 10, name = "Voidsteel Ingots", priceHint = 49, about = "+10 Voidsteel" },
	VoidsteelBig = { id = 0, order = 6, kind = "currency", currency = "voidsteel", amount = 50, name = "Voidsteel Shipment", priceHint = 199, about = "+50 Voidsteel" },
	Boost = { id = 0, order = 7, kind = "boost", minutes = 15, name = "Overdrive 3x (15 min)", priceHint = 39, about = "3x income for 15 minutes. Stacks!" },
}

Config.BoostMultiplier = 3
Config.VipMultiplier = 1.25

-- Saving -------------------------------------------------------------------------
Config.DataStoreName = "GalacticTycoon_v1"

return Config
