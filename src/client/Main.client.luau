--!strict
-- The screen: money bar, side buttons, pop-up messages, the shop (blasters + Robux store)
-- and the Ascend window.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local GearData = require(Shared.GearData)
local Format = require(Shared.Format)
local Remotes = require(Shared.Remotes)
local Combat = require(script.Parent.Combat)

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local BG = Color3.fromRGB(14, 17, 26)
local PANEL = Color3.fromRGB(24, 29, 42)
local ACCENT = Color3.fromRGB(90, 180, 255)
local TEXT = Color3.fromRGB(230, 236, 250)
local GOLD = Color3.fromRGB(255, 205, 70)
local TITLE_FONT = Enum.Font.Michroma
local FONT = Enum.Font.GothamBold

local state: { [string]: any } = { credits = 0, marks = 0, chits = 0, voidsteel = 0, rebirths = 0, multiplier = 1, boostLeft = 0, passes = {}, gear = {}, floor = 1, canAscend = false }
local boostEndsAt = 0

-- UI helpers ------------------------------------------------------------------------------

local function make(className: string, props: { [string]: any }, children: { Instance }?): any
	local inst = Instance.new(className)
	for k, v in props do
		if k ~= "Parent" then
			(inst :: any)[k] = v
		end
	end
	for _, c in children or {} do
		c.Parent = inst
	end
	if props.Parent then
		inst.Parent = props.Parent
	end
	return inst
end

local function corner(r: number): UICorner
	return make("UICorner", { CornerRadius = UDim.new(0, r) })
end

local function stroke(color: Color3, t: number?): UIStroke
	return make("UIStroke", { Color = color, Thickness = t or 1.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border })
end

local function text(props: { [string]: any }): TextLabel
	props.BackgroundTransparency = props.BackgroundTransparency or 1
	props.Font = props.Font or FONT
	props.TextColor3 = props.TextColor3 or TEXT
	props.TextScaled = if props.TextScaled == nil then true else props.TextScaled
	return make("TextLabel", props)
end

local function button(props: { [string]: any }): TextButton
	props.Font = props.Font or FONT
	props.TextColor3 = props.TextColor3 or TEXT
	props.TextScaled = true
	props.AutoButtonColor = true
	local b = make("TextButton", props, { corner(8), make("UITextSizeConstraint", { MaxTextSize = 22 }) })
	return b
end

local gui = make("ScreenGui", { Name = "GalacticHUD", ResetOnSpawn = false, IgnoreGuiInset = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, Parent = playerGui })

-- Money bar ---------------------------------------------------------------------------------

local bar = make("Frame", {
	Name = "MoneyBar",
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 6),
	Size = UDim2.fromOffset(640, 44),
	BackgroundColor3 = BG,
	BackgroundTransparency = 0.15,
	Parent = gui,
}, { corner(12), stroke(ACCENT, 1.5), make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 6) }) })
make("UISizeConstraint", { MaxSize = Vector2.new(640, 44), Parent = bar })

local moneyLabels: { [string]: TextLabel } = {}
for i, c in Config.Currencies do
	local cell = make("Frame", { Size = UDim2.new(0.24, -6, 1, -10), BackgroundColor3 = PANEL, LayoutOrder = i, Parent = bar }, { corner(8) })
	make("Frame", { Size = UDim2.new(0, 6, 1, -12), Position = UDim2.fromOffset(6, 6), BackgroundColor3 = c.color, Parent = cell }, { corner(3) })
	moneyLabels[c.key] = text({ Position = UDim2.fromOffset(16, 2), Size = UDim2.new(1, -20, 1, -4), Text = "0 " .. c.short, TextColor3 = c.color, TextXAlignment = Enum.TextXAlignment.Left, Parent = cell })
end

local infoLine = text({
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 54),
	Size = UDim2.fromOffset(520, 20),
	Text = "",
	TextColor3 = Color3.fromRGB(180, 200, 230),
	TextStrokeTransparency = 0.4,
	Parent = gui,
})

-- Side buttons -------------------------------------------------------------------------------

