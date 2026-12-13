-- A tiny fake of the Roblox API, just enough to run the model-building code outside
-- Roblox and dump every part (size, position, color...) as JSON for the preview renderer.

-- Vector3 ------------------------------------------------------------------------------
local V3 = {}
V3.__index = function(v, k)
	if k == "Magnitude" then
		return math.sqrt(v.X * v.X + v.Y * v.Y + v.Z * v.Z)
	elseif k == "Unit" then
		local m = math.sqrt(v.X * v.X + v.Y * v.Y + v.Z * v.Z)
		if m == 0 then
			return v
		end
		return Vector3.new(v.X / m, v.Y / m, v.Z / m)
	end
	return V3[k]
end
local function vec(x, y, z)
	return setmetatable({ X = x or 0, Y = y or 0, Z = z or 0, __vec = true }, V3)
end
V3.__add = function(a, b) return vec(a.X + b.X, a.Y + b.Y, a.Z + b.Z) end
V3.__sub = function(a, b) return vec(a.X - b.X, a.Y - b.Y, a.Z - b.Z) end
V3.__unm = function(a) return vec(-a.X, -a.Y, -a.Z) end
V3.__mul = function(a, b)
	if type(a) == "number" then return vec(a * b.X, a * b.Y, a * b.Z) end
	if type(b) == "number" then return vec(a.X * b, a.Y * b, a.Z * b) end
	return vec(a.X * b.X, a.Y * b.Y, a.Z * b.Z)
end
V3.__div = function(a, b)
	if type(b) == "number" then return vec(a.X / b, a.Y / b, a.Z / b) end
	return vec(a.X / b.X, a.Y / b.Y, a.Z / b.Z)
end
function V3.Dot(a, b) return a.X * b.X + a.Y * b.Y + a.Z * b.Z end
function V3.Cross(a, b) return vec(a.Y * b.Z - a.Z * b.Y, a.Z * b.X - a.X * b.Z, a.X * b.Y - a.Y * b.X) end
Vector3 = { new = vec, zero = vec(0, 0, 0), one = vec(1, 1, 1) }

-- CFrame (rotation matrix rows + position) --------------------------------------------
local CF = {}
CF.__index = function(c, k)
	if k == "Position" or k == "p" then return vec(c.x, c.y, c.z) end
	if k == "RightVector" then return vec(c.m[1], c.m[4], c.m[7]) end
	if k == "UpVector" then return vec(c.m[2], c.m[5], c.m[8]) end
	if k == "LookVector" then return vec(-c.m[3], -c.m[6], -c.m[9]) end
	if k == "X" then return c.x end
	if k == "Y" then return c.y end
	if k == "Z" then return c.z end
	return CF[k]
end
local function cf(x, y, z, m)
	return setmetatable({ x = x, y = y, z = z, m = m or { 1, 0, 0, 0, 1, 0, 0, 0, 1 }, __cf = true }, CF)
end
local function mulm(a, b)
	local r = {}
	for i = 0, 2 do
		for j = 0, 2 do
			r[i * 3 + j + 1] = a[i * 3 + 1] * b[j + 1] + a[i * 3 + 2] * b[3 + j + 1] + a[i * 3 + 3] * b[6 + j + 1]
		end
	end
	return r
end
CF.__mul = function(a, b)
	if b.__cf then
		local m = a.m
		local px = m[1] * b.x + m[2] * b.y + m[3] * b.z + a.x
		local py = m[4] * b.x + m[5] * b.y + m[6] * b.z + a.y
		local pz = m[7] * b.x + m[8] * b.y + m[9] * b.z + a.z
		return cf(px, py, pz, mulm(a.m, b.m))
	else
		local m = a.m
		return vec(m[1] * b.X + m[2] * b.Y + m[3] * b.Z + a.x, m[4] * b.X + m[5] * b.Y + m[6] * b.Z + a.y, m[7] * b.X + m[8] * b.Y + m[9] * b.Z + a.z)
	end
