--!strict
-- Builds the parts for each button you buy in a base: droppers, belts, walls, decks...
-- Everything is placed in "base space" (see TycoonData) and turned into world space with
-- the base's CFrame. PlotService wires up what the parts do.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local TycoonData = require(Shared.TycoonData)

local PlotBuilder = {}

local METAL = Color3.fromRGB(60, 64, 74)
local DARK = Color3.fromRGB(32, 35, 42)
local LIGHT = Color3.fromRGB(190, 196, 206)

local function floorY(floor: number): number
	return (floor - 1) * Config.FloorHeight
end
PlotBuilder.floorY = floorY

local function part(model: Instance, cf: CFrame, props: { [string]: any }): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Material = Enum.Material.Metal
	p.Color = METAL
	for k, v in props do
		(p :: any)[k] = v
	end
	p.CFrame = cf
	p.Parent = model
	return p
end

local function label(parent: BasePart, text: string, color: Color3, face: Enum.NormalId?, canvas: Vector2?): TextLabel
	local gui = Instance.new("SurfaceGui")
	gui.Face = face or Enum.NormalId.Front
	gui.CanvasSize = canvas or Vector2.new(400, 120)
	gui.LightInfluence = 0
	gui.Parent = parent
	local l = Instance.new("TextLabel")
	l.Size = UDim2.fromScale(1, 1)
	l.BackgroundTransparency = 1
	l.Text = text
	l.TextColor3 = color
	l.TextScaled = true
	l.Font = Enum.Font.Michroma
	l.Parent = gui
	return l
end

local function light(parent: BasePart, color: Color3, range: number, brightness: number?)
	local l = Instance.new("PointLight")
	l.Color = color
	l.Range = range
	l.Brightness = brightness or 1.5
	l.Shadows = false
	l.Parent = parent
end

local CYL_Y = CFrame.Angles(0, 0, math.rad(90)) -- cylinder pointing up

-- Each builder gets (model, base, item, theme) where base(x, y, z) gives a world CFrame.
type Base = (x: number, y: number, z: number) -> CFrame
local builders: { [string]: (Model, Base, TycoonData.Item, any) -> () } = {}

builders.belt = function(model, at, item, theme)
	local y = floorY(item.floor)
	local belt = part(model, at(-0.5, y + 2.5, 12), { Name = "Belt", Size = Vector3.new(63, 1, 6), Color = Color3.fromRGB(28, 28, 32), Material = Enum.Material.Fabric })
	belt:SetAttribute("Speed", 9)
	for _, z in { 8.75, 15.25 } do
		part(model, at(-0.5, y + 3.5, z), { Name = "Rail", Size = Vector3.new(63, 1.4, 0.5), Color = LIGHT })
		part(model, at(-0.5, y + 4.25, z), { Name = "RailGlow", Size = Vector3.new(63, 0.15, 0.55), Color = theme.accent, Material = Enum.Material.Neon, CanCollide = false })
	end
	for x = -28, 28, 8 do
		part(model, at(x, y + 1, 12), { Name = "Leg", Size = Vector3.new(1, 2, 5), Color = DARK })
	end
	-- back stop so pieces don't fall off the start
	part(model, at(-32.5, y + 4, 12), { Name = "EndCap", Size = Vector3.new(1, 3, 6.5), Color = LIGHT })
end

builders.collector = function(model, at, item, theme)
	local y = floorY(item.floor)
	local body = part(model, at(36.5, y + 5, 12), { Name = "Bay", Size = Vector3.new(7, 10, 11), Color = METAL })
	part(model, at(36.5, y + 10.5, 12), { Name = "Roof", Size = Vector3.new(8, 1, 12), Color = DARK })
	local mouth = part(model, at(33, y + 4.5, 12), { Name = "Mouth", Size = Vector3.new(0.4, 4, 6), Color = Color3.fromRGB(10, 10, 14), Material = Enum.Material.Neon, CanCollide = false, Transparency = 0.2 })
	mouth.Color = theme.accent
	local intake = part(model, at(32.5, y + 4.5, 12), { Name = "Intake", Size = Vector3.new(2, 5, 6), Transparency = 1, CanCollide = false })
	intake:SetAttribute("Intake", true)
	local sign = part(model, at(36.5, y + 8, 6.4), { Name = "Sign", Size = Vector3.new(6, 2, 0.2), Color = DARK })
	label(sign, "SHIPPING BAY", theme.accent, Enum.NormalId.Front)
	local _ = body