local side = make("Frame", {
	Name = "Side",
	AnchorPoint = Vector2.new(0, 0.5),
	Position = UDim2.new(0, 10, 0.5, 0),
	Size = UDim2.fromOffset(130, 250),
	BackgroundTransparency = 1,
	Parent = gui,
}, { make("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }) })

local shopBtn = button({ Name = "Shop", Text = "ARMORY", Size = UDim2.new(1, 0, 0, 46), BackgroundColor3 = Color3.fromRGB(40, 110, 200), LayoutOrder = 1, Parent = side })
local storeBtn = button({ Name = "Store", Text = "R$ STORE", Size = UDim2.new(1, 0, 0, 46), BackgroundColor3 = Color3.fromRGB(210, 150, 30), LayoutOrder = 2, Parent = side })
local collectBtn = button({ Name = "Collect", Text = "COLLECT", Size = UDim2.new(1, 0, 0, 46), BackgroundColor3 = Color3.fromRGB(40, 160, 90), LayoutOrder = 3, Parent = side })
local ascendBtn = button({ Name = "Ascend", Text = "ASCEND", Size = UDim2.new(1, 0, 0, 46), BackgroundColor3 = Color3.fromRGB(120, 60, 200), LayoutOrder = 4, Parent = side })
local fuelFrame = make("Frame", { Name = "Fuel", Size = UDim2.new(1, 0, 0, 16), BackgroundColor3 = PANEL, LayoutOrder = 5, Visible = false, Parent = side }, { corner(6) })
local fuelFill = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(255, 160, 60), Parent = fuelFrame }, { corner(6) })
text({ Size = UDim2.fromScale(1, 1), Text = "ROCKET FUEL", TextColor3 = Color3.new(1, 1, 1), TextStrokeTransparency = 0.3, Parent = fuelFrame, ZIndex = 2 })

-- Toasts ----------------------------------------------------------------------------------------

local toastList = make("Frame", {
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -110),
	Size = UDim2.fromOffset(520, 180),
	BackgroundTransparency = 1,
	Parent = gui,
}, { make("UIListLayout", { VerticalAlignment = Enum.VerticalAlignment.Bottom, HorizontalAlignment = Enum.HorizontalAlignment.Center, Padding = UDim.new(0, 4) }) })

local function toast(message: string, color: Color3?)
	if message == "" then
		return
	end
	local t = make("Frame", { Size = UDim2.new(1, 0, 0, 34), BackgroundColor3 = BG, BackgroundTransparency = 0.1, Parent = toastList }, { corner(10), stroke(color or ACCENT, 1.5) })
	local l = text({ Position = UDim2.fromOffset(10, 3), Size = UDim2.new(1, -20, 1, -6), Text = message, TextColor3 = color or TEXT, Parent = t })
	task.delay(4, function()
		TweenService:Create(t, TweenInfo.new(0.4), { BackgroundTransparency = 1 }):Play()
		TweenService:Create(l, TweenInfo.new(0.4), { TextTransparency = 1 }):Play()
		task.wait(0.45)
		t:Destroy()
	end)
	while #toastList:GetChildren() > 6 do
		for _, c in toastList:GetChildren() do
			if c:IsA("Frame") then
				c:Destroy()
				break
			end
		end
	end
end

-- Shop window -----------------------------------------------------------------------------------

local shop = make("Frame", {
	Name = "Shop",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.52),
	Size = UDim2.fromScale(0.62, 0.72),
	BackgroundColor3 = BG,
	BackgroundTransparency = 0.05,
	Visible = false,
	Parent = gui,
}, { corner(16), stroke(ACCENT, 2), make("UISizeConstraint", { MinSize = Vector2.new(380, 300), MaxSize = Vector2.new(900, 620) }) })

local shopTitle = text({ Position = UDim2.fromOffset(20, 10), Size = UDim2.new(1, -120, 0, 34), Text = "ARMORY", Font = TITLE_FONT, TextColor3 = ACCENT, TextXAlignment = Enum.TextXAlignment.Left, Parent = shop })
local closeBtn = button({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 10), Size = UDim2.fromOffset(40, 34), Text = "X", BackgroundColor3 = Color3.fromRGB(170, 50, 60), Parent = shop })

local tabs = make("Frame", { Position = UDim2.fromOffset(20, 52), Size = UDim2.new(1, -40, 0, 34), BackgroundTransparency = 1, Parent = shop }, { make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8) }) })
local list = make("ScrollingFrame", {
	Position = UDim2.fromOffset(20, 96),
	Size = UDim2.new(1, -40, 1, -110),
	BackgroundTransparency = 1,
	ScrollBarThickness = 6,
	CanvasSize = UDim2.new(),
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
	Parent = shop,
}, { make("UIGridLayout", { CellSize = UDim2.new(0.5, -6, 0, 108), CellPadding = UDim2.fromOffset(10, 10), SortOrder = Enum.SortOrder.LayoutOrder }) })

local currentTab = "Blasters"
local renderShop: () -> ()

