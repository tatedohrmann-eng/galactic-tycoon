--!strict
-- Every blaster (and the plasma sword): stats, price and the parts it's built from.
-- Parts are placed relative to the grip. The barrel points along -Z.
-- price = { currency, amount } for the in-game shop, or pass = "<GamePass key>" for Robux.

local GearData = {}

export type PartSpec = {
	size: Vector3,
	pos: Vector3,
	color: Color3,
	material: Enum.Material?,
	shape: string?, -- "cyl" (along Z), "ball"
	neon: boolean?,
	spin: boolean?, -- rotary barrels
}

export type Gear = {
	id: string,
	name: string,
	kind: string, -- "blaster" | "sword"
	about: string,
	damage: number,
	rate: number, -- seconds between shots
	range: number,
	auto: boolean?, -- hold to fire
	pellets: number?,
	spread: number?, -- degrees
	blast: number?, -- explosion radius
	bolt: Color3,
	price: { currency: string, amount: number }?,
	pass: string?,
	starter: boolean?,
	muzzle: Vector3,
	parts: { PartSpec },
	order: number?,
}

local GUN = Color3.fromRGB(48, 50, 56)
local DARK = Color3.fromRGB(28, 29, 33)
local STEEL = Color3.fromRGB(120, 124, 132)
local WHITE = Color3.fromRGB(232, 232, 228)

local function B(sx: number, sy: number, sz: number, x: number, y: number, z: number, color: Color3, mat: Enum.Material?): PartSpec
	return { size = Vector3.new(sx, sy, sz), pos = Vector3.new(x, y, z), color = color, material = mat or Enum.Material.Metal }
end

local function C(len: number, d: number, x: number, y: number, z: number, color: Color3, mat: Enum.Material?): PartSpec
	return { size = Vector3.new(len, d, d), pos = Vector3.new(x, y, z), color = color, material = mat or Enum.Material.Metal, shape = "cyl" }
end

local function N(spec: PartSpec): PartSpec
	spec.neon = true
	spec.material = Enum.Material.Neon
	return spec
end