end

builders.collectpad = function(model, at, item, theme)
	local y = floorY(item.floor)
	local pad = part(model, at(34, y + 0.2, -6), { Name = "CollectPad", Size = Vector3.new(8, 0.4, 8), Color = Color3.fromRGB(80, 255, 140), Material = Enum.Material.Neon })
	pad:SetAttribute("CollectPad", true)
	light(pad, Color3.fromRGB(80, 255, 140), 14)
	local screen = part(model, at(34, y + 6, -1.5), { Name = "VaultScreen", Size = Vector3.new(10, 5, 0.5), Color = Color3.fromRGB(14, 16, 22) })
	part(model, at(34, y + 2, -1.5), { Name = "ScreenPost", Size = Vector3.new(1, 4, 0.5), Color = DARK })
	local l = label(screen, "VAULT\n0", Color3.fromRGB(120, 255, 170), Enum.NormalId.Front, Vector2.new(400, 200))
	l.Name = "VaultText"
	local _ = theme
end

builders.lift = function(model, at, item, theme)
	local y = floorY(item.floor)
	local up = part(model, at(-38, y + 0.2, 36), { Name = "LiftUp", Size = Vector3.new(0.4, 7, 7), Shape = Enum.PartType.Cylinder, Color = Color3.fromRGB(80, 170, 255), Material = Enum.Material.Neon })
	up.CFrame = at(-38, y + 0.2, 36) * CYL_Y
	up:SetAttribute("Lift", 1)
	part(model, at(-38, y + 12, 36) * CYL_Y, { Name = "LiftBeam", Size = Vector3.new(24, 6.5, 6.5), Shape = Enum.PartType.Cylinder, Color = Color3.fromRGB(80, 170, 255), Material = Enum.Material.ForceField, CanCollide = false, CanQuery = false, Transparency = 0.3 })
	local s = part(model, at(-38, y + 8, 40), { Name = "LiftSign", Size = Vector3.new(7, 1.6, 0.2), Color = DARK })
	label(s, "LIFT UP", Color3.fromRGB(120, 200, 255), Enum.NormalId.Front)
	if item.floor > 1 then
		local down = part(model, at(-28, y + 0.2, 36) * CYL_Y, { Name = "LiftDown", Size = Vector3.new(0.4, 6, 6), Shape = Enum.PartType.Cylinder, Color = Color3.fromRGB(255, 170, 60), Material = Enum.Material.Neon })
		down:SetAttribute("Lift", -1)
		local s2 = part(model, at(-28, y + 6, 40), { Name = "LiftSign", Size = Vector3.new(7, 1.6, 0.2), Color = DARK })
		label(s2, "LIFT DOWN", Color3.fromRGB(255, 190, 90), Enum.NormalId.Front)
	end
	local _ = theme
end

builders.dropper = function(model, at, item, theme)
	local y = floorY(item.floor)
	local x = item.x :: number
	part(model, at(x, y + 6, 21), { Name = "Body", Size = Vector3.new(5, 12, 5), Color = METAL })
	part(model, at(x, y + 6, 18.4), { Name = "Stripe", Size = Vector3.new(5.2, 1, 0.3), Color = theme.accent, Material = Enum.Material.Neon })
	part(model, at(x, y + 11, 16), { Name = "Arm", Size = Vector3.new(3, 2, 8), Color = LIGHT })
	part(model, at(x, y + 9.3, 12) * CYL_Y, { Name = "Nozzle", Size = Vector3.new(2.4, 2.6, 2.6), Shape = Enum.PartType.Cylinder, Color = DARK })
	local ring = part(model, at(x, y + 8.1, 12) * CYL_Y, { Name = "NozzleGlow", Size = Vector3.new(0.3, 2.8, 2.8), Shape = Enum.PartType.Cylinder, Color = theme.accent, Material = Enum.Material.Neon })
	light(ring, theme.accent, 10, 1)
	local sign = part(model, at(x, y + 9, 18.4), { Name = "Sign", Size = Vector3.new(4.8, 2.2, 0.2), Color = DARK })
	label(sign, item.name, Color3.fromRGB(230, 235, 245), Enum.NormalId.Front)
	model:SetAttribute("DropAt", at(x, y + 7, 12).Position)