end
CF.__add = function(a, v) return cf(a.x + v.X, a.y + v.Y, a.z + v.Z, a.m) end
function CF.Inverse(c)
	local m = c.m
	local t = { m[1], m[4], m[7], m[2], m[5], m[8], m[3], m[6], m[9] }
	local px = -(t[1] * c.x + t[2] * c.y + t[3] * c.z)
	local py = -(t[4] * c.x + t[5] * c.y + t[6] * c.z)
	local pz = -(t[7] * c.x + t[8] * c.y + t[9] * c.z)
	return cf(px, py, pz, t)
end
function CF.ToObjectSpace(a, b) return a:Inverse() * b end
function CF.PointToObjectSpace(a, v) return a:Inverse() * v end
function CF.PointToWorldSpace(a, v) return a * v end
local function rx(t) local c, s = math.cos(t), math.sin(t) return { 1, 0, 0, 0, c, -s, 0, s, c } end
local function ry(t) local c, s = math.cos(t), math.sin(t) return { c, 0, s, 0, 1, 0, -s, 0, c } end
local function rz(t) local c, s = math.cos(t), math.sin(t) return { c, -s, 0, s, c, 0, 0, 0, 1 } end
CFrame = {
	new = function(x, y, z)
		if x == nil then return cf(0, 0, 0) end
		if type(x) == "table" then return cf(x.X, x.Y, x.Z) end
		return cf(x, y, z)
	end,
	Angles = function(a, b, c) return cf(0, 0, 0, mulm(mulm(rx(a), ry(b)), rz(c))) end,
	lookAt = function(pos, target)
		local look = (target - pos).Unit
		local right = look:Cross(vec(0, 1, 0)).Unit
		local up = right:Cross(look)
		return cf(pos.X, pos.Y, pos.Z, { right.X, up.X, -look.X, right.Y, up.Y, -look.Y, right.Z, up.Z, -look.Z })
	end,
}
CFrame.fromEulerAnglesXYZ = CFrame.Angles

-- Small value types -----------------------------------------------------------------------
Color3 = {
	fromRGB = function(r, g, b) return { R = r / 255, G = g / 255, B = b / 255, __color = true } end,
	new = function(r, g, b) return { R = r or 0, G = g or 0, B = b or 0, __color = true } end,
}
local function plain(...) return { ... } end
UDim2 = { new = plain, fromOffset = plain, fromScale = plain }
UDim = { new = plain }
Vector2 = { new = plain }
NumberSequence = { new = plain }
NumberSequenceKeypoint = { new = plain }
ColorSequence = { new = plain }
NumberRange = { new = plain }
TweenInfo = { new = plain }
local function enumProxy(name)
	return setmetatable({}, { __index = function(_, k) return k end })
end
Enum = setmetatable({}, { __index = function(_, k) return enumProxy(k) end })
Random = {
	new = function(seed)
		local state = (seed or 1) * 9301 + 49297
		local function nxt()
			state = (state * 9301 + 49297) % 233280
			return state / 233280
		end
		return {
			NextNumber = function(_, a, b) return a + (b - a) * nxt() end,
			NextInteger = function(_, a, b) return a + math.floor((b - a + 1) * nxt()) end,
			NextUnitVector = function(_)
				local z = nxt() * 2 - 1
				local t = nxt() * math.pi * 2
				local r = math.sqrt(1 - z * z)
				return vec(r * math.cos(t), z, r * math.sin(t))
			end,
		}
	end,
}
task = { spawn = function() end, delay = function() end, wait = function() return 0 end, defer = function() end }

-- Instances ---------------------------------------------------------------------------------
local stubEvent = { Connect = function() return { Disconnect = function() end } end }
local Inst = {}
local instanceMeta
local function newInstance(className)
	local raw = { ClassName = className, Name = className, _children = {}, _attrs = {}, _props = {} }
	if className == "Part" or className == "Seat" or className == "SpawnLocation" or className == "WedgePart" then
		raw._props.Size = vec(4, 1, 2)
		raw._props.CFrame = cf(0, 0, 0)
		raw._props.Color = Color3.fromRGB(163, 162, 165)
		raw._props.Transparency = 0
		raw._props.Material = "Plastic"
		raw._props.Shape = "Block"
	end
	return setmetatable(raw, instanceMeta)
