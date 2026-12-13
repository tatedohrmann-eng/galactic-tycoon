--!strict
-- Builds the space station: the central hub, the six floating base pads around it,
-- bridges, the Robux showcase stands, and the sky full of stars and planets.
-- Everything goes in Workspace.Galaxy, which is rebuilt each time the game starts.

local Lighting = game:GetService("Lighting")
local Workspace = game:GetService("Workspace")

local WorldBuilder = {}

export type Plot = {
	index: number,
	cf: CFrame, -- center of the base, -Z faces the hub (the entrance)
	folder: Folder,
	sign: TextLabel,
}

export type World = {
	folder: Folder,
	plots: { Plot },
	spawn: SpawnLocation,
	kiosks: Folder,
}

local PLOT_COUNT = 6
local PLOT_DISTANCE = 185
local HUB_RADIUS = 62

local function part(props: { [string]: any }): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for k, v in props do
		(p :: any)[k] = v
	end
	return p
end

local function label(parent: Instance, text: string, size: Vector2, color: Color3, face: Enum.NormalId?): TextLabel
	local gui = Instance.new("SurfaceGui")
	gui.Face = face or Enum.NormalId.Front
	gui.CanvasSize = size
	gui.LightInfluence = 0
	gui.Parent = parent
	local l = Instance.new("TextLabel")
	l.Size = UDim2.fromScale(1, 1)
	l.BackgroundTransparency = 1
	l.Text = text
	l.TextColor3 = color
	l.TextScaled = true
	l.Font = Enum.Font.Michroma
	l.TextStrokeTransparency = 0.4
	l.Parent = gui
	return l
end

-- Sky -----------------------------------------------------------------------------------

local function setLighting()
	Lighting.ClockTime = 0
	Lighting.Brightness = 2
	Lighting.Ambient = Color3.fromRGB(70, 75, 100)
	Lighting.OutdoorAmbient = Color3.fromRGB(120, 125, 160)
	Lighting.EnvironmentDiffuseScale = 0.6
	Lighting.EnvironmentSpecularScale = 0.8
	Lighting.GlobalShadows = true
	Lighting.FogEnd = 100000
	for _, child in Lighting:GetChildren() do
		if child:IsA("Atmosphere") or child:IsA("Sky") or child:IsA("Clouds") or child:IsA("PostEffect") then
			child:Destroy()
		end
	end
	local sky = Instance.new("Sky")
	sky.StarCount = 5000
	sky.CelestialBodiesShown = false
	sky.Parent = Lighting
	local bloom = Instance.new("BloomEffect")
	bloom.Intensity = 0.8
	bloom.Size = 30
	bloom.Threshold = 1.6
	bloom.Parent = Lighting
	local cc = Instance.new("ColorCorrectionEffect")
	cc.Contrast = 0.08
	cc.Saturation = 0.1
	cc.TintColor = Color3.fromRGB(235, 238, 255)
	cc.Parent = Lighting
	Workspace.Gravity = 130 -- a little floaty, it's space
	Workspace.FallenPartsDestroyHeight = -400
end