end

builders.upgrader = function(model, at, item, theme)
	local y = floorY(item.floor)
	local x = item.x :: number
	for _, z in { 7.5, 16.5 } do
		part(model, at(x, y + 4.5, z), { Name = "Post", Size = Vector3.new(2, 9, 1.2), Color = LIGHT })
	end
	part(model, at(x, y + 9.5, 12), { Name = "Top", Size = Vector3.new(2.4, 1.2, 10.4), Color = METAL })
	local scan = part(model, at(x, y + 5, 12), { Name = "Scanner", Size = Vector3.new(0.6, 4.5, 6), Color = theme.accent, Material = Enum.Material.Neon, Transparency = 0.45, CanCollide = false })
	scan:SetAttribute("Upgrader", item.id)
	light(scan, theme.accent, 12)
	local sign = part(model, at(x, y + 11, 12), { Name = "Sign", Size = Vector3.new(0.2, 1.6, 9), Color = DARK })
	label(sign, item.name .. "  x" .. tostring(item.mult), Color3.fromRGB(230, 235, 245), Enum.NormalId.Left)
end

builders.beltboost = function(model, at, item, theme)
	local y = floorY(item.floor)
	for x = -26, 28, 6 do
		part(model, at(x, y + 3.05, 12), { Name = "Chevron", Size = Vector3.new(1, 0.1, 4), Color = theme.accent, Material = Enum.Material.Neon, CanCollide = false })
	end
	part(model, at(-34.5, y + 3, 12), { Name = "Motor", Size = Vector3.new(3, 5, 7), Color = Color3.fromRGB(230, 130, 40) })
end

builders.wall = function(model, at, item, theme)
	local y = floorY(item.floor)
	local h = Config.FloorHeight - 2
	local which = (item :: any).which
	local function wallSegment(cx: number, cz: number, sx: number, sz: number)
		part(model, at(cx, y + 4.5, cz), { Name = "Wall", Size = Vector3.new(sx, 9, sz), Color = Color3.fromRGB(200, 204, 212), Material = Enum.Material.SmoothPlastic })
		part(model, at(cx, y + 12, cz), { Name = "Window", Size = Vector3.new(math.max(sx, 0.4), 6, math.max(sz, 0.4)), Color = Color3.fromRGB(120, 170, 220), Material = Enum.Material.Glass, Transparency = 0.6 })
		part(model, at(cx, y + 15 + (h - 15) / 2, cz), { Name = "Wall", Size = Vector3.new(sx, h - 15, sz), Color = Color3.fromRGB(200, 204, 212), Material = Enum.Material.SmoothPlastic })
		part(model, at(cx, y + 9.1, cz), { Name = "Trim", Size = Vector3.new(sx + 0.2, 0.3, sz + 0.2), Color = theme.accent, Material = Enum.Material.Neon, CanCollide = false })
	end
	if which == "back" then
		wallSegment(0, 45, 92, 1)
	elseif which == "sides" then
		wallSegment(-45.5, 0, 1, 90)
		wallSegment(45.5, 0, 1, 90)
	elseif which == "front" then
		if item.floor == 1 then
			wallSegment(-26.5, -45, 39, 1)
			wallSegment(26.5, -45, 39, 1)
			part(model, at(0, y + h - 2, -45), { Name = "Lintel", Size = Vector3.new(14, 4, 1), Color = Color3.fromRGB(200, 204, 212), Material = Enum.Material.SmoothPlastic })
		else
			wallSegment(0, -45, 92, 1)
		end
	end