end
instanceMeta = {
	__index = function(self, k)
		if Inst[k] then return Inst[k] end
		local p = rawget(self, "_props")[k]
		if p ~= nil then return p end
		if k == "Parent" then return nil end
		if k == "Position" then
			local c = rawget(self, "_props").CFrame
			return c and c.Position
		end
		local child = Inst.FindFirstChild(self, k)
		if child then return child end
		return stubEvent
	end,
	__newindex = function(self, k, v)
		if k == "Parent" then
			local old = rawget(self, "_props").Parent
			if old then
				for i, c in old._children do
					if c == self then table.remove(old._children, i) break end
				end
			end
			rawget(self, "_props").Parent = v
			if v then table.insert(v._children, self) end
		elseif k == "Position" then
			local c = rawget(self, "_props").CFrame or cf(0, 0, 0)
			rawget(self, "_props").CFrame = cf(v.X, v.Y, v.Z, c.m)
		elseif k == "Name" then
			rawset(self, "Name", v)
		else
			rawget(self, "_props")[k] = v
		end
	end,
}
function Inst.SetAttribute(self, k, v) self._attrs[k] = v end
function Inst.GetAttribute(self, k) return self._attrs[k] end
function Inst.GetChildren(self) return table.clone(self._children) end
function Inst.GetDescendants(self)
	local out = {}
	local function walk(i) for _, c in i._children do table.insert(out, c) walk(c) end end
	walk(self)
	return out
end
function Inst.FindFirstChild(self, name, recursive)
	for _, c in self._children do
		if c.Name == name then return c end
	end
	if recursive then
		for _, c in self._children do
			local f = Inst.FindFirstChild(c, name, true)
			if f then return f end
		end
	end
	return nil
end
Inst.WaitForChild = function(self, name) return Inst.FindFirstChild(self, name) or newInstance("Folder") end
function Inst.FindFirstChildOfClass(self, cls)
	for _, c in self._children do if c.ClassName == cls then return c end end
	return nil
end
Inst.FindFirstChildWhichIsA = function(self, cls, rec)
	for _, c in (if rec then Inst.GetDescendants(self) else self._children) do if c.ClassName == cls then return c end end
	return nil
end
function Inst.IsA(self, cls)
	if cls == "BasePart" then return self.ClassName == "Part" or self.ClassName == "Seat" or self.ClassName == "SpawnLocation" or self.ClassName == "WedgePart" end
	return self.ClassName == cls
end
function Inst.Destroy(self) self.Parent = nil end
function Inst.ClearAllChildren(self) for _, c in Inst.GetChildren(self) do c.Parent = nil end end
function Inst.PivotTo(self, c) end
function Inst.ScaleTo(self, s) end
function Inst.SetNetworkOwner() end
Instance = { new = newInstance }

local services = {}
game = {
	GetService = function(_, name)
		if not services[name] then services[name] = newInstance(name) end
		return services[name]
	end,
}
workspace = game:GetService("Workspace")

function typeof(v)
	if type(v) == "table" then
		if v.__vec then return "Vector3" end
		if v.__cf then return "CFrame" end
		if v.__color then return "Color3" end
		if v.ClassName then return "Instance" end
	end
	return type(v)
end

-- JSON dump of every part under a root --------------------------------------------------------
function dumpParts(root, label)
	local out = {}
	local list = if root.ClassName == "Part" then { root } else {}
	for _, d in Inst.GetDescendants(root) do table.insert(list, d) end
	for _, p in list do
		if Inst.IsA(p, "BasePart") then
			local c = p.CFrame
			local s = p.Size
			local col = p.Color
			table.insert(out, string.format(
				'{"m":[%.4f,%.4f,%.4f,%.4f,%.4f,%.4f,%.4f,%.4f,%.4f],"p":[%.3f,%.3f,%.3f],"s":[%.3f,%.3f,%.3f],"c":[%.3f,%.3f,%.3f],"t":%.2f,"mat":"%s","shape":"%s"}',
				c.m[1], c.m[2], c.m[3], c.m[4], c.m[5], c.m[6], c.m[7], c.m[8], c.m[9],
				c.x, c.y, c.z, s.X, s.Y, s.Z, col.R, col.G, col.B, p.Transparency or 0, tostring(p.Material), if p.ClassName == "WedgePart" then "Wedge" else tostring(p.Shape)))
		end
	end
	print("@@" .. label .. "@@[" .. table.concat(out, ",") .. "]")
end
