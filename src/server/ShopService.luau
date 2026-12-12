--!strict
-- Robux purchases: game passes (sword, rocket pack, cannon, 2x income...) and developer products (money packs, boosts).
-- While an ID in Config is 0, buying inside Studio is free so you can test it.

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Remotes = require(Shared.Remotes)
local DataService = require(script.Parent.DataService)

local ShopService = {}

-- Set by Main: what to do when a product is bought. Return true if it worked.
ShopService.grantProduct = nil :: ((player: Player, key: string) -> boolean)?
ShopService.passesChanged = Instance.new("BindableEvent") -- fires (player)

local ownedCache: { [Player]: { [string]: boolean } } = {}
local handledReceipts: { [string]: boolean } = {}

local function freeInStudio(id: number): boolean
	return id == 0 and Config.StudioFreePurchases and RunService:IsStudio()
end

function ShopService.owns(player: Player, key: string): boolean
	local cache = ownedCache[player]
	if cache and cache[key] then
		return true
	end
	local data = DataService.get(player)
	return data ~= nil and data.testPasses[key] == true
end

function ShopService.ownedList(player: Player): { [string]: boolean }
	local out = {}
	for key in Config.GamePasses do
		out[key] = ShopService.owns(player, key)
	end
	return out
end

local function refresh(player: Player)
	local cache = {}
	ownedCache[player] = cache
	for key, info in Config.GamePasses do
		if info.id ~= 0 then
			local ok, has = pcall(function()
				return MarketplaceService:UserOwnsGamePassAsync(player.UserId, info.id)
			end)
			cache[key] = ok and has == true
		end
	end
	ShopService.passesChanged:Fire(player)
end

local function productKeyFromId(id: number): string?
	for key, info in Config.Products do
		if info.id == id then
			return key
		end
	end
	return nil
end

local function buy(player: Player, key: any)
	if type(key) ~= "string" then
		return
	end
	local pass = Config.GamePasses[key]
	local product = Config.Products[key]
	if pass then
		if ShopService.owns(player, key) then
			return
		end
		if freeInStudio(pass.id) then
			local data = DataService.get(player)
			if data then
				data.testPasses[key] = true
				print("[Shop] Studio test: gave pass", key, "for free")
				ShopService.passesChanged:Fire(player)
				DataService.touch(player)
			end
		elseif pass.id ~= 0 then
			MarketplaceService:PromptGamePassPurchase(player, pass.id)
		end
	elseif product then
		if freeInStudio(product.id) then
			print("[Shop] Studio test: gave product", key, "for free")
			if ShopService.grantProduct then
				ShopService.grantProduct(player, key)
			end
		elseif product.id ~= 0 then
			MarketplaceService:PromptProductPurchase(player, product.id)
		end
	end
end

-- Ask the player to buy a pass or product (used by the store UI and the hub stands).
function ShopService.prompt(player: Player, key: string)
	buy(player, key)
end

function ShopService.start()
	Remotes.event("Buy").OnServerEvent:Connect(buy)

	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, passId, purchased)
		if purchased then
			for key, info in Config.GamePasses do
				if info.id == passId then
					ownedCache[player] = ownedCache[player] or {};
					(ownedCache[player] :: any)[key] = true
				end
			end
			ShopService.passesChanged:Fire(player)
			DataService.touch(player)
		end
	end)

	MarketplaceService.ProcessReceipt = function(receipt)
		if handledReceipts[receipt.PurchaseId] then
			return Enum.ProductPurchaseDecision.PurchaseGranted
		end
		local player = Players:GetPlayerByUserId(receipt.PlayerId)
		local key = productKeyFromId(receipt.ProductId)
		if not player or not key or not ShopService.grantProduct then
			return Enum.ProductPurchaseDecision.NotProcessedYet
		end
		local ok, granted = pcall(ShopService.grantProduct, player, key)
		if ok and granted then
			handledReceipts[receipt.PurchaseId] = true
			return Enum.ProductPurchaseDecision.PurchaseGranted
		end
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end

	Players.PlayerAdded:Connect(refresh)
	for _, p in Players:GetPlayers() do
		task.spawn(refresh, p)
	end
	Players.PlayerRemoving:Connect(function(p)
		ownedCache[p] = nil
	end)
end

return ShopService