end

builders.lights = function(model, at, item, theme)
	local y = floorY(item.floor)
	for _, z in { -24, 0, 24 } do
		local bar = part(model, at(0, y + Config.FloorHeight - 2.6, z), { Name = "LightBar", Size = Vector3.new(70, 0.5, 1.4), Color = Color3.fromRGB(230, 240, 255), Material = Enum.Material.Neon, CanCollide = false })
		for _, x in { -24, 0, 24 } do
			local holder = part(model, at(x, y + Config.FloorHeight - 2.6, z), { Name = "LightNode", Size = Vector3.new(0.5, 0.5, 0.5), Transparency = 1, CanCollide = false })
			light(holder, Color3.fromRGB(220, 230, 255), 34, 1.2)
		end
		local _ = bar
	end
	-- accent floor strips
	for _, x in { -44, 44 } do
		part(model, at(x, y + 0.1, 0), { Name = "FloorStrip", Size = Vector3.new(0.6, 0.15, 88), Color = theme.accent, Material = Enum.Material.Neon, CanCollide = false })
	end
end

builders.deck = function(model, at, item, theme)
	local f = (item :: any).unlocks :: number
	local y = floorY(f)
	local ft = TycoonData.Floors[f]
	part(model, at(0, y - 1, 0), { Name = "Deck", Size = Vector3.new(92, 2, 92), Color = ft.floorColor, Material = Enum.Material.DiamondPlate })
	part(model, at(0, y - 2.2, 0), { Name = "DeckUnder", Size = Vector3.new(92, 0.4, 92), Color = DARK })
	for _, e in { { 0, -46.2, 92, 0.4 }, { 0, 46.2, 92, 0.4 }, { -46.2, 0, 0.4, 92 }, { 46.2, 0, 0.4, 92 } } do
		part(model, at(e[1], y - 1, e[2]), { Name = "DeckEdge", Size = Vector3.new(e[3], 2.1, e[4]), Color = ft.accent, Material = Enum.Material.Neon, CanCollide = false })
	end
	-- corner pillars holding it up
	for _, c in { { -44, -44 }, { 44, -44 }, { -44, 44 }, { 44, 44 } } do
		part(model, at(c[1], y - Config.FloorHeight / 2 - 1, c[2]), { Name = "Pillar", Size = Vector3.new(2.5, Config.FloorHeight - 2, 2.5), Color = LIGHT })
	end
	local sign = part(model, at(0, y + 16, 44.3), { Name = "FloorSign", Size = Vector3.new(30, 4, 0.3), Color = DARK })
	label(sign, ft.name:upper(), ft.accent, Enum.NormalId.Front, Vector2.new(800, 110))
	local _ = theme
end

builders.shield = function(model, at, item, theme)
	local y = floorY(item.floor)
	local h = Config.FloorHeight - 2
	local shield = part(model, at(0, y + h / 2, -45), { Name = "Shield", Size = Vector3.new(14, h, 0.6), Color = Color3.fromRGB(80, 170, 255), Material = Enum.Material.ForceField, CanCollide = false, Transparency = 0.2 })
	shield:SetAttribute("Shield", true)
	for _, x in { -7.5, 7.5 } do
		part(model, at(x, y + h / 2, -45), { Name = "Emitter", Size = Vector3.new(1.4, h, 1.4), Color = DARK })
	end
	local _ = theme
end

builders.armory = function(model, at, item, theme)
	local y = floorY(item.floor)
	local desk = part(model, at(-40, y + 1.6, -4), { Name = "Desk", Size = Vector3.new(4, 3.2, 8), Color = METAL })
	local screen = part(model, at(-41.5, y + 5.5, -4), { Name = "Screen", Size = Vector3.new(0.3, 4, 7), Color = Color3.fromRGB(14, 16, 22) })
	label(screen, "ARMORY\nblasters & gear", theme.accent, Enum.NormalId.Right, Vector2.new(400, 220))
	-- a display rack with three blaster silhouettes
	for i, z in { -8, -4, 0 } do
		part(model, at(-44, y + 8 + i * 0.01, z), { Name = "RackGun", Size = Vector3.new(0.4, 0.6, 3), Color = DARK })
	end
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "ArmoryPrompt"
	prompt.ActionText = "Open Armory"
	prompt.ObjectText = "Blaster Shop"
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 10
	prompt.RequiresLineOfSight = false
	prompt.Parent = desk
	desk:SetAttribute("OpensShop", true)
