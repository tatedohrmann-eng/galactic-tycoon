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
	shape: string?, -- "cyl" (along Z), "ball", "wedge"
	rot: Vector3?, -- extra turn in degrees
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
local ORANGE = Color3.fromRGB(230, 130, 40)
local BLUE = Color3.fromRGB(80, 170, 255)
local RED = Color3.fromRGB(255, 30, 40)
local CRIMSON = Color3.fromRGB(140, 20, 30)
local VOID = Color3.fromRGB(45, 30, 60)
local PURPLE = Color3.fromRGB(190, 110, 255)
local GOLD = Color3.fromRGB(220, 175, 60)

local function B(sx: number, sy: number, sz: number, x: number, y: number, z: number, color: Color3, mat: Enum.Material?): PartSpec
	return { size = Vector3.new(sx, sy, sz), pos = Vector3.new(x, y, z), color = color, material = mat or Enum.Material.Metal }
end

local function C(len: number, d: number, x: number, y: number, z: number, color: Color3, mat: Enum.Material?): PartSpec
	return { size = Vector3.new(len, d, d), pos = Vector3.new(x, y, z), color = color, material = mat or Enum.Material.Metal, shape = "cyl" }
end

-- Wedge: tall at the back (+Z), sloping down to the front. Turn it with R.
local function W(sx: number, sy: number, sz: number, x: number, y: number, z: number, color: Color3, mat: Enum.Material?): PartSpec
	return { size = Vector3.new(sx, sy, sz), pos = Vector3.new(x, y, z), color = color, material = mat or Enum.Material.Metal, shape = "wedge" }
end

local function R(spec: PartSpec, rx: number, ry: number, rz: number): PartSpec
	spec.rot = Vector3.new(rx, ry, rz)
	return spec
end