local CURRENCY: { [string]: any } = {}
for _, c in Config.Currencies do
	CURRENCY[c.key] = c
end

local function idVisible(id: number): boolean
	return id ~= 0 or (RunService:IsStudio() and Config.StudioFreePurchases)
end

local function card(order: number, title: string, about: string, priceLabel: string, priceColor: Color3, owned: boolean, onBuy: () -> (), highlight: Color3?)
	local c = make("Frame", { BackgroundColor3 = PANEL, LayoutOrder = order, Parent = list }, { corner(12), stroke(highlight or Color3.fromRGB(50, 60, 80), 1.5) })
	text({ Position = UDim2.fromOffset(12, 8), Size = UDim2.new(1, -24, 0, 24), Text = title, TextColor3 = highlight or TEXT, TextXAlignment = Enum.TextXAlignment.Left, Parent = c })
	text({ Position = UDim2.fromOffset(12, 34), Size = UDim2.new(1, -24, 0, 34), Text = about, Font = Enum.Font.Gotham, TextColor3 = Color3.fromRGB(170, 180, 200), TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, TextWrapped = true, Parent = c })
	local b = button({ AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -10, 1, -8), Size = UDim2.fromOffset(130, 30), Text = if owned then "OWNED" else priceLabel, BackgroundColor3 = if owned then Color3.fromRGB(50, 60, 70) else priceColor, Parent = c })
	b.Active = not owned
	b.AutoButtonColor = not owned
	if not owned then
		b.MouseButton1Click:Connect(onBuy)
	end
end

local function renderBlasters()
	local order = 0
	for _, gear in GearData.List do
		order += 1
		local stats = if gear.kind == "sword" then string.format("%d dmg melee", gear.damage) else string.format("%d dmg%s | %.1f shots/s%s", gear.damage, if gear.pellets then " x" .. gear.pellets else "", 1 / gear.rate, if gear.auto then " | HOLD" else "")
		local about = gear.about .. "\n" .. stats
		local owned = state.gear[gear.id] == true
		if gear.starter then
			card(order, gear.name, about, "", PANEL, true, function() end)
		elseif gear.pass then
			local pass = Config.GamePasses[gear.pass]
			if pass and idVisible(pass.id) then
				card(order, gear.name, about, "R$ " .. pass.priceHint, Color3.fromRGB(210, 150, 30), owned, function()
					Remotes.event("Buy"):FireServer(gear.pass)
				end, GOLD)
			end
		elseif gear.price then
			local c = CURRENCY[gear.price.currency]
			local afford = (state[gear.price.currency] or 0) >= gear.price.amount
			card(order, gear.name, about, Format.short(gear.price.amount) .. " " .. c.short, if afford then Color3.fromRGB(40, 150, 90) else Color3.fromRGB(110, 50, 60), owned, function()
				Remotes.event("BuyGear"):FireServer(gear.id)
			end, c.color)
		end
	end
end

local function renderRobux()
	local entries = {}
	for key, info in Config.GamePasses do
		table.insert(entries, { key = key, info = info, pass = true })
	end
	for key, info in Config.Products do
		table.insert(entries, { key = key, info = info, pass = false })
	end
	table.sort(entries, function(a, b)
		if a.pass ~= b.pass then
			return a.pass
		end
		return a.info.order < b.info.order
	end)
	local order = 0
	for _, e in entries do
		if idVisible(e.info.id) then
			order += 1
			local owned = e.pass and state.passes[e.key] == true
			local about = e.info.about
			if not e.pass and e.info.kind == "currency" and e.info.currency ~= "voidsteel" and state.rebirths > 0 then
				about ..= string.format(" (x%d from Ascends)", 1 + state.rebirths)
			end
			card(order, e.info.name, about, "R$ " .. e.info.priceHint, Color3.fromRGB(210, 150, 30), owned, function()
				Remotes.event("Buy"):FireServer(e.key)
			end, if e.pass then GOLD else nil)
		end
	end
	if order == 0 then
		text({ Size = UDim2.new(1, 0, 0, 40), Text = "The Robux store opens soon!", Parent = list })
	end
end