end

builders.dome = function(model, at, item, theme)
	local y = floorY(item.floor) + Config.FloorHeight - 2
	part(model, at(0, y, 0), { Name = "Roof", Size = Vector3.new(92, 0.6, 92), Color = Color3.fromRGB(150, 190, 240), Material = Enum.Material.Glass, Transparency = 0.65 })
	for x = -44, 44, 22 do
		part(model, at(x, y + 0.5, 0), { Name = "Rib", Size = Vector3.new(1, 1, 92), Color = LIGHT })
	end
	for z = -44, 44, 22 do
		part(model, at(0, y + 0.5, z), { Name = "Rib", Size = Vector3.new(92, 1, 1), Color = LIGHT })
	end
	part(model, at(0, y + 8, 0) * CYL_Y, { Name = "Antenna", Size = Vector3.new(16, 1, 1), Shape = Enum.PartType.Cylinder, Color = LIGHT })
	local tip = part(model, at(0, y + 16.5, 0), { Name = "AntennaTip", Size = Vector3.new(2, 2, 2), Shape = Enum.PartType.Ball, Color = theme.accent, Material = Enum.Material.Neon })
	light(tip, theme.accent, 30, 2)
end

local decos: { [string]: (Model, Base, number, any) -> () } = {}

decos.shuttle = function(model, at, y, theme)
	part(model, at(26, y + 0.15, 32) * CYL_Y, { Name = "LandingPad", Size = Vector3.new(0.3, 20, 20), Shape = Enum.PartType.Cylinder, Color = Color3.fromRGB(230, 180, 40), Material = Enum.Material.SmoothPlastic })
	part(model, at(26, y + 0.2, 32) * CYL_Y, { Name = "LandingPadInner", Size = Vector3.new(0.32, 16, 16), Shape = Enum.PartType.Cylinder, Color = DARK })
	local base = at(26, y, 32) * CFrame.Angles(0, math.rad(-90), 0)
	local function s(cf: CFrame, props: { [string]: any })
		part(model, base * cf, props)
	end
	s(CFrame.new(0, 4.5, 0), { Name = "Hull", Size = Vector3.new(6, 4, 14), Color = Color3.fromRGB(215, 215, 210) })
	s(CFrame.new(0, 4.3, -8.5) * CFrame.Angles(math.rad(180), 0, 0), { Name = "Nose", Shape = Enum.PartType.Block, Size = Vector3.new(5, 3.4, 3), Color = Color3.fromRGB(215, 215, 210) })
	s(CFrame.new(0, 6.2, -6.5), { Name = "Cockpit", Size = Vector3.new(4, 1.6, 3), Color = Color3.fromRGB(60, 120, 180), Material = Enum.Material.Glass, Transparency = 0.3 })
	s(CFrame.new(-6, 4, 2) * CFrame.Angles(0, 0, math.rad(-12)), { Name = "Wing", Size = Vector3.new(8, 0.6, 8), Color = Color3.fromRGB(190, 190, 186) })
	s(CFrame.new(6, 4, 2) * CFrame.Angles(0, 0, math.rad(12)), { Name = "Wing", Size = Vector3.new(8, 0.6, 8), Color = Color3.fromRGB(190, 190, 186) })
	s(CFrame.new(0, 8, 5), { Name = "TailFin", Size = Vector3.new(0.6, 5, 5), Color = Color3.fromRGB(190, 190, 186) })
	s(CFrame.new(0, 4.5, 2), { Name = "Stripe", Size = Vector3.new(6.1, 0.8, 6), Color = Color3.fromRGB(230, 130, 40), Material = Enum.Material.SmoothPlastic })
	for _, x in { -1.6, 1.6 } do
		s(CFrame.new(x, 4.5, 7.2) * CFrame.Angles(0, math.rad(90), 0), { Name = "Engine", Size = Vector3.new(1, 2.4, 2.4), Shape = Enum.PartType.Cylinder, Color = theme.accent, Material = Enum.Material.Neon })
	end
	for _, c in { { -2, -4 }, { 2, -4 }, { 0, 5 } } do
		s(CFrame.new(c[1], 1.5, c[2]), { Name = "Gear", Size = Vector3.new(0.6, 3, 0.6), Color = DARK })
	end