local function T(spec: PartSpec, transparency: number): PartSpec
	(spec :: any).transparency = transparency
	return spec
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
		bolt = BLUE,
		starter = true,
		muzzle = Vector3.new(0, 0.4, -1.55),
		parts = {
			B(0.32, 0.9, 0.45, 0, 0, 0, DARK),
			B(0.4, 0.45, 1.3, 0, 0.42, -0.4, GUN),
			B(0.36, 0.14, 1.15, 0, 0.71, -0.42, STEEL),
			C(0.6, 0.22, 0, 0.4, -1.2, STEEL),
			C(0.14, 0.3, 0, 0.4, -1.47, DARK),
			B(0.08, 0.08, 0.5, 0, 0.02, -0.45, DARK),
			B(0.08, 0.32, 0.08, 0, 0.15, -0.7, DARK),
			B(0.22, 0.1, 0.1, 0, 0.82, 0.1, DARK),
			B(0.06, 0.1, 0.06, 0, 0.82, -0.95, DARK),
			B(0.36, 0.12, 0.5, 0, -0.5, 0, GUN),
			N(C(0.5, 0.16, 0.24, 0.42, -0.35, BLUE)),
			B(0.42, 0.18, 0.18, 0, 0.42, 0.32, STEEL),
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
		muzzle = Vector3.new(0, 0.42, -3.45),
		parts = {
			B(0.32, 0.85, 0.45, 0, 0, 0, DARK),
			B(0.44, 0.52, 1.8, 0, 0.42, -0.4, WHITE, Enum.Material.SmoothPlastic),
			B(0.46, 0.12, 1.0, 0, 0.62, -0.4, ORANGE, Enum.Material.SmoothPlastic),
			B(0.4, 0.42, 1.2, 0, 0.4, -1.85, GUN),
			B(0.42, 0.08, 0.14, 0, 0.45, -1.5, DARK),
			B(0.42, 0.08, 0.14, 0, 0.45, -1.85, DARK),
			B(0.42, 0.08, 0.14, 0, 0.45, -2.2, DARK),
			C(0.9, 0.22, 0, 0.42, -2.85, STEEL),
			C(0.3, 0.34, 0, 0.42, -3.3, DARK),
			C(0.9, 0.26, 0, 0.98, -0.5, DARK),
			B(0.12, 0.26, 0.12, 0, 0.78, -0.2, DARK),
			B(0.12, 0.26, 0.12, 0, 0.78, -0.8, DARK),
			N(C(0.04, 0.2, 0, 0.98, -0.96, BLUE)),
			R(W(0.32, 0.55, 1.2, 0, 0.32, 1.0, WHITE, Enum.Material.SmoothPlastic), 0, 180, 0),
			B(0.34, 0.6, 0.12, 0, 0.25, 1.62, DARK),
			R(B(0.3, 0.6, 0.35, 0, -0.1, -1.0, DARK), -12, 0, 0),
			N(C(0.6, 0.14, 0.23, 0.42, -0.4, BLUE)),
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
		muzzle = Vector3.new(0, 0.45, -4.9),
		parts = {
			B(0.32, 0.85, 0.45, 0, 0, 0, DARK),
			B(0.44, 0.58, 2.4, 0, 0.42, -0.6, WHITE, Enum.Material.SmoothPlastic),
			B(0.46, 0.14, 2.0, 0, 0.66, -0.6, BLUE, Enum.Material.SmoothPlastic),
			C(1.6, 0.36, 0, 0.45, -2.6, GUN),
			C(0.1, 0.42, 0, 0.45, -2.0, STEEL),
			C(0.1, 0.42, 0, 0.45, -2.5, STEEL),
			C(0.1, 0.42, 0, 0.45, -3.0, STEEL),
			C(1.2, 0.2, 0, 0.45, -3.9, STEEL),
			C(0.4, 0.34, 0, 0.45, -4.6, DARK),
			C(1.6, 0.36, 0, 1.08, -0.6, DARK),
			C(0.3, 0.44, 0, 1.08, -1.4, DARK),
			N(C(0.04, 0.36, 0, 1.08, -1.56, Color3.fromRGB(120, 200, 255))),
			B(0.14, 0.34, 0.14, 0, 0.82, -0.2, DARK),
			B(0.14, 0.34, 0.14, 0, 0.82, -1.0, DARK),
			R(W(0.34, 0.65, 1.5, 0, 0.3, 1.25, WHITE, Enum.Material.SmoothPlastic), 0, 180, 0),
			B(0.36, 0.7, 0.14, 0, 0.22, 2.0, DARK),
			R(B(0.08, 0.9, 0.08, 0.18, -0.05, -3.2, DARK), -20, 0, 15),
			R(B(0.08, 0.9, 0.08, -0.18, -0.05, -3.2, DARK), -20, 0, -15),
			R(B(0.3, 0.55, 0.35, 0, -0.1, -1.0, DARK), -10, 0, 0),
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
		muzzle = Vector3.new(0, 0.45, -2.6),
		parts = {
			B(0.32, 0.85, 0.45, 0, 0, 0, DARK),
			C(2.2, 0.44, 0, 0.45, -1.1, DARK),
			B(0.52, 0.08, 1.5, 0, 0.45, -1.3, STEEL),
			B(0.08, 0.52, 1.5, 0, 0.45, -1.3, STEEL),
			C(0.25, 0.5, 0, 0.45, -2.3, GUN),
			R(B(0.26, 0.55, 0.25, 0, 0.02, -0.9, GUN), -10, 0, 0),
			C(0.9, 0.2, 0, 0.84, -0.6, GUN),
			B(0.1, 0.2, 0.1, 0, 0.68, -0.3, DARK),
			N(C(0.03, 0.16, 0, 0.84, -1.06, RED)),
			B(0.06, 0.06, 1.1, 0.16, 0.5, 0.75, STEEL),
			B(0.06, 0.06, 1.1, -0.16, 0.5, 0.75, STEEL),
			B(0.4, 0.3, 0.08, 0, 0.45, 1.3, STEEL),
			C(0.5, 0.18, -0.26, 0.42, -0.3, STEEL),
			B(0.08, 0.08, 0.45, 0, 0.02, -0.4, DARK),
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
		muzzle = Vector3.new(0, 0.45, -3.4),
		parts = {
			B(0.32, 0.85, 0.45, 0, 0, 0, DARK),
			B(0.52, 0.66, 2.4, 0, 0.45, -0.7, GUN),
			C(1.4, 0.48, 0, 0.45, -2.4, DARK),
			N(B(0.5, 0.06, 0.9, 0, 0.7, -2.4, Color3.fromRGB(255, 90, 60))),
			C(0.4, 0.3, 0, 0.45, -3.2, STEEL),
			C(0.5, 0.9, 0, -0.15, -1.1, STEEL),
			C(0.52, 0.5, 0, -0.15, -1.1, DARK),
			B(0.12, 0.14, 1.0, 0, 1.08, -0.6, DARK),
			B(0.12, 0.35, 0.12, 0, 0.9, -0.15, DARK),
			B(0.12, 0.35, 0.12, 0, 0.9, -1.05, DARK),
			R(W(0.4, 0.6, 1.1, 0, 0.32, 0.95, DARK), 0, 180, 0),
			B(0.42, 0.66, 0.12, 0, 0.25, 1.5, GUN),
			R(B(0.08, 0.8, 0.08, 0.2, 0.0, -2.8, DARK), -25, 0, 18),
			R(B(0.08, 0.8, 0.08, -0.2, 0.0, -2.8, DARK), -25, 0, -18),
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
		bolt = RED,
		price = { currency = "chits", amount = 20000 },
		muzzle = Vector3.new(0, 0.5, -3.5),
		parts = {
			B(0.32, 0.85, 0.45, 0, 0, 0, DARK),
			B(0.44, 0.6, 2.4, 0, 0.48, -0.7, Color3.fromRGB(20, 18, 22)),
			N(B(0.46, 0.07, 2.0, 0, 0.8, -0.7, RED)),
			W(0.44, 0.35, 0.9, 0, 0.95, 0.1, Color3.fromRGB(20, 18, 22)),
			R(W(0.44, 0.5, 1.0, 0, 0.48, -2.4, Color3.fromRGB(20, 18, 22)), 0, 180, 0),
			B(0.12, 0.14, 1.0, 0.2, 0.4, -3.0, CRIMSON),
			B(0.12, 0.14, 1.0, -0.2, 0.4, -3.0, CRIMSON),
			N(C(0.06, 0.24, 0, 0.45, -2.95, RED)),
			C(0.7, 0.2, 0, 0.45, -2.6, STEEL),
			R(W(0.36, 0.6, 1.3, 0, 0.3, 1.1, Color3.fromRGB(20, 18, 22)), 0, 180, 0),
			B(0.6, 0.12, 0.7, 0, 0.5, -1.9, CRIMSON),
			R(B(0.28, 0.6, 0.32, 0, -0.1, -1.0, CRIMSON), -10, 0, 0),
			N(B(0.06, 0.3, 0.06, 0.24, 0.48, -0.3, RED)),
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
		muzzle = Vector3.new(0, 0.5, -2.6),
		parts = {
			B(0.32, 0.85, 0.45, 0, 0, 0, DARK),
			B(0.62, 0.6, 1.6, 0, 0.5, -0.6, Color3.fromRGB(40, 20, 24)),
			C(1.4, 0.36, 0.16, 0.55, -2.0, STEEL),
			C(1.4, 0.36, -0.16, 0.55, -2.0, STEEL),
			C(0.1, 0.45, 0.16, 0.55, -2.7, DARK),
			C(0.1, 0.45, -0.16, 0.55, -2.7, DARK),
			B(0.6, 0.3, 0.7, 0, 0.2, -1.7, CRIMSON),
			B(0.62, 0.06, 0.6, 0, 0.36, -1.7, DARK),
			N(B(0.06, 0.5, 0.06, 0.32, 0.55, -0.9, Color3.fromRGB(255, 60, 30))),
			N(B(0.06, 0.5, 0.06, -0.32, 0.55, -0.9, Color3.fromRGB(255, 60, 30))),
			R(W(0.4, 0.6, 1.1, 0, 0.35, 0.8, Color3.fromRGB(40, 20, 24)), 0, 180, 0),
			B(0.42, 0.66, 0.12, 0, 0.3, 1.35, DARK),
			B(0.2, 0.12, 0.2, 0, 0.86, -0.3, DARK),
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
		bolt = PURPLE,
		price = { currency = "voidsteel", amount = 10 },
		muzzle = Vector3.new(0, 0.42, -1.85),
		parts = {
			B(0.32, 0.9, 0.45, 0, 0, 0, Color3.fromRGB(30, 20, 40)),
			B(0.38, 0.5, 1.5, 0, 0.42, -0.45, VOID),
			N(B(0.4, 0.06, 1.3, 0, 0.68, -0.45, PURPLE)),
			R(W(0.38, 0.3, 0.7, 0, 0.82, 0.05, VOID), 0, 0, 0),
			R(W(0.14, 0.5, 1.1, 0, 0.05, -1.35, VOID), 180, 0, 0),
			C(0.5, 0.2, 0, 0.42, -1.45, STEEL),
			C(0.1, 0.3, 0, 0.42, -1.72, VOID),
			N(C(0.04, 0.2, 0, 0.42, -1.78, PURPLE)),
			B(0.42, 0.14, 0.14, 0, 0.42, 0.35, STEEL),
			N(B(0.06, 0.06, 0.4, 0.2, 0.3, -0.3, PURPLE)),
			N(B(0.06, 0.06, 0.4, -0.2, 0.3, -0.3, PURPLE)),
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
		muzzle = Vector3.new(0, 0.6, -3.2),
		parts = {
			B(0.32, 0.85, 0.45, 0, 0, 0, DARK),
			C(3.2, 0.72, 0, 0.6, -0.9, VOID),
			C(0.4, 0.9, 0, 0.6, -2.5, STEEL),
			C(0.15, 0.92, 0, 0.6, -2.0, DARK),
			N(C(0.1, 0.78, 0, 0.6, -1.6, Color3.fromRGB(200, 120, 255))),
			N(C(0.1, 0.78, 0, 0.6, -1.2, Color3.fromRGB(200, 120, 255))),
			N(C(0.1, 0.78, 0, 0.6, -0.8, Color3.fromRGB(200, 120, 255))),
			C(0.4, 0.8, 0, 0.6, 0.75, DARK),
			B(0.3, 0.55, 0.4, 0, 1.05, -0.2, DARK),
			B(0.3, 0.4, 0.4, 0, 1.25, -1.7, DARK),
			N(B(0.1, 0.1, 0.12, 0, 1.4, -1.7, PURPLE)),
			R(B(0.3, 0.75, 0.32, 0, 0.0, -1.5, DARK), -15, 0, 0),
			B(0.5, 0.5, 0.5, 0.45, 0.55, -0.3, STEEL),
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
		muzzle = Vector3.new(0, 0.42, -1.75),
		parts = {
			B(0.32, 0.9, 0.45, 0, 0, 0, DARK),
			B(0.4, 0.5, 1.6, 0, 0.42, -0.45, GOLD),
			B(0.36, 0.12, 1.4, 0, 0.72, -0.45, Color3.fromRGB(255, 220, 120)),
			C(0.5, 0.24, 0, 0.42, -1.45, Color3.fromRGB(255, 220, 120)),
			C(0.12, 0.34, 0, 0.42, -1.68, GOLD),
			N(B(0.1, 0.1, 1.2, 0.21, 0.45, -0.5, Color3.fromRGB(255, 230, 140))),
			N(B(0.1, 0.1, 1.2, -0.21, 0.45, -0.5, Color3.fromRGB(255, 230, 140))),
			B(0.36, 0.14, 0.5, 0, -0.5, 0, GOLD),
			B(0.08, 0.08, 0.5, 0, 0.02, -0.45, GOLD),
			B(0.22, 0.12, 0.1, 0, 0.84, 0.1, DARK),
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
		muzzle = Vector3.new(0, 0.2, -3.7),
		parts = {
			B(0.32, 0.85, 0.45, 0, 0, 0, DARK),
			B(0.95, 0.95, 1.5, 0, 0.3, 0.1, GUN),
			W(0.95, 0.4, 0.8, 0, 0.95, 0.45, GUN),
			B(0.6, 0.7, 1.0, 0.75, 0.15, 0.5, Color3.fromRGB(200, 90, 30)),
			B(0.62, 0.12, 1.02, 0.75, 0.52, 0.5, DARK),
			{ size = Vector3.new(2.6, 0.7, 0.7), pos = Vector3.new(0, 0.2, -2.0), color = DARK, material = Enum.Material.Metal, shape = "cyl", spin = true },
			C(0.3, 0.85, 0, 0.2, -1.0, STEEL),
			C(0.3, 0.85, 0, 0.2, -3.25, STEEL),
			N(C(0.06, 0.88, 0, 0.2, -0.9, Color3.fromRGB(255, 140, 50))),
			B(0.14, 0.14, 1.4, 0, 1.25, -0.3, DARK),
			B(0.14, 0.4, 0.14, 0, 1.05, 0.3, DARK),
			B(0.14, 0.4, 0.14, 0, 1.05, -0.9, DARK),
			C(0.8, 0.2, 0.45, -0.25, 0.1, STEEL),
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
			R(C(0.14, 0.34, 0, 0.62, 0, DARK), 90, 0, 0),
			R(C(0.3, 0.38, 0, 0.82, 0, STEEL), 90, 0, 0),
			R(C(0.2, 0.36, 0, -0.62, 0, DARK), 90, 0, 0),
			B(0.08, 0.5, 0.12, 0.17, 0.1, 0, DARK),
			B(0.08, 0.5, 0.12, -0.17, 0.1, 0, DARK),
			B(0.1, 0.12, 0.1, 0.24, 0.92, 0, Color3.fromRGB(60, 220, 255)),
			N(B(0.08, 0.08, 0.08, 0, 0.3, -0.16, Color3.fromRGB(60, 220, 255))),
			{ size = Vector3.new(0.18, 4.2, 0.18), pos = Vector3.new(0, 3.05, 0), color = Color3.fromRGB(220, 255, 255), material = Enum.Material.Neon, neon = true },
			T({ size = Vector3.new(0.34, 4.3, 0.34), pos = Vector3.new(0, 3.05, 0), color = Color3.fromRGB(60, 220, 255), material = Enum.Material.Neon }, 0.45),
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
