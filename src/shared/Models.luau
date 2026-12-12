--!strict
-- Builds things out of parts: armor pieces that come out of the droppers, the blaster
-- and sword tools, and the rocket pack.

local GearData = require(script.Parent.GearData)
local TycoonData = require(script.Parent.TycoonData)

local Models = {}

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

function Models.armorPiece(floor: number, piece: string): Part
	local style = TycoonData.Floors[floor].armor
	local base, trim, visor, mat = style.base, style.trim, style.visor, style.material
	local main: Part
	local function d(props: { [string]: any }, offset: CFrame)
		local p = part(props)
		p.Material = props.Material or mat
		attach(main, p, offset)
		return p
	end

	if piece == "helmet" then
		if floor == 1 then
			-- Legion: boxy helmet, wide dark visor band, colored crest and ear pods
			main = part({ Size = Vector3.new(1.5, 1.5, 1.6), Color = base })
			main.Material = mat
			d({ Size = Vector3.new(1.54, 0.32, 0.3), Color = visor }, CFrame.new(0, 0.15, -0.7))
			d({ Size = Vector3.new(0.25, 0.25, 1.4), Color = trim }, CFrame.new(0, 0.8, 0.05))
			d({ Size = Vector3.new(0.2, 0.6, 0.6), Color = trim, Shape = Enum.PartType.Cylinder }, CFrame.new(0.78, 0, 0))
			d({ Size = Vector3.new(0.2, 0.6, 0.6), Color = trim, Shape = Enum.PartType.Cylinder }, CFrame.new(-0.78, 0, 0))
			d({ Size = Vector3.new(0.9, 0.3, 0.3), Color = Color3.fromRGB(120, 124, 132) }, CFrame.new(0, -0.5, -0.72))
		elseif floor == 2 then
			-- Dominion: round helmet, two big dark lenses and a grille
			main = part({ Size = Vector3.new(1.7, 1.7, 1.7), Color = base, Shape = Enum.PartType.Ball })
			main.Material = mat
			d({ Size = Vector3.new(0.5, 0.5, 0.5), Color = visor, Shape = Enum.PartType.Ball }, CFrame.new(0.35, 0.15, -0.65))
			d({ Size = Vector3.new(0.5, 0.5, 0.5), Color = visor, Shape = Enum.PartType.Ball }, CFrame.new(-0.35, 0.15, -0.65))
			d({ Size = Vector3.new(0.7, 0.35, 0.3), Color = trim }, CFrame.new(0, -0.45, -0.7))
			d({ Size = Vector3.new(1.75, 0.12, 0.5), Color = trim }, CFrame.new(0, 0.55, 0.2))
		else
			-- Eclipse: tall angular helmet, glowing red slit, crest fin
			main = part({ Size = Vector3.new(1.45, 1.8, 1.6), Color = base })
			main.Material = mat
			d({ Size = Vector3.new(1.0, 0.16, 0.2), Color = visor, Material = Enum.Material.Neon }, CFrame.new(0, 0.25, -0.78))
			d({ Size = Vector3.new(0.18, 0.5, 1.5), Color = trim }, CFrame.new(0, 1.1, 0.05))
			d({ Size = Vector3.new(1.0, 0.6, 0.3), Color = trim }, CFrame.new(0, -0.6, -0.72) * CFrame.Angles(math.rad(-15), 0, 0))
		end
	elseif piece == "chest" then
		main = part({ Size = Vector3.new(2, 2, 0.8), Color = base })
		main.Material = mat
		d({ Size = Vector3.new(2.04, 0.3, 0.84), Color = trim }, CFrame.new(0, -0.7, 0))
		d({ Size = Vector3.new(1.2, 0.8, 0.2), Color = base }, CFrame.new(0, 0.4, -0.48))
		if floor == 3 then
			d({ Size = Vector3.new(0.3, 0.3, 0.1), Color = visor, Material = Enum.Material.Neon }, CFrame.new(0, 0.4, -0.6))
		else
			d({ Size = Vector3.new(0.5, 0.25, 0.1), Color = trim }, CFrame.new(-0.5, 0.6, -0.6))
		end
	elseif piece == "gauntlet" then
		main = part({ Size = Vector3.new(1.6, 0.9, 0.9), Color = base, Shape = Enum.PartType.Cylinder })
		main.Material = mat
		d({ Size = Vector3.new(0.25, 1.0, 1.0), Color = trim, Shape = Enum.PartType.Cylinder }, CFrame.new(0.5, 0, 0))
		d({ Size = Vector3.new(0.6, 0.3, 0.4), Color = visor }, CFrame.new(-0.2, 0.45, 0))
	else -- pack
		main = part({ Size = Vector3.new(1.4, 1.6, 0.8), Color = base })
		main.Material = mat
		d({ Size = Vector3.new(1.0, 0.45, 0.45), Color = trim, Shape = Enum.PartType.Cylinder }, CFrame.new(0.45, -0.3, 0.5) * CFrame.Angles(0, 0, math.rad(90)))
		d({ Size = Vector3.new(1.0, 0.45, 0.45), Color = trim, Shape = Enum.PartType.Cylinder }, CFrame.new(-0.45, -0.3, 0.5) * CFrame.Angles(0, 0, math.rad(90)))
		d({ Size = Vector3.new(1.0, 0.25, 0.1), Color = visor }, CFrame.new(0, 0.5, -0.45))
	end
	main.Name = "Armor"
	return main
end

function Models.voidsteelIngot(): Part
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

local function specPart(spec: GearData.PartSpec): Part
	local p = part({
		Size = spec.size,
		Color = spec.color,
		Material = spec.material or Enum.Material.Metal,
		CanCollide = false,
		Massless = true,
	})
	if spec.shape == "ball" then
		p.Shape = Enum.PartType.Ball
	elseif spec.shape == "cyl" then
		p.Shape = Enum.PartType.Cylinder
	end
	return p
end

-- Rotation that makes a Roblox cylinder (which points along X) point along Z.
local CYL = CFrame.Angles(0, math.rad(90), 0)

function Models.tool(gearId: string): Tool
	local gear = GearData.ById[gearId]
	assert(gear, "unknown gear " .. gearId)
	local tool = Instance.new("Tool")
	tool.Name = gear.name
	tool.ToolTip = gear.about
	tool.CanBeDropped = false
	tool.RequiresHandle = true
	tool:SetAttribute("GearId", gear.id)

	local handle = specPart(gear.parts[1])
	handle.Name = "Handle"
	handle.CFrame = CFrame.new()
	handle.Parent = tool

	for i = 2, #gear.parts do
		local spec = gear.parts[i]
		local p = specPart(spec)
		p.Name = if spec.spin then "Spinner" else "Part"
		local offset = CFrame.new(spec.pos)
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

	if gear.kind == "sword" then
		local blade = nil
		for _, child in tool:GetChildren() do
			if child:IsA("BasePart") and child.Material == Enum.Material.Neon then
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

	local muzzle = Instance.new("Attachment")
	muzzle.Name = "Muzzle"
	muzzle.Position = gear.muzzle
	muzzle.Parent = handle

	local fire = Instance.new("Sound")
	fire.Name = "Fire"
	fire.SoundId = "rbxasset://sounds/electronicpingshort.wav"
	fire.Volume = 0.35
	fire.PlaybackSpeed = if gear.kind == "sword" then 0.6 else 1.4
	fire.Parent = handle
	return tool
end

-- Rocket pack worn on the back. Returns the main part (weld it to the torso).
function Models.rocketPack(): Part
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