local list: { Gear } = {
	{
		id = "Sidearm",
		name = "SR-2 Spacer Sidearm",
		kind = "blaster",
		about = "Your trusty starter pistol.",
		damage = 14,
		rate = 0.35,
		range = 250,
		bolt = Color3.fromRGB(80, 170, 255),
		starter = true,
		muzzle = Vector3.new(0, 0.42, -1.45),
		parts = {
			B(0.32, 0.9, 0.45, 0, 0, 0, DARK),
			B(0.38, 0.45, 1.5, 0, 0.42, -0.45, GUN),
			C(0.6, 0.22, 0, 0.42, -1.25, STEEL),
			N(B(0.1, 0.1, 0.5, 0.2, 0.45, -0.4, Color3.fromRGB(80, 170, 255))),
		},
	},
	{
		id = "LegionCarbine",
		name = "LC-9 Legion Carbine",
		kind = "blaster",
		about = "Standard issue for the Legion. Fast and reliable.",
		damage = 16,
		rate = 0.22,
		range = 300,
		bolt = Color3.fromRGB(70, 150, 255),
		price = { currency = "credits", amount = 3000 },
		muzzle = Vector3.new(0, 0.45, -2.9),
		parts = {
			B(0.32, 0.85, 0.45, 0, 0, 0, DARK),
			B(0.42, 0.5, 2.6, 0, 0.42, -0.7, WHITE, Enum.Material.SmoothPlastic),
			B(0.44, 0.14, 1.2, 0, 0.72, -0.6, Color3.fromRGB(230, 130, 40), Enum.Material.SmoothPlastic),
			C(0.9, 0.24, 0, 0.45, -2.4, STEEL),
			B(0.3, 0.4, 1.0, 0, 0.3, 1.0, GUN),
			C(0.7, 0.22, 0, 0.92, -0.4, DARK),
			B(0.28, 0.6, 0.3, 0, -0.1, -1.4, DARK),
		},
	},
	{
		id = "LegionLongrifle",
		name = "LR-14 Legion Longrifle",
		kind = "blaster",
		about = "Long barrel, big scope, hits hard from far away.",
		damage = 42,
		rate = 0.85,
		range = 500,
		bolt = Color3.fromRGB(120, 200, 255),
		price = { currency = "credits", amount = 20000 },
		muzzle = Vector3.new(0, 0.45, -4.6),
		parts = {
			B(0.32, 0.85, 0.45, 0, 0, 0, DARK),
			B(0.42, 0.55, 2.4, 0, 0.42, -0.6, WHITE, Enum.Material.SmoothPlastic),
			C(2.4, 0.22, 0, 0.45, -3.2, STEEL),
			C(0.5, 0.34, 0, 0.45, -4.3, GUN),
			C(1.4, 0.34, 0, 1.0, -0.6, DARK),
			N(C(0.06, 0.3, 0, 1.0, -1.32, Color3.fromRGB(120, 200, 255))),
			B(0.34, 0.6, 1.4, 0, 0.25, 1.3, WHITE, Enum.Material.SmoothPlastic),
			B(0.36, 0.16, 0.9, 0, 0.72, 0.3, Color3.fromRGB(80, 170, 255), Enum.Material.SmoothPlastic),
		},
	},
	{
		id = "DominionBlaster",
		name = "DX-4 Dominion Blaster",
		kind = "blaster",
		about = "Black compact blaster with cooling fins. Rapid fire.",
		damage = 20,
		rate = 0.18,
		range = 280,
		bolt = Color3.fromRGB(255, 70, 60),
		price = { currency = "marks", amount = 8000 },
		muzzle = Vector3.new(0, 0.45, -2.5),
		parts = {
			B(0.32, 0.85, 0.45, 0, 0, 0, DARK),
			C(2.2, 0.42, 0, 0.45, -1.1, DARK),
			B(0.5, 0.08, 1.4, 0, 0.45, -1.3, STEEL),
			B(0.08, 0.5, 1.4, 0, 0.45, -1.3, STEEL),
			B(0.26, 0.5, 0.25, 0, 0.05, -0.9, GUN),
			C(0.6, 0.18, 0, 0.75, -0.4, GUN),
			B(0.1, 0.1, 1.0, 0.18, 0.5, 0.7, STEEL),
		},
	},
	{
		id = "HailfireRepeater",
		name = "Hailfire Repeater",
		kind = "blaster",
		about = "Hold to fire. A storm of red bolts.",
		damage = 12,
		rate = 0.09,
		range = 260,
		auto = true,
		spread = 1.5,
		bolt = Color3.fromRGB(255, 90, 60),
		price = { currency = "marks", amount = 30000 },
		muzzle = Vector3.new(0, 0.45, -3.2),
		parts = {
			B(0.32, 0.85, 0.45, 0, 0, 0, DARK),
			B(0.5, 0.65, 2.6, 0, 0.45, -0.8, GUN),
			C(1.2, 0.3, 0, 0.45, -2.6, DARK),
			B(0.6, 0.9, 0.8, 0, -0.2, -1.1, STEEL),
			C(0.4, 0.5, 0, 0.45, -2.0, STEEL),
			B(0.12, 0.3, 0.3, 0, 1.0, -0.4, DARK),
			B(0.36, 0.5, 1.0, 0, 0.3, 1.0, DARK),
		},
	},
	{
		id = "EclipsePulse",
		name = "Eclipse Pulse Rifle",
		kind = "blaster",
		about = "Elite crimson rifle. Heavy hitting pulses.",
		damage = 30,
		rate = 0.25,
		range = 320,
		bolt = Color3.fromRGB(255, 30, 40),
		price = { currency = "chits", amount = 20000 },
		muzzle = Vector3.new(0, 0.5, -3.3),
		parts = {
			B(0.32, 0.85, 0.45, 0, 0, 0, DARK),
			B(0.44, 0.6, 3.0, 0, 0.48, -0.9, Color3.fromRGB(20, 18, 22)),
			N(B(0.46, 0.08, 2.4, 0, 0.82, -0.9, Color3.fromRGB(255, 30, 40))),
			C(0.7, 0.26, 0, 0.5, -2.95, STEEL),
			B(0.34, 0.5, 1.2, 0, 0.3, 1.1, Color3.fromRGB(20, 18, 22)),
			B(0.6, 0.12, 0.6, 0, 0.5, -2.2, Color3.fromRGB(150, 20, 30)),
		},
	},
	{
		id = "RavagerScatter",
		name = "Ravager Scattergun",
		kind = "blaster",
		about = "Six bolts at once. Devastating up close.",
		damage = 11,
		rate = 0.85,
		range = 120,
		pellets = 6,
		spread = 6,
		bolt = Color3.fromRGB(255, 60, 30),
		price = { currency = "chits", amount = 60000 },
		muzzle = Vector3.new(0, 0.5, -2.4),
		parts = {
			B(0.32, 0.85, 0.45, 0, 0, 0, DARK),
			B(0.6, 0.6, 2.0, 0, 0.5, -0.8, Color3.fromRGB(40, 20, 24)),
			C(0.8, 0.5, 0, 0.5, -2.0, STEEL),
			C(0.82, 0.3, 0, 0.5, -2.0, DARK),
			B(0.7, 0.2, 0.8, 0, 0.1, -1.2, Color3.fromRGB(150, 20, 30)),
			B(0.36, 0.5, 1.0, 0, 0.35, 0.9, Color3.fromRGB(40, 20, 24)),
		},
	},
	{
		id = "Nightfang",
		name = "Nightfang Pistol",
		kind = "blaster",
		about = "Forged from Voidsteel. Hits like a rifle.",
		damage = 35,
		rate = 0.3,
		range = 280,
		bolt = Color3.fromRGB(190, 110, 255),
		price = { currency = "voidsteel", amount = 10 },
		muzzle = Vector3.new(0, 0.42, -1.7),
		parts = {
			B(0.32, 0.9, 0.45, 0, 0, 0, Color3.fromRGB(30, 20, 40)),
			B(0.36, 0.5, 1.6, 0, 0.42, -0.5, Color3.fromRGB(45, 30, 60)),
			N(B(0.38, 0.08, 1.4, 0, 0.66, -0.5, Color3.fromRGB(190, 110, 255))),
			B(0.12, 0.35, 0.9, 0, 0.3, -1.4, Color3.fromRGB(45, 30, 60)),
			C(0.4, 0.2, 0, 0.42, -1.5, STEEL),
		},
	},
	{
		id = "Starbreaker",
		name = "Starbreaker Heavy",
		kind = "blaster",
		about = "Fires an explosive charge. Hits everything nearby.",
		damage = 60,
		rate = 1.3,
		range = 300,
		blast = 9,
		bolt = Color3.fromRGB(200, 120, 255),
		price = { currency = "voidsteel", amount = 40 },
		muzzle = Vector3.new(0, 0.55, -3.4),
		parts = {
			B(0.32, 0.85, 0.45, 0, 0, 0, DARK),
			C(2.8, 0.7, 0, 0.55, -1.0, Color3.fromRGB(40, 30, 55)),
			C(0.4, 0.85, 0, 0.55, -2.4, STEEL),
			N(C(0.1, 0.72, 0, 0.55, -0.4, Color3.fromRGB(200, 120, 255))),
			B(0.3, 0.5, 0.4, 0, 0.95, -0.2, DARK),
			B(0.36, 0.5, 1.0, 0, 0.35, 1.1, DARK),
		},
	},
	{
		id = "CommanderSidearm",
		name = "Commander Sidearm",
		kind = "blaster",
		about = "Gold-plated. Comes with Commander VIP.",
		damage = 24,
		rate = 0.3,
		range = 280,
		bolt = Color3.fromRGB(255, 210, 80),
		pass = "VIP",
		muzzle = Vector3.new(0, 0.42, -1.6),
		parts = {
			B(0.32, 0.9, 0.45, 0, 0, 0, DARK),
			B(0.4, 0.5, 1.7, 0, 0.42, -0.5, Color3.fromRGB(220, 175, 60)),
			C(0.5, 0.24, 0, 0.42, -1.4, Color3.fromRGB(255, 220, 120)),
			N(B(0.1, 0.1, 1.2, 0.21, 0.45, -0.5, Color3.fromRGB(255, 230, 140))),
		},
	},
	{
		id = "RotaryCannon",
		name = "Tempest Rotary Cannon",
		kind = "blaster",
		about = "Six spinning barrels. Hold to shred.",
		damage = 11,
		rate = 0.06,
		range = 300,
		auto = true,
		spread = 2,
		bolt = Color3.fromRGB(255, 140, 50),
		pass = "RotaryCannon",
		muzzle = Vector3.new(0, 0.2, -3.6),
		parts = {
			B(0.32, 0.85, 0.45, 0, 0, 0, DARK),
			B(0.9, 0.9, 1.4, 0, 0.3, 0.1, GUN),
			B(0.5, 0.6, 0.9, 0, 0.3, 1.1, Color3.fromRGB(200, 90, 30)),
			{ size = Vector3.new(2.6, 0.7, 0.7), pos = Vector3.new(0, 0.2, -2.0), color = DARK, material = Enum.Material.Metal, shape = "cyl", spin = true },
			C(0.3, 0.8, 0, 0.2, -1.0, STEEL),
			C(0.3, 0.8, 0, 0.2, -3.2, STEEL),
			B(0.3, 0.4, 0.8, 0, 0.95, -0.2, DARK),
		},
	},
	{
		id = "PlasmaSword",
		name = "Plasma Sword",
		kind = "sword",
		about = "A humming blade of pure energy.",
		damage = 40,
		rate = 0.55,
		range = 8,
		bolt = Color3.fromRGB(60, 220, 255),
		pass = "PlasmaSword",
		muzzle = Vector3.new(0, 0, 0),
		parts = {
			{ size = Vector3.new(0.3, 1.1, 0.3), pos = Vector3.new(0, 0, 0), color = STEEL, material = Enum.Material.Metal },
			B(0.36, 0.15, 0.36, 0, 0.6, 0, DARK),
			B(0.36, 0.2, 0.36, 0, -0.6, 0, DARK),
			{ size = Vector3.new(0.2, 4.2, 0.2), pos = Vector3.new(0, 2.8, 0), color = Color3.fromRGB(60, 220, 255), material = Enum.Material.Neon, neon = true },
		},
	},
}

local byId: { [string]: Gear } = {}
for i, g in list do
	g.order = i
	byId[g.id] = g
end

GearData.List = list
GearData.ById = byId

return GearData