end

decos.holotable = function(model, at, y, theme)
	part(model, at(26, y + 1.5, 32) * CYL_Y, { Name = "Table", Size = Vector3.new(3, 14, 14), Shape = Enum.PartType.Cylinder, Color = DARK })
	part(model, at(26, y + 3.05, 32) * CYL_Y, { Name = "TableTop", Size = Vector3.new(0.2, 12, 12), Shape = Enum.PartType.Cylinder, Color = Color3.fromRGB(80, 170, 255), Material = Enum.Material.Neon, Transparency = 0.4 })
	local holo = part(model, at(26, y + 8, 32), { Name = "Hologram", Size = Vector3.new(6, 6, 6), Shape = Enum.PartType.Ball, Color = Color3.fromRGB(80, 170, 255), Material = Enum.Material.ForceField, CanCollide = false })
	light(holo, Color3.fromRGB(80, 170, 255), 20, 2)
	for i = 1, 4 do
		local a = i * math.pi / 2
		part(model, at(26 + math.cos(a) * 5.5, y + 7 + i * 0.5, 32 + math.sin(a) * 5.5), { Name = "Ship", Size = Vector3.new(0.8, 0.3, 1.4), Color = Color3.fromRGB(150, 220, 255), Material = Enum.Material.Neon, CanCollide = false })
	end
	local _ = theme
end

decos.throne = function(model, at, y, theme)
	local base = at(26, y, 34) * CFrame.Angles(0, math.rad(180), 0)
	local function s(cf: CFrame, props: { [string]: any })
		part(model, base * cf, props)
	end
	s(CFrame.new(0, 0.5, 0), { Name = "Step", Size = Vector3.new(14, 1, 10), Color = Color3.fromRGB(25, 22, 28) })
	s(CFrame.new(0, 1.5, 1), { Name = "Step", Size = Vector3.new(10, 1, 7), Color = Color3.fromRGB(35, 30, 38) })
	s(CFrame.new(0, 3, 2), { Name = "Seat", Size = Vector3.new(5, 2, 4), Color = Color3.fromRGB(20, 18, 22) })
	s(CFrame.new(0, 8, 3.6), { Name = "Back", Size = Vector3.new(5, 9, 1), Color = Color3.fromRGB(20, 18, 22) })
	s(CFrame.new(0, 11.5, 3.6), { Name = "Crown", Size = Vector3.new(7, 1, 1.2), Color = theme.accent, Material = Enum.Material.Neon })
	for _, x in { -6, 6 } do
		s(CFrame.new(x, 7, 4), { Name = "Banner", Size = Vector3.new(3, 12, 0.2), Color = Color3.fromRGB(150, 20, 30), Material = Enum.Material.Fabric })
		s(CFrame.new(x, 13.4, 4), { Name = "BannerRod", Size = Vector3.new(3.6, 0.3, 0.3), Color = Color3.fromRGB(200, 170, 80) })
	end
	local seat = Instance.new("Seat")
	seat.Anchored = true
	seat.Size = Vector3.new(4, 0.4, 3.4)
	seat.Transparency = 1
	seat.CFrame = base * CFrame.new(0, 4.1, 2) * CFrame.Angles(0, math.rad(180), 0)
	seat.Parent = model
end

builders.deco = function(model, at, item, theme)
	local fn = decos[(item :: any).model]
	if fn then
		fn(model, at, floorY(item.floor), theme)
	end
