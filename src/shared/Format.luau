--!strict
-- Short number formatting: 1500 -> "1.5K", 2300000 -> "2.3M".

local Format = {}

local SUFFIXES = { "", "K", "M", "B", "T", "Qa", "Qi" }

function Format.short(n: number): string
	n = math.floor(n)
	local negative = n < 0
	n = math.abs(n)
	local i = 1
	local v = n
	while v >= 1000 and i < #SUFFIXES do
		v /= 1000
		i += 1
	end
	local text
	if i == 1 then
		text = tostring(v)
	elseif v >= 100 then
		text = string.format("%d%s", math.floor(v), SUFFIXES[i])
	else
		text = string.format("%.1f%s", math.floor(v * 10) / 10, SUFFIXES[i]):gsub("%.0", "", 1)
	end
	return (if negative then "-" else "") .. text
end

function Format.time(seconds: number): string
	seconds = math.max(0, math.floor(seconds))
	return string.format("%d:%02d", seconds // 60, seconds % 60)
end

return Format
