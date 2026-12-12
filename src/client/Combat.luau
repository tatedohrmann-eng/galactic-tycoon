--!strict
-- Firing blasters (click, or hold for automatic ones), swinging the plasma sword and
-- flying with the rocket pack (hold SPACE / jump in the air). The server checks every hit.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GearData = require(Shared.GearData)
local Remotes = require(Shared.Remotes)

local Combat = {}

local player = Players.LocalPlayer
local mouse = player:GetMouse()
local fireRemote = Remotes.event("Fire")
local swingRemote = Remotes.event("Swing")
local jetRemote = Remotes.event("Jet")

Combat.fuel = 1 -- 0..1, shown on the HUD
local FUEL_SECONDS = 4
local JET_SPEED = 38

local function aimPoint(): Vector3
	return mouse.Hit.Position
end

local function hookTool(tool: Tool)
	local gearId = tool:GetAttribute("GearId")
	if type(gearId) ~= "string" then
		return
	end
	local gear = GearData.ById[gearId]
	if not gear then
		return
	end
	local holding = false
	local last = 0
	tool.Activated:Connect(function()
		if gear.kind == "sword" then
			swingRemote:FireServer(gearId)
			return
		end
		if gear.auto then
			holding = true
			task.spawn(function()
				while holding and tool.Parent == player.Character do
					local now = os.clock()
					if now - last >= gear.rate then
						last = now
						fireRemote:FireServer(gearId, aimPoint())
					end
					task.wait()
				end
			end)
		else
			local now = os.clock()
			if now - last >= gear.rate then
				last = now
				fireRemote:FireServer(gearId, aimPoint())
			end
		end
	end)
	tool.Deactivated:Connect(function()
		holding = false
	end)
	tool.Unequipped:Connect(function()
		holding = false
	end)
	tool.Equipped:Connect(function()
		mouse.Icon = "rbxasset://textures/GunCursor.png"
	end)
	tool.Unequipped:Connect(function()
		mouse.Icon = ""
	end)
end

local function watch(container: Instance)
	for _, t in container:GetChildren() do
		if t:IsA("Tool") and not t:GetAttribute("Hooked") then
			t:SetAttribute("Hooked", true)
			hookTool(t)
		end
	end
	container.ChildAdded:Connect(function(t)
		if t:IsA("Tool") and not t:GetAttribute("Hooked") then
			t:SetAttribute("Hooked", true)
			hookTool(t)
		end
	end)
end

function Combat.start()
	local function onCharacter(char: Model)
		watch(char)
		local backpack = player:WaitForChild("Backpack")
		watch(backpack)
		Combat.fuel = 1
	end
	if player.Character then
		onCharacter(player.Character)
	end
	player.CharacterAdded:Connect(onCharacter)

	-- Rocket pack
	local flying = false
	RunService.RenderStepped:Connect(function(dt)
		local char = player.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
		if not hum or not root or not player:GetAttribute("RocketPack") then
			return
		end
		local state = hum:GetState()
		local airborne = state == Enum.HumanoidStateType.Freefall or state == Enum.HumanoidStateType.Jumping
		local wants = UserInputService:IsKeyDown(Enum.KeyCode.Space) or UserInputService:IsGamepadButtonDown(Enum.UserInputType.Gamepad1, Enum.KeyCode.ButtonA) or hum.Jump
		local shouldFly = airborne and wants and Combat.fuel > 0
		if shouldFly then
			Combat.fuel = math.max(0, Combat.fuel - dt / FUEL_SECONDS)
			local v = root.AssemblyLinearVelocity
			root.AssemblyLinearVelocity = Vector3.new(v.X, math.max(v.Y, JET_SPEED), v.Z)
		elseif not airborne then
			Combat.fuel = math.min(1, Combat.fuel + dt / 1.5)
		end
		if shouldFly ~= flying then
			flying = shouldFly
			jetRemote:FireServer(flying)
		end
	end)
end

return Combat