end

builders.beacon = function(model, at, item, theme)
	local y = floorY(item.floor)
	part(model, at(-12, y + 1, 36) * CYL_Y, { Name = "BeaconBase", Size = Vector3.new(2, 10, 10), Shape = Enum.PartType.Cylinder, Color = DARK })
	part(model, at(-12, y + 8, 36) * CYL_Y, { Name = "Spire", Size = Vector3.new(14, 2, 2), Shape = Enum.PartType.Cylinder, Color = LIGHT })
	local crystal = part(model, at(-12, y + 17, 36) * CFrame.Angles(math.rad(45), 0, math.rad(45)), { Name = "Crystal", Size = Vector3.new(3.4, 3.4, 3.4), Color = Color3.fromRGB(190, 120, 255), Material = Enum.Material.Neon })
	light(crystal, Color3.fromRGB(190, 120, 255), 40, 3)
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "AscendPrompt"
	prompt.ActionText = "Ascend (rebirth)"
	prompt.ObjectText = "Ascension Beacon"
	prompt.HoldDuration = 1.5
	prompt.MaxActivationDistance = 14
	prompt.RequiresLineOfSight = false
	prompt.Parent = crystal
	local _ = theme
end

function PlotBuilder.build(parent: Instance, plotCf: CFrame, item: TycoonData.Item): Model
	local model = Instance.new("Model")
	model.Name = item.id
	model:SetAttribute("ItemId", item.id)
	local themeFloor = if item.kind == "deck" then (item :: any).unlocks else item.floor
	local theme = TycoonData.Floors[themeFloor]
	local at: Base = function(x, y, z)
		return plotCf * CFrame.new(x, y, z)
	end
	local fn = builders[item.kind]
	if fn then
		fn(model, at, item, theme)
	else
		warn("[PlotBuilder] no builder for", item.kind)
	end
	model.Parent = parent
	return model
end

-- A buy button: a glowing pad with the name and price floating above it.
function PlotBuilder.button(parent: Instance, plotCf: CFrame, item: TycoonData.Item, priceText: string): Part
	local pos = (item :: any).buttonPos :: Vector3
	local y = floorY(item.floor)
	local pad = Instance.new("Part")
	pad.Name = item.id
	pad.Anchored = true
	pad.Shape = Enum.PartType.Cylinder
	pad.Size = Vector3.new(0.6, 4.4, 4.4)
	pad.CFrame = plotCf * CFrame.new(pos.X, y + 0.3, pos.Z) * CYL_Y
	pad.Material = Enum.Material.Neon
	pad.Color = Color3.fromRGB(255, 80, 80)
	pad.CanCollide = false
	pad:SetAttribute("ButtonFor", item.id)
	local bb = Instance.new("BillboardGui")
	bb.Name = "Info"
	bb.Size = UDim2.fromOffset(170, 56)
	bb.StudsOffsetWorldSpace = Vector3.new(0, 3.4, 0)
	bb.MaxDistance = 60
	bb.AlwaysOnTop = false
	local name = Instance.new("TextLabel")
	name.Name = "ItemName"
	name.Size = UDim2.fromScale(1, 0.55)
	name.BackgroundTransparency = 1
	name.Text = item.name
	name.TextColor3 = Color3.fromRGB(240, 244, 255)
	name.TextStrokeTransparency = 0.2
	name.TextScaled = true
	name.Font = Enum.Font.GothamBold
	name.Parent = bb
	local price = Instance.new("TextLabel")
	price.Name = "Price"
	price.Size = UDim2.fromScale(1, 0.45)
	price.Position = UDim2.fromScale(0, 0.55)
	price.BackgroundTransparency = 1
	price.Text = priceText
	price.TextColor3 = Color3.fromRGB(140, 255, 160)
	price.TextStrokeTransparency = 0.2
	price.TextScaled = true
	price.Font = Enum.Font.GothamBold
	price.Parent = bb
	bb.Parent = pad
	pad.Parent = parent
	return pad
end

return PlotBuilder