local function buildSpace(folder: Folder)
	local space = Instance.new("Folder")
	space.Name = "Space"
	space.Parent = folder
	local rng = Random.new(42)

	-- Extra bright stars all around (on top of the sky's own stars)
	local starColors = { Color3.fromRGB(255, 255, 255), Color3.fromRGB(190, 215, 255), Color3.fromRGB(255, 235, 200), Color3.fromRGB(200, 180, 255) }
	for _ = 1, 450 do
		local dir = rng:NextUnitVector()
		if dir.Y < -0.6 then
			dir = Vector3.new(dir.X, -dir.Y, dir.Z)
		end
		local dist = rng:NextNumber(1400, 2600)
		local s = rng:NextNumber(2, 7)
		part({
			Name = "Star",
			Shape = Enum.PartType.Ball,
			Size = Vector3.new(s, s, s),
			Position = dir * dist,
			Material = Enum.Material.Neon,
			Color = starColors[rng:NextInteger(1, #starColors)],
			CanCollide = false,
			CanTouch = false,
			CanQuery = false,
			CastShadow = false,
			Parent = space,
		})
	end

	-- A big ringed gas giant
	local giantPos = Vector3.new(-1500, 500, -1900)
	part({ Name = "GasGiant", Shape = Enum.PartType.Ball, Size = Vector3.new(700, 700, 700), Position = giantPos, Color = Color3.fromRGB(200, 120, 70), Material = Enum.Material.SmoothPlastic, CanCollide = false, CastShadow = false, Parent = space })
	for i, c in { Color3.fromRGB(230, 170, 110), Color3.fromRGB(170, 90, 60), Color3.fromRGB(240, 200, 150) } do
		part({ Name = "Band", Shape = Enum.PartType.Cylinder, Size = Vector3.new(40, 705 - i * 20, 705 - i * 20), CFrame = CFrame.new(giantPos + Vector3.new(0, -150 + i * 110, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = c, Material = Enum.Material.SmoothPlastic, CanCollide = false, CastShadow = false, Parent = space })
	end
	part({ Name = "Ring", Shape = Enum.PartType.Cylinder, Size = Vector3.new(4, 1300, 1300), CFrame = CFrame.new(giantPos) * CFrame.Angles(math.rad(12), 0, math.rad(90 + 15)), Color = Color3.fromRGB(220, 200, 170), Material = Enum.Material.Glass, Transparency = 0.45, CanCollide = false, CastShadow = false, Parent = space })

	-- An icy blue moon and a red desert world
	part({ Name = "IceMoon", Shape = Enum.PartType.Ball, Size = Vector3.new(220, 220, 220), Position = Vector3.new(1700, 350, -900), Color = Color3.fromRGB(170, 210, 255), Material = Enum.Material.Ice, CanCollide = false, CastShadow = false, Parent = space })
	part({ Name = "DesertWorld", Shape = Enum.PartType.Ball, Size = Vector3.new(380, 380, 380), Position = Vector3.new(900, -250, 2100), Color = Color3.fromRGB(190, 90, 60), Material = Enum.Material.Sand, CanCollide = false, CastShadow = false, Parent = space })

	-- A glowing star (the "sun") and soft nebula clouds
	part({ Name = "Sun", Shape = Enum.PartType.Ball, Size = Vector3.new(160, 160, 160), Position = Vector3.new(2200, 900, 1200), Color = Color3.fromRGB(255, 220, 150), Material = Enum.Material.Neon, CanCollide = false, CastShadow = false, Parent = space })
	local nebula = { Color3.fromRGB(150, 60, 255), Color3.fromRGB(60, 120, 255), Color3.fromRGB(255, 70, 160) }
	for i = 1, 14 do
		local center = Vector3.new(-600, 700, 2200)
		local s = rng:NextNumber(300, 650)
		part({ Name = "Nebula", Shape = Enum.PartType.Ball, Size = Vector3.new(s, s * 0.6, s), Position = center + Vector3.new(rng:NextNumber(-700, 700), rng:NextNumber(-250, 250), rng:NextNumber(-200, 200)), Color = nebula[(i % 3) + 1], Material = Enum.Material.Neon, Transparency = 0.93, CanCollide = false, CanQuery = false, CastShadow = false, Parent = space })
	end

	-- Floating asteroids between the bases
	for _ = 1, 60 do
		local a = rng:NextNumber(0, math.pi * 2)
		local r = rng:NextNumber(280, 650)
		local s = rng:NextNumber(4, 26)
		part({
			Name = "Asteroid",
			Shape = Enum.PartType.Ball,
			Size = Vector3.new(s, s * rng:NextNumber(0.6, 1), s * rng:NextNumber(0.7, 1.2)),
			CFrame = CFrame.new(math.cos(a) * r, rng:NextNumber(-140, 160), math.sin(a) * r) * CFrame.Angles(rng:NextNumber(0, 6), rng:NextNumber(0, 6), 0),
			Color = Color3.fromRGB(80 + rng:NextInteger(0, 30), 74, 70),
			Material = Enum.Material.Basalt,
			CanCollide = false,
			CastShadow = false,
			Parent = space,
		})
	end
end

-- Hub -----------------------------------------------------------------------------------

local function buildHub(folder: Folder): SpawnLocation
	local hub = Instance.new("Folder")
	hub.Name = "Hub"
	hub.Parent = folder

	part({ Name = "Deck", Shape = Enum.PartType.Cylinder, Size = Vector3.new(2, HUB_RADIUS * 2, HUB_RADIUS * 2), CFrame = CFrame.new(0, -1, 0) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(70, 76, 88), Material = Enum.Material.DiamondPlate, Parent = hub })
	part({ Name = "DeckRim", Shape = Enum.PartType.Cylinder, Size = Vector3.new(2.2, HUB_RADIUS * 2 + 3, HUB_RADIUS * 2 + 3), CFrame = CFrame.new(0, -1.3, 0) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(40, 44, 52), Material = Enum.Material.Metal, Parent = hub })
	part({ Name = "InnerRing", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.2, 44, 44), CFrame = CFrame.new(0, 0.02, 0) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(80, 170, 255), Material = Enum.Material.Neon, CanCollide = false, Parent = hub })
	part({ Name = "InnerDisc", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.3, 42, 42), CFrame = CFrame.new(0, 0.05, 0) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(50, 54, 64), Material = Enum.Material.Metal, Parent = hub })
	-- Station rock underneath
	part({ Name = "Rock", Shape = Enum.PartType.Ball, Size = Vector3.new(110, 70, 110), Position = Vector3.new(0, -32, 0), Color = Color3.fromRGB(78, 70, 66), Material = Enum.Material.Basalt, Parent = hub })
	part({ Name = "Rock2", Shape = Enum.PartType.Ball, Size = Vector3.new(60, 50, 60), Position = Vector3.new(10, -62, -8), Color = Color3.fromRGB(70, 64, 60), Material = Enum.Material.Basalt, Parent = hub })

	-- Central tower with a spinning hologram planet
	part({ Name = "Tower", Shape = Enum.PartType.Cylinder, Size = Vector3.new(30, 8, 8), CFrame = CFrame.new(0, 15, 0) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(200, 205, 215), Material = Enum.Material.Metal, Parent = hub })
	for i = 0, 3 do
		local a = i * math.pi / 2
		part({ Name = "Fin", Size = Vector3.new(1, 26, 6), CFrame = CFrame.new(math.cos(a) * 5, 13, math.sin(a) * 5) * CFrame.Angles(0, -a, 0), Color = Color3.fromRGB(60, 64, 74), Material = Enum.Material.Metal, Parent = hub })
	end
	part({ Name = "TowerGlow", Shape = Enum.PartType.Cylinder, Size = Vector3.new(1, 9, 9), CFrame = CFrame.new(0, 30, 0) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(80, 170, 255), Material = Enum.Material.Neon, Parent = hub })
	local holo = part({ Name = "HoloPlanet", Shape = Enum.PartType.Ball, Size = Vector3.new(12, 12, 12), Position = Vector3.new(0, 40, 0), Color = Color3.fromRGB(80, 170, 255), Material = Enum.Material.ForceField, CanCollide = false, Parent = hub })
	local holoLight = Instance.new("PointLight")
	holoLight.Color = Color3.fromRGB(80, 170, 255)
	holoLight.Range = 40
	holoLight.Brightness = 2
	holoLight.Parent = holo
	task.spawn(function()
		local t = 0
		while holo.Parent do
			t += task.wait(0.05)
			holo.CFrame = CFrame.new(0, 40 + math.sin(t) * 1.2, 0) * CFrame.Angles(0, t * 0.6, math.rad(20))
		end
	end)

	for _, z in { -16, 16 } do
		local board = part({ Name = "Title", Size = Vector3.new(34, 8, 1), CFrame = CFrame.new(0, 22, z), Color = Color3.fromRGB(20, 22, 30), Material = Enum.Material.Metal, Parent = hub })
		label(board, "GALACTIC TYCOON", Vector2.new(800, 180), Color3.fromRGB(120, 200, 255), Enum.NormalId.Back)
		label(board, "GALACTIC TYCOON", Vector2.new(800, 180), Color3.fromRGB(120, 200, 255), Enum.NormalId.Front)
	end

	-- Big arches over the hub
	for i = 0, 2 do
		local a = i * math.pi / 3
		local dir = Vector3.new(math.cos(a), 0, math.sin(a))
		local arch = CFrame.lookAt(Vector3.zero, dir)
		for _, sgn in { -1, 1 } do
			part({ Name = "ArchLeg", Size = Vector3.new(2.5, 34, 2.5), CFrame = arch * CFrame.new(0, 15, sgn * (HUB_RADIUS - 6)) * CFrame.Angles(math.rad(-sgn * 18), 0, 0), Color = Color3.fromRGB(190, 196, 208), Material = Enum.Material.Metal, Parent = hub })
		end
		part({ Name = "ArchTop", Size = Vector3.new(2.5, 2.5, (HUB_RADIUS - 6) * 2 - 10), CFrame = arch * CFrame.new(0, 31, 0), Color = Color3.fromRGB(190, 196, 208), Material = Enum.Material.Metal, Parent = hub })
		part({ Name = "ArchGlow", Size = Vector3.new(0.6, 0.4, (HUB_RADIUS - 6) * 2 - 10), CFrame = arch * CFrame.new(0, 29.6, 0), Color = Color3.fromRGB(80, 170, 255), Material = Enum.Material.Neon, CanCollide = false, Parent = hub })
	end
	-- Lamp posts around the edge
	for i = 0, 11 do
		local a = i * math.pi / 6 + math.pi / 12
		local pos = Vector3.new(math.cos(a) * (HUB_RADIUS - 3), 0, math.sin(a) * (HUB_RADIUS - 3))
		part({ Name = "Post", Size = Vector3.new(0.8, 8, 0.8), Position = pos + Vector3.new(0, 4, 0), Color = Color3.fromRGB(50, 54, 62), Material = Enum.Material.Metal, Parent = hub })
		local lamp = part({ Name = "Lamp", Size = Vector3.new(1.6, 0.6, 1.6), Position = pos + Vector3.new(0, 8.2, 0), Color = Color3.fromRGB(150, 210, 255), Material = Enum.Material.Neon, Parent = hub })
		local light = Instance.new("PointLight")
		light.Range = 22
		light.Brightness = 1.4
		light.Color = Color3.fromRGB(170, 210, 255)
		light.Parent = lamp
	end

	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "HubSpawn"
	spawn.Anchored = true
	spawn.Size = Vector3.new(10, 1, 10)
	spawn.Position = Vector3.new(0, 0.6, 24)
	spawn.Color = Color3.fromRGB(80, 170, 255)
	spawn.Material = Enum.Material.Neon
	spawn.Transparency = 0.3
	spawn.Duration = 3
	spawn.TopSurface = Enum.SurfaceType.Smooth
	spawn.Parent = hub
	return spawn
end

-- Showcase stands in the hub. Touch / press E to buy or open the shop.
local function buildKiosks(folder: Folder): Folder
	local kiosks = Instance.new("Folder")
	kiosks.Name = "Kiosks"
	kiosks.Parent = folder
	local stands = {
		{ key = "PlasmaSword", title = "PLASMA SWORD", color = Color3.fromRGB(60, 220, 255) },
		{ key = "RocketPack", title = "ROCKET PACK", color = Color3.fromRGB(255, 160, 60) },
		{ key = "RotaryCannon", title = "ROTARY CANNON", color = Color3.fromRGB(255, 110, 50) },
		{ key = "DoubleCash", title = "2x INCOME", color = Color3.fromRGB(90, 255, 140) },
		{ key = "Shop", title = "BLASTER SHOP", color = Color3.fromRGB(110, 200, 255) },
		{ key = "Store", title = "ROBUX STORE", color = Color3.fromRGB(255, 210, 70) },
	}
	for i, s in stands do
		local a = (i - 1) * (math.pi * 2 / #stands) + math.pi / 6
		local pos = Vector3.new(math.cos(a) * 34, 0, math.sin(a) * 34)
		local cf = CFrame.lookAt(pos, Vector3.new(0, 0, 0)) * CFrame.Angles(0, math.rad(180), 0) -- faces outward
		local model = Instance.new("Model")
		model.Name = s.key
		local base = part({ Name = "Base", Shape = Enum.PartType.Cylinder, Size = Vector3.new(3, 8, 8), CFrame = cf * CFrame.new(0, 1.5, 0) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(40, 44, 54), Material = Enum.Material.Metal, Parent = model })
		part({ Name = "Ring", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.3, 8.4, 8.4), CFrame = cf * CFrame.new(0, 3, 0) * CFrame.Angles(0, 0, math.rad(90)), Color = s.color, Material = Enum.Material.Neon, CanCollide = false, Parent = model })
		local beam = part({ Name = "Beam", Shape = Enum.PartType.Cylinder, Size = Vector3.new(7, 5, 5), CFrame = cf * CFrame.new(0, 6.6, 0) * CFrame.Angles(0, 0, math.rad(90)), Color = s.color, Material = Enum.Material.ForceField, CanCollide = false, Parent = model })
		local sign = part({ Name = "Sign", Size = Vector3.new(9, 2.4, 0.4), CFrame = cf * CFrame.new(0, 11.5, 0), Color = Color3.fromRGB(20, 22, 30), Material = Enum.Material.Metal, Parent = model })
		label(sign, s.title, Vector2.new(450, 120), s.color, Enum.NormalId.Back)
		label(sign, s.title, Vector2.new(450, 120), s.color, Enum.NormalId.Front)
		local prompt = Instance.new("ProximityPrompt")
		prompt.ActionText = if s.key == "Shop" then "Open shop" elseif s.key == "Store" then "Open store" else "Buy"
		prompt.ObjectText = s.title
		prompt.HoldDuration = 0
		prompt.MaxActivationDistance = 12
		prompt.RequiresLineOfSight = false
		prompt.Parent = base
		model:SetAttribute("Showcase", s.key)
		model:SetAttribute("ShowcaseCenter", cf.Position + Vector3.new(0, 6.6, 0))
		model.PrimaryPart = base
		model.Parent = kiosks
		local _ = beam
	end
	return kiosks
end

-- Base pads ---------------------------------------------------------------------------

local function buildPlot(folder: Folder, index: number): Plot
	local a = (index - 1) * (math.pi * 2 / PLOT_COUNT)
	local pos = Vector3.new(math.cos(a) * PLOT_DISTANCE, 0, math.sin(a) * PLOT_DISTANCE)
	local cf = CFrame.lookAt(pos, Vector3.new(0, 0, 0))

	local plotFolder = Instance.new("Folder")
	plotFolder.Name = "Base" .. index
	plotFolder.Parent = folder
	local land = Instance.new("Folder")
	land.Name = "Land"
	land.Parent = plotFolder

	part({ Name = "Pad", Size = Vector3.new(92, 2, 92), CFrame = cf * CFrame.new(0, -1, 0), Color = Color3.fromRGB(70, 78, 92), Material = Enum.Material.DiamondPlate, Parent = land })
	part({ Name = "PadEdge", Size = Vector3.new(95, 1.6, 95), CFrame = cf * CFrame.new(0, -1.6, 0), Color = Color3.fromRGB(36, 40, 48), Material = Enum.Material.Metal, Parent = land })
	-- glowing outline so empty bases still look cool
	for _, e in { { 0, -46.5, 92, 0.4 }, { 0, 46.5, 92, 0.4 }, { -46.5, 0, 0.4, 92 }, { 46.5, 0, 0.4, 92 } } do
		part({ Name = "Edge", Size = Vector3.new(e[3], 0.3, e[4]), CFrame = cf * CFrame.new(e[1], 0.05, e[2]), Color = Color3.fromRGB(80, 170, 255), Material = Enum.Material.Neon, CanCollide = false, Parent = land })
	end
	-- faint floor grid
	for i = -2, 2 do
		part({ Name = "Grid", Size = Vector3.new(0.25, 0.06, 90), CFrame = cf * CFrame.new(i * 18, 0.03, 0), Color = Color3.fromRGB(80, 170, 255), Material = Enum.Material.Neon, Transparency = 0.7, CanCollide = false, Parent = land })
		part({ Name = "Grid", Size = Vector3.new(90, 0.06, 0.25), CFrame = cf * CFrame.new(0, 0.03, i * 18), Color = Color3.fromRGB(80, 170, 255), Material = Enum.Material.Neon, Transparency = 0.7, CanCollide = false, Parent = land })
	end
	-- corner pylons with beacon lights, and landing lights along the edge
	for _, c in { { -48, -48 }, { 48, -48 }, { -48, 48 }, { 48, 48 } } do
		part({ Name = "Pylon", Size = Vector3.new(3, 10, 3), CFrame = cf * CFrame.new(c[1], 3, c[2]), Color = Color3.fromRGB(46, 50, 60), Material = Enum.Material.Metal, Parent = land })
		part({ Name = "PylonBand", Size = Vector3.new(3.2, 0.5, 3.2), CFrame = cf * CFrame.new(c[1], 5, c[2]), Color = Color3.fromRGB(80, 170, 255), Material = Enum.Material.Neon, Parent = land })
		part({ Name = "Antenna", Size = Vector3.new(0.4, 14, 0.4), CFrame = cf * CFrame.new(c[1], 15, c[2]), Color = Color3.fromRGB(150, 156, 168), Material = Enum.Material.Metal, Parent = land })
		local tip = part({ Name = "Beacon", Shape = Enum.PartType.Ball, Size = Vector3.new(1.4, 1.4, 1.4), CFrame = cf * CFrame.new(c[1], 22.5, c[2]), Color = Color3.fromRGB(255, 70, 60), Material = Enum.Material.Neon, Parent = land })
		local l = Instance.new("PointLight")
		l.Color = Color3.fromRGB(255, 70, 60)
		l.Range = 18
		l.Parent = tip
	end
	for i = -4, 4 do
		for _, side in { -47.2, 47.2 } do
			part({ Name = "EdgeLight", Size = Vector3.new(1.2, 0.4, 1.2), CFrame = cf * CFrame.new(i * 10, 0.1, side), Color = Color3.fromRGB(255, 200, 90), Material = Enum.Material.Neon, Parent = land })
			part({ Name = "EdgeLight", Size = Vector3.new(1.2, 0.4, 1.2), CFrame = cf * CFrame.new(side, 0.1, i * 10), Color = Color3.fromRGB(255, 200, 90), Material = Enum.Material.Neon, Parent = land })
		end
	end
	-- Asteroid underneath
	local rng = Random.new(index * 7)
	part({ Name = "Rock", Shape = Enum.PartType.Ball, Size = Vector3.new(100, 60, 100), CFrame = cf * CFrame.new(0, -32, 0), Color = Color3.fromRGB(80, 72, 68), Material = Enum.Material.Basalt, Parent = land })
	for _ = 1, 5 do
		local s = rng:NextNumber(20, 40)
		part({ Name = "Rock", Shape = Enum.PartType.Ball, Size = Vector3.new(s, s, s), CFrame = cf * CFrame.new(rng:NextNumber(-30, 30), rng:NextNumber(-60, -35), rng:NextNumber(-30, 30)), Color = Color3.fromRGB(72, 66, 62), Material = Enum.Material.Basalt, Parent = land })
	end

	-- Bridge from the hub to the entrance
	local entrance = (cf * CFrame.new(0, 0, -46)).Position
	local hubEdge = Vector3.new(entrance.X, 0, entrance.Z).Unit * (HUB_RADIUS - 2)
	local mid = (entrance + hubEdge) / 2
	local length = (entrance - hubEdge).Magnitude
	local bcf = CFrame.lookAt(Vector3.new(mid.X, -0.5, mid.Z), Vector3.new(entrance.X, -0.5, entrance.Z))
	part({ Name = "Bridge", Size = Vector3.new(12, 1, length), CFrame = bcf, Color = Color3.fromRGB(60, 66, 78), Material = Enum.Material.DiamondPlate, Parent = land })
	for _, side in { -6.2, 6.2 } do
		part({ Name = "Rail", Size = Vector3.new(0.4, 3, length), CFrame = bcf * CFrame.new(side, 1.9, 0), Color = Color3.fromRGB(120, 130, 150), Material = Enum.Material.Glass, Transparency = 0.5, Parent = land })
		part({ Name = "RailGlow", Size = Vector3.new(0.5, 0.25, length), CFrame = bcf * CFrame.new(side, 3.5, 0), Color = Color3.fromRGB(80, 170, 255), Material = Enum.Material.Neon, CanCollide = false, Parent = land })
	end

	-- Owner sign on a pillar at the entrance
	local signPart = part({ Name = "OwnerSign", Size = Vector3.new(20, 4, 0.6), CFrame = cf * CFrame.new(0, 14, -47), Color = Color3.fromRGB(20, 22, 30), Material = Enum.Material.Metal, Parent = land })
	part({ Name = "SignPillarL", Size = Vector3.new(1.2, 16, 1.2), CFrame = cf * CFrame.new(-10.5, 8, -47), Color = Color3.fromRGB(50, 54, 62), Material = Enum.Material.Metal, Parent = land })
	part({ Name = "SignPillarR", Size = Vector3.new(1.2, 16, 1.2), CFrame = cf * CFrame.new(10.5, 8, -47), Color = Color3.fromRGB(50, 54, 62), Material = Enum.Material.Metal, Parent = land })
	local sign = label(signPart, "EMPTY BASE", Vector2.new(600, 120), Color3.fromRGB(150, 210, 255), Enum.NormalId.Front)
	label(signPart, "", Vector2.new(600, 120), Color3.fromRGB(150, 210, 255), Enum.NormalId.Back)

	local built = Instance.new("Folder")
	built.Name = "Built"
	built.Parent = plotFolder
	local buttons = Instance.new("Folder")
	buttons.Name = "Buttons"
	buttons.Parent = plotFolder
	local drops = Instance.new("Folder")
	drops.Name = "Drops"
	drops.Parent = plotFolder

	return { index = index, cf = cf, folder = plotFolder, sign = sign }
end

function WorldBuilder.build(): World
	local old = Workspace:FindFirstChild("Galaxy")
	if old then
		old:Destroy()
	end
	for _, child in Workspace:GetChildren() do
		if child.Name == "Baseplate" or child:IsA("SpawnLocation") then
			child:Destroy()
		end
	end
	local folder = Instance.new("Folder")
	folder.Name = "Galaxy"
	folder.Parent = Workspace

	setLighting()
	buildSpace(folder)
	local spawn = buildHub(folder)
	local kiosks = buildKiosks(folder)
	local plots = {}
	local plotsFolder = Instance.new("Folder")
	plotsFolder.Name = "Bases"
	plotsFolder.Parent = folder
	for i = 1, PLOT_COUNT do
		table.insert(plots, buildPlot(plotsFolder, i))
	end
	return { folder = folder, plots = plots, spawn = spawn, kiosks = kiosks }
end

return WorldBuilder
