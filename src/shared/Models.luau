--!strict
-- Builds things out of parts: armor pieces that come out of the droppers, the blaster
-- and sword tools, and the rocket pack.

local GearData = require(script.Parent.GearData)
local TycoonData = require(script.Parent.TycoonData)
local BlasterMeshes = require(script.Parent.BlasterMeshes)

local Models = {}

-- Your own 3D models ---------------------------------------------------------------------
-- Import a model in Studio, put it in ReplicatedStorage > CustomModels and give it one of
-- these names, and the game uses it instead of the built-in block version:
--   Armor_1_helmet, Armor_1_chest, Armor_1_gauntlet, Armor_1_pack (and Armor_2_..., Armor_3_...)
--   Voidsteel, RocketPack, Gear_<id> (for example Gear_RotaryCannon, Gear_PlasmaSword)
-- Blasters point along -Z (the model's front) and are held by the part named "Handle"
-- (or the model's PrimaryPart). Turn the model in Studio so its front faces the blue arrow.
local function customModel(name: string): Instance?
	local folder = game:GetService("ReplicatedStorage"):FindFirstChild("CustomModels")
	local found = folder and folder:FindFirstChild(name)
	return found and found:Clone()
end

-- Turns a custom model into one main part with every other part welded on.
local function mainPartFrom(inst: Instance, preferred: string?): BasePart?
	if inst:IsA("BasePart") then
		return inst
	end
	local main: BasePart? = nil
	if preferred then
		main = inst:FindFirstChild(preferred, true) :: BasePart?
	end
	if not main and inst:IsA("Model") then
		main = inst.PrimaryPart
	end
	if not main then
		main = inst:FindFirstChildWhichIsA("BasePart", true)
	end
	if not main then
		return nil
	end
	local m = main :: BasePart
	for _, d in inst:GetDescendants() do
		if d:IsA("BasePart") and d ~= m then
			d.Anchored = false
			d.CanCollide = false
			d.Massless = true
			local w = Instance.new("WeldConstraint")
			w.Part0 = m
			w.Part1 = d
			w.Parent = d
			d.Parent = m
		end
	end
	m.Anchored = false
	m.Parent = nil
	return m
end


-- Smooth sculpted weapon meshes ----------------------------------------------------------
-- meshes/GalacticBlasters.glb is imported once in Studio (3D Importer) into ReplicatedStorage.
-- Each weapon is a child model Gear_<id> made of MeshParts named by colour (gun, steel, ...).
-- Sizes and positions come from BlasterMeshes, so the importer's own placement doesn't matter.
local MESH_MATERIAL: { [string]: Enum.Material } = {
	Handle = Enum.Material.Rubber,
	white = Enum.Material.Plastic,
	orange = Enum.Material.Plastic,
	blue = Enum.Material.Plastic,
	olive = Enum.Material.Plastic,
	crimson = Enum.Material.Plastic,
	rust = Enum.Material.CorrodedMetal,
}

local function meshSource(gearId: string): Instance?
	local rs = game:GetService("ReplicatedStorage")
	local lib = rs:FindFirstChild("GalacticBlasters")
	local found = lib and lib:FindFirstChild("Gear_" .. gearId, true)
	return found
end

local function glowPart(g: any): BasePart
	local p = Instance.new("Part")
	if g.shape == "cyl" then
		p.Shape = Enum.PartType.Cylinder
	end
	p.Size = g.size
	p.Color = g.color
	p.Material = Enum.Material.Neon
	p.Transparency = g.transparency
	p.CanCollide = false
	p.CanQuery = false
	p.Massless = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	return p
end

-- Fills `tool` with the mesh version. Returns the Handle, or nil if the meshes aren't imported.
local function buildMeshTool(gearId: string, tool: Tool): BasePart?
	local info = BlasterMeshes.gear[gearId]
	local src = info and meshSource(gearId)
	if not (info and src) then
		return nil
	end
	local parts: { [string]: MeshPart } = {}
	local original: { [string]: Vector3 } = {}
	for _, d in src:GetDescendants() do
		if d:IsA("MeshPart") then
			-- the importer adds "2", "3"... to repeated names; strip them back to the colour key
			local key = string.gsub(d.Name, "_?%d+$", "")
			if info.pieces[key] and not parts[key] then
				parts[key] = d:Clone()
				original[key] = d.Position
			end
		end
	end
	if not parts.Handle then
		return nil
	end
	-- The 3D Importer turns the file to face Roblox's front, which spins every mesh half a
	-- turn inside its part. Spot that by comparing where the pieces landed with the design.
	local flip = CFrame.new()
	local far, farZ = nil, 0
	for key, piece in info.pieces do
		local dz = piece.center.Z - info.pieces.Handle.center.Z
		if math.abs(dz) > math.abs(farZ) then
			far, farZ = key, dz
		end
	end
	if far and (original[far].Z - original.Handle.Z) * farZ < 0 then
		flip = CFrame.Angles(0, math.pi, 0)
	end

	-- An invisible grip part at the design origin holds everything together.
	local base = info.handle
	local handle = Instance.new("Part")
	handle.Name = "Handle"
	handle.Size = Vector3.new(0.3, 0.8, 0.45)
	handle.Transparency = 1
	handle.CanCollide = false
	handle.CanQuery = false
	handle.Massless = true
	handle.CFrame = CFrame.new()
	handle.Parent = tool

	local spinner: BasePart? = nil
	for key, p in parts do
		local colour = string.gsub(key, "^Spin_", "")
		local piece = info.pieces[key]
		p.Color = BlasterMeshes.colors[colour] or p.Color
		p.Material = MESH_MATERIAL[colour] or Enum.Material.Metal
		p.TextureID = ""
		p.CanCollide = false
		p.CanQuery = false
		p.Massless = true
		p.Anchored = false
		for _, child in p:GetChildren() do
			if child:IsA("SurfaceAppearance") then
				child:Destroy()
			end
		end
		p.Size = piece.size
		p.CFrame = CFrame.new(piece.center - base) * flip
		p.Name = if key == "Handle" then "Grip" else key
		if string.sub(key, 1, 5) == "Spin_" and not spinner then
			-- the barrel drum spins around its own centre line (the barrel axis, -Z)
			spinner = p
			p.Name = "Spinner"
			local turn = CFrame.Angles(0, math.rad(90), 0)
			local w = Instance.new("Weld")
			w.Name = "SpinWeld"
			w.Part0 = handle
			w.Part1 = p
			w.C0 = CFrame.new(piece.center - base) * turn
			w.C1 = flip:Inverse() * turn
			w.Parent = p
		end
		p.Parent = tool
	end
	for key, p in parts do
		if p ~= spinner then
			local w = Instance.new("WeldConstraint")
			w.Part0 = if string.sub(key, 1, 5) == "Spin_" and spinner then spinner else handle
			w.Part1 = p
			w.Parent = p
		end
	end
	for _, g in info.glow do
		local p = glowPart(g)
		p.Name = "Glow"
		p.CFrame = CFrame.new(g.pos - base) * CFrame.Angles(math.rad(g.rot.X), math.rad(g.rot.Y), math.rad(g.rot.Z))
		local w = Instance.new("WeldConstraint")
		w.Part0 = handle
		w.Part1 = p
		w.Parent = p
		p.Parent = tool
	end
	local muzzle = Instance.new("Attachment")
	muzzle.Name = "Muzzle"
	muzzle.Position = info.muzzle - base
	muzzle.Parent = handle
	return handle
end

local function part(props: { [string]: any }): Part
	local p = Instance.new("Part")
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for k, v in props do
		(p :: any)[k] = v
	end
	return p
end

-- Glue a detail part onto a main part (keeps its offset).
local function attach(main: BasePart, detail: BasePart, offset: CFrame)
	detail.CFrame = main.CFrame * offset
	detail.Anchored = false
	detail.CanCollide = false
	detail.CanTouch = false
	detail.CanQuery = false
	detail.Massless = true
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = main
	weld.Part1 = detail
	weld.Parent = detail
	detail.Parent = main
end

-- Armor pieces ------------------------------------------------------------------------

local CYL_Y = CFrame.Angles(0, 0, math.rad(90)) -- turn a cylinder so it points up
local CYL_Z = CFrame.Angles(0, math.rad(90), 0) -- turn a cylinder so it points forward/back
local function deg(x: number, y: number, z: number): CFrame
	return CFrame.Angles(math.rad(x), math.rad(y), math.rad(z))
end

-- shape: "block", "ball", "cyl" (along X unless rotated), "wedge"
local function shaped(shape: string, size: Vector3, color: Color3, mat: Enum.Material): BasePart
	local p: BasePart
	if shape == "wedge" then
		p = Instance.new("WedgePart")
	else
		p = Instance.new("Part")
		if shape == "ball" then
			(p :: Part).Shape = Enum.PartType.Ball
		elseif shape == "cyl" then
			(p :: Part).Shape = Enum.PartType.Cylinder
		end
	end
	p.Size = size
	p.Color = color
	p.Material = mat
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	return p
end

function Models.armorPiece(floor: number, piece: string): Part
	local custom = customModel("Armor_" .. floor .. "_" .. piece)
	local customMain = custom and mainPartFrom(custom)
	if customMain then
		customMain.Name = "Armor"
		return customMain :: any
	end
	local theme = TycoonData.Floors[floor]
	local style = theme.armor
	local base, trim, visor, mat = style.base, style.trim, style.visor, style.material
	local accent = theme.accent
	local grey = Color3.fromRGB(120, 124, 132)
	local main: Part
	local function d(shape: string, size: Vector3, offset: CFrame, color: Color3, m: Enum.Material?)
		attach(main, shaped(shape, size, color, m or mat), offset)
	end
	local function glow(shape: string, size: Vector3, offset: CFrame, color: Color3)
		attach(main, shaped(shape, size, color, Enum.Material.Neon), offset)
	end

	if piece == "helmet" then
		main = shaped("ball", Vector3.new(1.7, 1.7, 1.7), base, mat) :: Part
		if floor == 1 then
			-- Legion: rounded dome, wrap-around visor band, orange crest, ear pods with an antenna
			d("cyl", Vector3.new(0.8, 1.62, 1.62), CFrame.new(0, -0.45, 0) * CYL_Y, base)
			d("block", Vector3.new(0.8, 0.3, 0.3), CFrame.new(0, 0.08, -0.78), visor, Enum.Material.Glass)
			d("block", Vector3.new(0.55, 0.3, 0.3), CFrame.new(-0.56, 0.08, -0.56) * deg(0, -40, 0), visor, Enum.Material.Glass)
			d("block", Vector3.new(0.55, 0.3, 0.3), CFrame.new(0.56, 0.08, -0.56) * deg(0, 40, 0), visor, Enum.Material.Glass)
			d("block", Vector3.new(0.16, 0.3, 1.3), CFrame.new(0, 0.86, 0.05), trim)
			for _, x in { -0.86, 0.86 } do
				d("cyl", Vector3.new(0.22, 0.62, 0.62), CFrame.new(x, -0.05, 0.05), trim)
				d("cyl", Vector3.new(0.24, 0.3, 0.3), CFrame.new(x * 1.04, -0.05, 0.05), grey, Enum.Material.Metal)
			end
			d("cyl", Vector3.new(0.9, 0.06, 0.06), CFrame.new(-0.95, 0.45, 0.1) * CYL_Y, grey, Enum.Material.Metal)
			d("block", Vector3.new(0.7, 0.32, 0.25), CFrame.new(0, -0.55, -0.72), grey, Enum.Material.Metal)
			for _, x in { -0.2, 0, 0.2 } do
				d("block", Vector3.new(0.06, 0.24, 0.05), CFrame.new(x, -0.55, -0.86), visor)
			end
			d("block", Vector3.new(1.0, 0.1, 0.4), CFrame.new(0, -0.32, -0.62) * deg(20, 0, 0), trim)
		elseif floor == 2 then
			-- Dominion: smooth dome, brow ridge, big dark eye lenses, grille "mouth" with breather tubes
			d("cyl", Vector3.new(0.25, 1.9, 1.9), CFrame.new(0, -0.72, 0.05) * CYL_Y, base)
			d("block", Vector3.new(1.3, 0.16, 0.35), CFrame.new(0, 0.38, -0.66) * deg(-15, 0, 0), base)
			for _, x in { -0.34, 0.34 } do
				d("ball", Vector3.new(0.52, 0.52, 0.52), CFrame.new(x, 0.1, -0.68), visor, Enum.Material.Glass)
				d("cyl", Vector3.new(0.35, 0.22, 0.22), CFrame.new(x * 1.25, -0.5, -0.58) * CYL_Z * deg(0, 0, 0), trim)
				d("cyl", Vector3.new(0.1, 0.42, 0.42), CFrame.new(x * 2.45, -0.05, 0), trim)
			end
			d("block", Vector3.new(0.62, 0.38, 0.3), CFrame.new(0, -0.42, -0.74), base)
			for _, x in { -0.18, -0.06, 0.06, 0.18 } do
				d("block", Vector3.new(0.05, 0.3, 0.05), CFrame.new(x, -0.42, -0.9), trim)
			end
			d("block", Vector3.new(0.12, 0.5, 1.5), CFrame.new(-0.82, 0.05, 0.05), trim)
			d("block", Vector3.new(0.12, 0.5, 1.5), CFrame.new(0.82, 0.05, 0.05), trim)
		else
			-- Eclipse: dark dome, angular faceplate, glowing red slit, swept-back fins and crest
			d("block", Vector3.new(1.2, 1.0, 0.3), CFrame.new(0, -0.1, -0.74), base)
			glow("block", Vector3.new(1.0, 0.12, 0.1), CFrame.new(0, 0.15, -0.92), visor)
			d("wedge", Vector3.new(0.5, 0.55, 0.5), CFrame.new(-0.4, -0.5, -0.78) * deg(0, 180, 0) * deg(180, 0, 0), trim)
			d("wedge", Vector3.new(0.5, 0.55, 0.5), CFrame.new(0.4, -0.5, -0.78) * deg(0, 180, 0) * deg(180, 0, 0), trim)
			d("wedge", Vector3.new(0.14, 0.6, 1.4), CFrame.new(0, 0.95, 0.15), trim)
			for _, x in { -0.85, 0.85 } do
				d("wedge", Vector3.new(0.12, 0.5, 1.1), CFrame.new(x, 0.2, 0.35) * deg(0, 0, if x < 0 then 25 else -25), trim)
			end
			d("cyl", Vector3.new(0.25, 1.8, 1.8), CFrame.new(0, -0.72, 0.05) * CYL_Y, base)
		end
	elseif piece == "chest" then
		main = shaped("block", Vector3.new(1.9, 1.9, 0.8), base, mat) :: Part
		for _, x in { -1.05, 1.05 } do
			d("ball", Vector3.new(0.95, 0.95, 0.95), CFrame.new(x, 0.6, 0), if floor == 2 then base else trim)
		end
		d("cyl", Vector3.new(0.35, 0.9, 0.9), CFrame.new(0, 1.0, 0) * CYL_Y, grey, Enum.Material.Metal)
		d("wedge", Vector3.new(1.7, 0.5, 0.25), CFrame.new(0, 0.55, -0.5), base)
		for row = 0, 1 do
			for col = -1, 1 do
				d("block", Vector3.new(0.45, 0.3, 0.12), CFrame.new(col * 0.5, -0.15 - row * 0.38, -0.44), if floor == 3 then trim else base)
			end
		end
		d("block", Vector3.new(1.95, 0.25, 0.86), CFrame.new(0, -0.85, 0), trim)
		d("cyl", Vector3.new(0.08, 0.36, 0.36), CFrame.new(0, 0.6, -0.64) * CYL_Z, grey, Enum.Material.Metal)
		glow("cyl", Vector3.new(0.1, 0.22, 0.22), CFrame.new(0, 0.6, -0.68) * CYL_Z, accent)
	elseif piece == "gauntlet" then
		main = shaped("cyl", Vector3.new(1.6, 0.85, 0.85), base, mat) :: Part
		d("cyl", Vector3.new(0.22, 1.0, 1.0), CFrame.new(0.55, 0, 0), trim)
		d("cyl", Vector3.new(0.18, 0.95, 0.95), CFrame.new(-0.7, 0, 0), grey, Enum.Material.Metal)
		d("block", Vector3.new(0.5, 0.55, 0.75), CFrame.new(-0.95, 0, 0), base)
		for _, z in { -0.24, 0, 0.24 } do
			d("block", Vector3.new(0.2, 0.18, 0.18), CFrame.new(-1.2, 0.18, z), trim)
		end
		d("wedge", Vector3.new(0.5, 0.25, 0.9), CFrame.new(0.1, 0.48, 0) * deg(0, 90, 0), trim)
		d("block", Vector3.new(0.6, 0.12, 0.35), CFrame.new(-0.15, 0.45, 0), visor)
		glow("block", Vector3.new(0.12, 0.06, 0.12), CFrame.new(-0.3, 0.52, 0), accent)
	else -- pack
		main = shaped("block", Vector3.new(1.4, 1.6, 0.7), base, mat) :: Part
		for _, x in { -0.45, 0.45 } do
			d("cyl", Vector3.new(1.3, 0.5, 0.5), CFrame.new(x, -0.1, 0.45) * CYL_Y, trim)
			d("cyl", Vector3.new(0.3, 0.55, 0.55), CFrame.new(x, -0.85, 0.45) * CYL_Y, grey, Enum.Material.Metal)
			d("ball", Vector3.new(0.5, 0.5, 0.5), CFrame.new(x, 0.55, 0.45), trim)
		end
		d("block", Vector3.new(1.0, 0.3, 0.12), CFrame.new(0, 0.5, -0.38), visor)
		glow("block", Vector3.new(0.25, 0.1, 0.05), CFrame.new(-0.25, 0.5, -0.45), accent)
		for _, y in { -0.1, -0.3, -0.5 } do
			d("block", Vector3.new(0.9, 0.06, 0.06), CFrame.new(0, y, -0.37), grey, Enum.Material.Metal)
		end
	end
	main.Name = "Armor"
	return main
end

function Models.voidsteelIngot(): Part
	local custom = customModel("Voidsteel")
	local customMain = custom and mainPartFrom(custom)
	if customMain then
		customMain.Name = "Voidsteel"
		return customMain :: any
	end
	local main = part({
		Name = "Voidsteel",
		Size = Vector3.new(1.6, 0.6, 0.9),
		Color = Color3.fromRGB(60, 30, 90),
		Material = Enum.Material.Metal,
	})
	local glow = part({ Size = Vector3.new(1.2, 0.1, 0.6), Color = Color3.fromRGB(190, 120, 255), Material = Enum.Material.Neon })
	attach(main, glow, CFrame.new(0, 0.32, 0))
	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(190, 120, 255)
	light.Range = 8
	light.Brightness = 2
	light.Parent = main
	local sparkle = Instance.new("Sparkles")
	sparkle.SparkleColor = Color3.fromRGB(200, 140, 255)
	sparkle.Parent = main
	return main
end

-- Tools --------------------------------------------------------------------------------

local function specPart(spec: GearData.PartSpec): BasePart
	local p: BasePart
	if spec.shape == "wedge" then
		p = Instance.new("WedgePart")
	else
		p = Instance.new("Part")
		if spec.shape == "ball" then
			(p :: Part).Shape = Enum.PartType.Ball
		elseif spec.shape == "cyl" then
			(p :: Part).Shape = Enum.PartType.Cylinder
		end
	end
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Size = spec.size
	p.Color = spec.color
	p.Material = spec.material or Enum.Material.Metal
	p.Transparency = (spec :: any).transparency or 0
	p.CanCollide = false
	p.Massless = true
	return p
end

-- Rotation that makes a Roblox cylinder (which points along X) point along Z.
local CYL = CFrame.Angles(0, math.rad(90), 0)

local function finishTool(gear: any, tool: Tool, handle: BasePart)
	if gear.kind == "sword" then
		local blade = nil
		for _, child in tool:GetChildren() do
			if child:IsA("BasePart") and child.Material == Enum.Material.Neon and child.Transparency == 0 and (not blade or child.Size.Magnitude > blade.Size.Magnitude) then
				blade = child
			end
		end
		if blade then
			blade.Name = "Blade"
			local light = Instance.new("PointLight")
			light.Color = gear.bolt
			light.Range = 10
			light.Brightness = 3
			light.Parent = blade
		end
		local hum = Instance.new("Sound")
		hum.Name = "Hum"
		hum.SoundId = "rbxasset://sounds/electronicpingshort.wav"
		hum.Volume = 0.4
		hum.Parent = handle
	end

	local fire = Instance.new("Sound")
	fire.Name = "Fire"
	fire.SoundId = "rbxasset://sounds/electronicpingshort.wav"
	fire.Volume = 0.35
	fire.PlaybackSpeed = if gear.kind == "sword" then 0.6 else 1.4
	fire.Parent = handle
end

function Models.tool(gearId: string): Tool
	local gear = GearData.ById[gearId]
	assert(gear, "unknown gear " .. gearId)
	local tool = Instance.new("Tool")
	tool.Name = gear.name
	tool.ToolTip = gear.about
	tool.CanBeDropped = false
	tool.RequiresHandle = true
	tool:SetAttribute("GearId", gear.id)

	local custom = customModel("Gear_" .. gear.id)
	local customHandle = custom and mainPartFrom(custom, "Handle")
	if customHandle then
		customHandle.Name = "Handle"
		customHandle.Parent = tool
		local muzzle = Instance.new("Attachment")
		muzzle.Name = "Muzzle"
		-- front tip of the model's bounding box
		muzzle.Position = Vector3.new(0, 0, -customHandle.Size.Z / 2)
		muzzle.Parent = customHandle
		local fire = Instance.new("Sound")
		fire.Name = "Fire"
		fire.SoundId = "rbxasset://sounds/electronicpingshort.wav"
		fire.Volume = 0.35
		fire.Parent = customHandle
		return tool
	end

	local meshHandle = buildMeshTool(gear.id, tool)
	if meshHandle then
		finishTool(gear, tool, meshHandle)
		return tool
	end

	local handle = specPart(gear.parts[1])
	handle.Name = "Handle"
	handle.CFrame = CFrame.new()
	handle.Parent = tool

	for i = 2, #gear.parts do
		local spec = gear.parts[i]
		local p = specPart(spec)
		p.Name = if spec.spin then "Spinner" else "Part"
		local offset = CFrame.new(spec.pos)
		if spec.rot then
			offset *= CFrame.Angles(math.rad(spec.rot.X), math.rad(spec.rot.Y), math.rad(spec.rot.Z))
		end
		if spec.shape == "cyl" then
			offset *= CYL
		end
		p.CFrame = offset
		if spec.spin then
			-- A Motor-style weld so the barrels can spin.
			local w = Instance.new("Weld")
			w.Name = "SpinWeld"
			w.Part0 = handle
			w.Part1 = p
			w.C0 = offset
			w.Parent = p
			-- six barrels around the drum
			for b = 0, 5 do
				local a = b * math.pi / 3
				local barrel = part({ Size = Vector3.new(spec.size.X + 0.6, 0.18, 0.18), Color = Color3.fromRGB(120, 124, 132), Material = Enum.Material.Metal, Shape = Enum.PartType.Cylinder, CanCollide = false, Massless = true })
				barrel.Name = "Barrel"
				barrel.CFrame = p.CFrame * CFrame.new(-0.3, math.cos(a) * 0.26, math.sin(a) * 0.26)
				local bw = Instance.new("WeldConstraint")
				bw.Part0 = p
				bw.Part1 = barrel
				bw.Parent = barrel
				barrel.Parent = tool
			end
		else
			local w = Instance.new("WeldConstraint")
			w.Part0 = handle
			w.Part1 = p
			w.Parent = p
		end
		p.Parent = tool
	end

	local muzzle = Instance.new("Attachment")
	muzzle.Name = "Muzzle"
	muzzle.Position = gear.muzzle
	muzzle.Parent = handle
	finishTool(gear, tool, handle)
	return tool
end

-- Rocket pack worn on the back. Returns the main part (weld it to the torso).
function Models.rocketPack(): Part
	local custom = customModel("RocketPack")
	local customMain = custom and mainPartFrom(custom)
	if customMain then
		customMain.Name = "RocketPack"
		customMain.CanCollide = false
		customMain.Massless = true
		local att = Instance.new("ParticleEmitter")
		att.Name = "Flame"
		att.Texture = "rbxasset://textures/particles/fire_main.dds"
		att.EmissionDirection = Enum.NormalId.Bottom
		att.Speed = NumberRange.new(12, 16)
		att.Lifetime = NumberRange.new(0.2, 0.35)
		att.Rate = 80
		att.Enabled = false
		att.Parent = customMain
		return customMain :: any
	end
	local main = part({ Name = "RocketPack", Size = Vector3.new(1.4, 1.6, 0.6), Color = Color3.fromRGB(90, 110, 80), Material = Enum.Material.Metal, CanCollide = false, Massless = true })
	local function d(props: { [string]: any }, offset: CFrame): Part
		local p = part(props)
		p.CanCollide = false
		p.Massless = true
		attach(main, p, offset)
		return p
	end
	-- twin rockets with a domed top
	for _, x in { -0.55, 0.55 } do
		local tank = d({ Size = Vector3.new(1.9, 0.6, 0.6), Color = Color3.fromRGB(200, 205, 210), Material = Enum.Material.Metal, Shape = Enum.PartType.Cylinder }, CFrame.new(x, 0, 0.35) * CFrame.Angles(0, 0, math.rad(90)))
		d({ Size = Vector3.new(0.6, 0.6, 0.6), Color = Color3.fromRGB(200, 60, 40), Material = Enum.Material.Metal, Shape = Enum.PartType.Ball }, CFrame.new(x, 0.95, 0.35))
		local nozzle = d({ Size = Vector3.new(0.3, 0.5, 0.5), Color = Color3.fromRGB(40, 40, 44), Material = Enum.Material.Metal, Shape = Enum.PartType.Cylinder }, CFrame.new(x, -1.05, 0.35) * CFrame.Angles(0, 0, math.rad(90)))
		nozzle.Name = "Nozzle"
		local fire = Instance.new("ParticleEmitter")
		fire.Name = "Flame"
		fire.Texture = "rbxasset://textures/particles/fire_main.dds"
		fire.Color = ColorSequence.new(Color3.fromRGB(255, 200, 80), Color3.fromRGB(255, 70, 20))
		fire.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(1, 0.1) })
		fire.Lifetime = NumberRange.new(0.2, 0.35)
		fire.Rate = 80
		fire.Speed = NumberRange.new(12, 16)
		fire.EmissionDirection = Enum.NormalId.Left -- the nozzle is turned, so "Left" points down
		fire.LightEmission = 1
		fire.Enabled = false
		fire.Parent = nozzle
		local _ = tank
	end
	d({ Size = Vector3.new(0.9, 0.18, 0.1), Color = Color3.fromRGB(255, 200, 60), Material = Enum.Material.Neon }, CFrame.new(0, 0.4, -0.32))
	return main
end

return Models
