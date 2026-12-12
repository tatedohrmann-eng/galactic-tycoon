--!strict
-- Blasters, the plasma sword and the rocket pack: giving them out, buying them with
-- in-game money, firing and hitting (checked on the server), plus the target drones
-- that float around the station and the showcase stands in the hub.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Debris = game:GetService("Debris")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local GearData = require(Shared.GearData)
local Models = require(Shared.Models)
local Remotes = require(Shared.Remotes)
local Format = require(Shared.Format)

local DataService = require(script.Parent.DataService)
local ShopService = require(script.Parent.ShopService)
local PlotService = require(script.Parent.PlotService)
local WorldBuilder = require(script.Parent.WorldBuilder)

local GearService = {}

local notify: RemoteEvent
local lastShot: { [Player]: number } = {}
local effects: Folder
local dronesFolder: Folder

-- Owning gear --------------------------------------------------------------------------

function GearService.owns(player: Player, gearId: string): boolean
	local gear = GearData.ById[gearId]
	if not gear then
		return false
	end
	if gear.starter then
		return true
	end
	if gear.pass then
		return ShopService.owns(player, gear.pass)
	end
	local data = DataService.get(player)
	return data ~= nil and data.gear[gearId] == true
end

function GearService.ownedList(player: Player): { [string]: boolean }
	local out = {}
	for _, gear in GearData.List do
		out[gear.id] = GearService.owns(player, gear.id)
	end
	return out
end

local function hasTool(player: Player, gearId: string): boolean
	for _, container in { player:FindFirstChildOfClass("Backpack"), player.Character } do
		if container then
			for _, t in container:GetChildren() do
				if t:IsA("Tool") and t:GetAttribute("GearId") == gearId then
					return true
				end
			end
		end
	end
	return false
end