local function renderAscend()
	local reward = Config.RebirthVoidsteel * (state.rebirths + 1)
	local c = make("Frame", { BackgroundColor3 = PANEL, LayoutOrder = 1, Parent = list }, { corner(12), stroke(Color3.fromRGB(190, 120, 255), 2) })
	text({ Position = UDim2.fromOffset(12, 8), Size = UDim2.new(1, -24, 0, 26), Text = "ASCEND (rebirth)", Font = TITLE_FONT, TextColor3 = Color3.fromRGB(190, 120, 255), TextXAlignment = Enum.TextXAlignment.Left, Parent = c })
	text({
		Position = UDim2.fromOffset(12, 36),
		Size = UDim2.new(1, -24, 0, 36),
		Text = string.format("Reset your base and money for +%d Voidsteel and +%d%% income forever. You keep blasters, Voidsteel and passes.", reward, Config.RebirthBonus * 100),
		Font = Enum.Font.Gotham,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top,
		Parent = c,
	})
	local b = button({
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -10, 1, -8),
		Size = UDim2.fromOffset(150, 30),
		Text = if state.canAscend then "ASCEND NOW" else "Needs the Beacon",
		BackgroundColor3 = if state.canAscend then Color3.fromRGB(120, 60, 200) else Color3.fromRGB(60, 60, 70),
		Parent = c,
	})
	if state.canAscend then
		b.MouseButton1Click:Connect(function()
			Remotes.event("Rebirth"):FireServer()
			shop.Visible = false
		end)
	end
end

local tabButtons: { [string]: TextButton } = {}
for i, name in { "Blasters", "Robux", "Ascend" } do
	local label = if name == "Robux" then "R$ STORE" else name:upper()
	local b = button({ Size = UDim2.fromOffset(130, 34), Text = label, BackgroundColor3 = PANEL, LayoutOrder = i, Parent = tabs })
	tabButtons[name] = b
	b.MouseButton1Click:Connect(function()
		currentTab = name
		renderShop()
	end)
end

renderShop = function()
	for _, c in list:GetChildren() do
		if not c:IsA("UIGridLayout") then
			c:Destroy()
		end
	end
	for name, b in tabButtons do
		b.BackgroundColor3 = if name == currentTab then Color3.fromRGB(40, 110, 200) else PANEL
	end
	shopTitle.Text = if currentTab == "Blasters" then "ARMORY" elseif currentTab == "Robux" then "ROBUX STORE" else "ASCENSION"
	if currentTab == "Blasters" then
		renderBlasters()
	elseif currentTab == "Robux" then
		renderRobux()
	else
		renderAscend()
	end
end

local function openShop(tab: string)
	currentTab = tab
	shop.Visible = true
	renderShop()
end

shopBtn.MouseButton1Click:Connect(function()
	if shop.Visible and currentTab == "Blasters" then
		shop.Visible = false
	else
		openShop("Blasters")
	end
end)
storeBtn.MouseButton1Click:Connect(function()
	if shop.Visible and currentTab == "Robux" then
		shop.Visible = false
	else
		openShop("Robux")
	end
end)
ascendBtn.MouseButton1Click:Connect(function()
	openShop("Ascend")
end)
collectBtn.MouseButton1Click:Connect(function()
	Remotes.event("Collect"):FireServer()
end)
closeBtn.MouseButton1Click:Connect(function()
	shop.Visible = false
end)

-- Updates ------------------------------------------------------------------------------------------

local function refresh()
	for key, l in moneyLabels do
		l.Text = Format.short(state[key] or 0) .. " " .. CURRENCY[key].short
	end
	local parts = { string.format("Income x%.2g", state.multiplier) }
	if state.rebirths > 0 then
		table.insert(parts, "Ascended x" .. state.rebirths)
	end
	local left = boostEndsAt - os.clock()
	if left > 0 then
		table.insert(parts, "OVERDRIVE " .. Format.time(left))
	end
	infoLine.Text = table.concat(parts, "   |   ")
	collectBtn.Visible = not state.passes.AutoCollect
	ascendBtn.Visible = state.canAscend or state.rebirths > 0
	fuelFrame.Visible = player:GetAttribute("RocketPack") == true
end

Remotes.event("Data").OnClientEvent:Connect(function(data)
	state = data
	boostEndsAt = os.clock() + (data.boostLeft or 0)
	refresh()
	if shop.Visible then
		renderShop()
	end
end)
Remotes.event("Notify").OnClientEvent:Connect(function(message: string, color: Color3?)
	toast(message, color)
end)
Remotes.event("OpenShop").OnClientEvent:Connect(function(tab: string)
	openShop(tab)
end)

RunService.RenderStepped:Connect(function()
	fuelFill.Size = UDim2.fromScale(Combat.fuel, 1)
end)
task.spawn(function()
	while true do
		task.wait(1)
		refresh()
	end
end)

Combat.start()
Remotes.event("RequestData"):FireServer()
toast("Welcome to Galactic Tycoon! Step on the green buttons to build your base.", ACCENT)