local function wearRocketPack(player: Player)
	local char = player.Character
	if not char or char:FindFirstChild("RocketPack") then
		return
	end
	local torso = (char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso")) :: BasePart?
	if not torso then
		return
	end
	local pack = Models.rocketPack()
	pack.CFrame = torso.CFrame * CFrame.new(0, 0, torso.Size.Z / 2 + 0.35)
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = torso
	weld.Part1 = pack
	weld.Parent = pack
	pack.Anchored = false
	pack.Parent = char
end

-- Give the player every tool they own that they don't have yet.
function GearService.refresh(player: Player)
	local backpack = player:FindFirstChildOfClass("Backpack")
	if not backpack or not player.Character then
		return
	end
	for _, gear in GearData.List do
		if GearService.owns(player, gear.id) and not hasTool(player, gear.id) then
			Models.tool(gear.id).Parent = backpack
		end
	end
	local hasPack = ShopService.owns(player, "RocketPack")
	player:SetAttribute("RocketPack", hasPack)
	if hasPack then
		wearRocketPack(player)
	end
end

local function buyGear(player: Player, gearId: any)
	if type(gearId) ~= "string" then
		return
	end
	local gear = GearData.ById[gearId]
	local data = DataService.get(player)
	if not gear or not data then
		return
	end
	if GearService.owns(player, gearId) then
		return
	end
	if gear.pass then
		ShopService.prompt(player, gear.pass)
		return
	end
	local price = gear.price
	if not price then
		return
	end
	if not DataService.spend(player, price.currency, price.amount) then
		notify:FireClient(player, "Not enough money for the " .. gear.name, Color3.fromRGB(255, 120, 120))
		return
	end
	data.gear[gearId] = true
	DataService.touch(player)
	GearService.refresh(player)
	notify:FireClient(player, "You got the " .. gear.name .. "! Check your hotbar.", Color3.fromRGB(120, 255, 170))
end

-- Hitting things ------------------------------------------------------------------------

local function canHurt(attacker: Player, victim: Player): boolean
	if attacker == victim then
		return false
	end
	if Config.SafeInOwnBase then
		local vChar = victim.Character
		local root = vChar and vChar:FindFirstChild("HumanoidRootPart") :: BasePart?
		if root and PlotService.inOwnBase(victim, root.Position) then
			return false
		end
	end
	return true
end

local damageDrone: (drone: BasePart, amount: number, attacker: Player) -> ()

local function damageAt(attacker: Player, hit: BasePart, amount: number)
	local drone = hit:GetAttribute("Drone") and hit or (hit.Parent and hit.Parent:IsA("BasePart") and hit.Parent:GetAttribute("Drone") and hit.Parent)
	if drone then
		damageDrone(drone :: BasePart, amount, attacker)
		return
	end
	local model = hit:FindFirstAncestorOfClass("Model")
	local hum = model and model:FindFirstChildOfClass("Humanoid")
	if hum and hum.Health > 0 then
		local victim = Players:GetPlayerFromCharacter(model)
		if victim and not canHurt(attacker, victim) then
			return
		end
		hum:TakeDamage(amount)
	end
end

local function boltEffect(from: Vector3, to: Vector3, color: Color3, thick: number)
	local dist = (to - from).Magnitude
	if dist < 0.1 then
		return
	end
	local bolt = Instance.new("Part")
	bolt.Anchored = true
	bolt.CanCollide = false
	bolt.CanQuery = false
	bolt.CanTouch = false
	bolt.CastShadow = false
	bolt.Material = Enum.Material.Neon
	bolt.Color = color
	bolt.Size = Vector3.new(thick, thick, math.min(dist, 6))
	bolt.CFrame = CFrame.lookAt(from, to) * CFrame.new(0, 0, -math.min(dist, 6) / 2)
	bolt.Parent = effects
	-- fly the bolt to the target quickly
	local travel = math.clamp(dist / 400, 0.03, 0.35)
	TweenService:Create(bolt, TweenInfo.new(travel, Enum.EasingStyle.Linear), { CFrame = CFrame.lookAt(from, to) * CFrame.new(0, 0, -dist + math.min(dist, 6) / 2) }):Play()
	Debris:AddItem(bolt, travel + 0.02)
	task.delay(travel, function()
		local spark = Instance.new("Part")
		spark.Anchored = true
		spark.CanCollide = false
		spark.CanQuery = false
		spark.CanTouch = false
		spark.Shape = Enum.PartType.Ball
		spark.Material = Enum.Material.Neon
		spark.Color = color
		spark.Size = Vector3.new(0.8, 0.8, 0.8)
		spark.Position = to
		spark.Parent = effects
		TweenService:Create(spark, TweenInfo.new(0.2), { Size = Vector3.new(2, 2, 2), Transparency = 1 }):Play()
		Debris:AddItem(spark, 0.25)
	end)
end

local function explode(attacker: Player, pos: Vector3, radius: number, damage: number, color: Color3)
	local ball = Instance.new("Part")
	ball.Anchored = true
	ball.CanCollide = false
	ball.CanQuery = false
	ball.CanTouch = false
	ball.Shape = Enum.PartType.Ball
	ball.Material = Enum.Material.Neon
	ball.Color = color
	ball.Size = Vector3.new(1, 1, 1)
	ball.Position = pos
	ball.Parent = effects
	TweenService:Create(ball, TweenInfo.new(0.35), { Size = Vector3.new(radius * 2, radius * 2, radius * 2), Transparency = 1 }):Play()
	Debris:AddItem(ball, 0.4)
	local params = OverlapParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { effects }
	local hitHumanoids: { [Humanoid]: boolean } = {}
	local hitDrones: { [BasePart]: boolean } = {}
	for _, p in Workspace:GetPartBoundsInRadius(pos, radius, params) do
		if p:GetAttribute("Drone") then
			if not hitDrones[p] then
				hitDrones[p] = true
				damageDrone(p, damage, attacker)
			end
		else
			local model = p:FindFirstAncestorOfClass("Model")
			local hum = model and model:FindFirstChildOfClass("Humanoid")
			if hum and not hitHumanoids[hum] then
				hitHumanoids[hum] = true
				damageAt(attacker, p, damage)
			end
		end
	end
end

local function toolFor(player: Player, gearId: string): Tool?
	local char = player.Character
	if not char then
		return nil
	end
	local tool = char:FindFirstChildOfClass("Tool")
	if tool and tool:GetAttribute("GearId") == gearId then
		return tool
	end
	return nil
end

local function fire(player: Player, gearId: any, target: any)
	if type(gearId) ~= "string" or typeof(target) ~= "Vector3" then
		return
	end
	local gear = GearData.ById[gearId]
	if not gear or gear.kind ~= "blaster" or not GearService.owns(player, gearId) then
		return
	end
	local tool = toolFor(player, gearId)
	local handle = tool and tool:FindFirstChild("Handle") :: BasePart?
	if not tool or not handle then
		return
	end
	local now = os.clock()
	if now - (lastShot[player] or 0) < gear.rate * 0.75 then
		return
	end
	lastShot[player] = now

	local muzzle = handle:FindFirstChild("Muzzle") :: Attachment?
	local origin = if muzzle then muzzle.WorldPosition else handle.Position
	local char = player.Character :: Model
	local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if root and (origin - root.Position).Magnitude > 12 then
		return
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { char, effects }

	local sound = handle:FindFirstChild("Fire") :: Sound?
	if sound then
		sound:Play()
	end
	local spin = tool:FindFirstChild("Spinner")
	local spinWeld = spin and spin:FindFirstChild("SpinWeld") :: Weld?
	if spinWeld then
		spinWeld.C0 *= CFrame.Angles(math.rad(40), 0, 0)
	end

	local baseDir = (target - origin).Unit
	for _ = 1, gear.pellets or 1 do
		local dir = baseDir
		local spread = gear.spread or 0
		if spread > 0 then
			local s = math.rad(spread)
			dir = (CFrame.lookAt(Vector3.zero, baseDir) * CFrame.Angles((math.random() - 0.5) * 2 * s, (math.random() - 0.5) * 2 * s, 0)).LookVector
		end
		local result = Workspace:Raycast(origin, dir * gear.range, params)
		local hitPos = if result then result.Position else origin + dir * gear.range
		boltEffect(origin, hitPos, gear.bolt, if gear.blast then 0.6 else 0.25)
		if gear.blast then
			explode(player, hitPos, gear.blast, gear.damage, gear.bolt)
		elseif result then
			damageAt(player, result.Instance :: BasePart, gear.damage)
		end
	end
end

local function swing(player: Player, gearId: any)
	if type(gearId) ~= "string" then
		return
	end
	local gear = GearData.ById[gearId]
	if not gear or gear.kind ~= "sword" or not GearService.owns(player, gearId) then
		return
	end
	local tool = toolFor(player, gearId)
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not tool or not root then
		return
	end
	local now = os.clock()
	if now - (lastShot[player] or 0) < gear.rate * 0.8 then
		return
	end
	lastShot[player] = now
	local handle = tool:FindFirstChild("Handle") :: BasePart?
	local sound = handle and handle:FindFirstChild("Fire") :: Sound?
	if sound then
		sound:Play()
	end
	-- swing: tip the sword forward and back
	task.spawn(function()
		local base = CFrame.new()
		tool.Grip = base * CFrame.Angles(math.rad(-80), 0, 0)
		task.wait(0.18)
		tool.Grip = base * CFrame.Angles(math.rad(-30), 0, 0)
		task.wait(0.12)
		tool.Grip = base
	end)
	local center = root.CFrame * CFrame.new(0, 0, -gear.range / 2)
	local params = OverlapParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { char :: Model, effects }
	local done: { [Instance]: boolean } = {}
	for _, p in Workspace:GetPartBoundsInBox(center, Vector3.new(7, 7, gear.range), params) do
		local key: Instance = p
		if not p:GetAttribute("Drone") then
			local model = p:FindFirstAncestorOfClass("Model")
			local hum = model and model:FindFirstChildOfClass("Humanoid")
			if not hum then
				continue
			end
			key = hum
		end
		if not done[key] then
			done[key] = true
			damageAt(player, p, gear.damage)
		end
	end
end

-- Drones --------------------------------------------------------------------------------

local function makeDrone(home: Vector3): BasePart
	local body = Instance.new("Part")
	body.Name = "ScrapDrone"
	body.Shape = Enum.PartType.Ball
	body.Size = Vector3.new(3, 3, 3)
	body.Color = Color3.fromRGB(70, 74, 84)
	body.Material = Enum.Material.Metal
	body.Anchored = true
	body.CanCollide = false
	body.Position = home
	body:SetAttribute("Drone", true)
	body:SetAttribute("Health", Config.DroneHealth)
	body:SetAttribute("Home", home)
	local function detail(size: Vector3, offset: CFrame, color: Color3, mat: Enum.Material)
		local p = Instance.new("Part")
		p.Size = size
		p.Color = color
		p.Material = mat
		p.Anchored = true
		p.CanCollide = false
		p.CFrame = body.CFrame * offset
		p.Parent = body
	end
	detail(Vector3.new(1.2, 0.8, 0.3), CFrame.new(0, 0.1, -1.4), Color3.fromRGB(255, 70, 60), Enum.Material.Neon)
	detail(Vector3.new(5, 0.25, 1), CFrame.new(0, 0, 0), Color3.fromRGB(120, 124, 132), Enum.Material.Metal)
	detail(Vector3.new(0.3, 1.6, 0.3), CFrame.new(0, 2, 0), Color3.fromRGB(120, 124, 132), Enum.Material.Metal)
	local bb = Instance.new("BillboardGui")
	bb.Name = "HP"
	bb.Size = UDim2.fromOffset(60, 8)
	bb.StudsOffset = Vector3.new(0, 3, 0)
	bb.MaxDistance = 80
	local bg = Instance.new("Frame")
	bg.Size = UDim2.fromScale(1, 1)
	bg.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
	bg.BorderSizePixel = 0
	bg.Parent = bb
	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.Size = UDim2.fromScale(1, 1)
	fill.BackgroundColor3 = Color3.fromRGB(255, 80, 70)
	fill.BorderSizePixel = 0
	fill.Parent = bg
	bb.Parent = body
	body.Parent = dronesFolder
	return body
end

damageDrone = function(drone: BasePart, amount: number, attacker: Player)
	local hp = (drone:GetAttribute("Health") :: number) - amount
	if (drone:GetAttribute("Health") :: number) <= 0 then
		return
	end
	drone:SetAttribute("Health", hp)
	local fill = drone:FindFirstChild("Fill", true) :: Frame?
	if fill then
		fill.Size = UDim2.fromScale(math.max(hp, 0) / Config.DroneHealth, 1)
	end
	if hp > 0 then
		return
	end
	local reward = math.floor(Config.DroneReward * PlotService.highestFloor(attacker) * PlotService.incomeMultiplier(attacker))
	DataService.add(attacker, "credits", reward)
	notify:FireClient(attacker, "Drone destroyed! +" .. Format.short(reward) .. " Credits", Color3.fromRGB(110, 200, 255))
	explode(attacker, drone.Position, 0.1, 0, Color3.fromRGB(255, 160, 60))
	local home = drone:GetAttribute("Home") :: Vector3
	drone:Destroy()
	task.delay(Config.DroneRespawn, function()
		makeDrone(home)
	end)
end

local function startDrones()
	local rng = Random.new()
	for i = 1, Config.DroneCount do
		-- between the bases, around the hub
		local a = (i - 0.5) * (math.pi * 2 / Config.DroneCount) + math.pi / 6
		local r = rng:NextNumber(75, 120)
		makeDrone(Vector3.new(math.cos(a) * r, rng:NextNumber(8, 22), math.sin(a) * r))
	end
	task.spawn(function()
		local t = 0
		while true do
			t += task.wait(0.1)
			for _, drone in dronesFolder:GetChildren() do
				if drone:IsA("BasePart") then
					local home = drone:GetAttribute("Home") :: Vector3
					local seed = home.X * 0.1
					local pos = home + Vector3.new(math.sin(t * 0.5 + seed) * 10, math.sin(t * 1.3 + seed) * 2, math.cos(t * 0.4 + seed) * 10)
					local cf = CFrame.lookAt(pos, pos + Vector3.new(math.cos(t * 0.5 + seed), 0, -math.sin(t * 0.4 + seed)))
					-- move the body and its anchored details together
					local old = drone.CFrame
					drone.CFrame = cf
					for _, d in drone:GetChildren() do
						if d:IsA("BasePart") then
							d.CFrame = cf * old:ToObjectSpace(d.CFrame)
						end
					end
				end
			end
		end
	end)
end

-- Hub showcase stands -----------------------------------------------------------------------

local function showcaseModel(key: string): Model?
	local model = Instance.new("Model")
	if key == "PlasmaSword" or key == "RotaryCannon" then
		local tool = Models.tool(key)
		for _, p in tool:GetChildren() do
			if p:IsA("BasePart") then
				p.Anchored = true
				p.CanCollide = false
				p.Parent = model
			end
		end
		tool:Destroy()
	elseif key == "RocketPack" then
		local pack = Models.rocketPack()
		pack.Anchored = true
		for _, d in pack:GetChildren() do
			if d:IsA("BasePart") then
				d.Anchored = true
			end
		end
		pack.Parent = model
	else
		return nil
	end
	return model
end

local function setupKiosks(kiosks: Folder)
	local spinners: { { model: Model, center: Vector3 } } = {}
	for _, stand in kiosks:GetChildren() do
		local key = stand:GetAttribute("Showcase") :: string
		local center = stand:GetAttribute("ShowcaseCenter") :: Vector3
		local prompt = stand:FindFirstChildWhichIsA("ProximityPrompt", true)
		if prompt then
			prompt.Triggered:Connect(function(player)
				if key == "Shop" then
					Remotes.event("OpenShop"):FireClient(player, "Blasters")
				elseif key == "Store" then
					Remotes.event("OpenShop"):FireClient(player, "Robux")
				else
					ShopService.prompt(player, key)
				end
			end)
		end
		local show = showcaseModel(key)
		if show then
			show.Parent = stand
			pcall(function()
				show:ScaleTo(if key == "RocketPack" then 1.6 else 1.4)
			end)
			table.insert(spinners, { model = show, center = center })
		elseif key == "DoubleCash" then
			local p = Instance.new("Part")
			p.Anchored = true
			p.CanCollide = false
			p.Transparency = 1
			p.Size = Vector3.new(1, 1, 1)
			p.Position = center
			local bb = Instance.new("BillboardGui")
			bb.Size = UDim2.fromOffset(160, 90)
			bb.LightInfluence = 0
			local l = Instance.new("TextLabel")
			l.Size = UDim2.fromScale(1, 1)
			l.BackgroundTransparency = 1
			l.Text = "2x"
			l.TextColor3 = Color3.fromRGB(90, 255, 140)
			l.TextScaled = true
			l.Font = Enum.Font.Michroma
			l.TextStrokeTransparency = 0.2
			l.Parent = bb
			bb.Parent = p
			p.Parent = stand
		end
	end
	task.spawn(function()
		local t = 0
		while true do
			t += task.wait(0.05)
			for _, s in spinners do
				s.model:PivotTo(CFrame.new(s.center + Vector3.new(0, math.sin(t * 2) * 0.4, 0)) * CFrame.Angles(0, t, 0))
			end
		end
	end)
end

function GearService.start(world: WorldBuilder.World)
	notify = Remotes.event("Notify")
	effects = Instance.new("Folder")
	effects.Name = "Effects"
	effects.Parent = world.folder
	dronesFolder = Instance.new("Folder")
	dronesFolder.Name = "Drones"
	dronesFolder.Parent = world.folder

	Remotes.event("BuyGear").OnServerEvent:Connect(buyGear)
	Remotes.event("Fire").OnServerEvent:Connect(fire)
	Remotes.event("Swing").OnServerEvent:Connect(swing)
	Remotes.event("Jet").OnServerEvent:Connect(function(player, on: any)
		local char = player.Character
		local pack = char and char:FindFirstChild("RocketPack")
		if not pack or not ShopService.owns(player, "RocketPack") then
			return
		end
		for _, d in pack:GetDescendants() do
			if d:IsA("ParticleEmitter") then
				d.Enabled = on == true
			end
		end
	end)

	ShopService.passesChanged.Event:Connect(function(player: Player)
		GearService.refresh(player)
	end)
	Players.PlayerRemoving:Connect(function(p)
		lastShot[p] = nil
	end)

	startDrones()
	setupKiosks(world.kiosks)
end

return GearService
