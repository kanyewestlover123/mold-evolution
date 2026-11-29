--!strict
-- Turns big numbers into short text: 1500 -> "1.5K", 6000000 -> "6M".

local Format = {}

local SUFFIXES = { "K", "M", "B", "T", "Qa", "Qi", "Sx", "Sp", "Oc", "No", "Dc" }

local function trimZeros(s: string): string
	if string.find(s, "%.") then
		s = (string.gsub(s, "0+$", ""))
		s = (string.gsub(s, "%.$", ""))
	end
	return s
end

function Format.short(n: number): string
	local negative = n < 0
	n = math.abs(n)
	local text: string
	if n < 1000 then
		text = tostring(math.floor(n))
	else
		local i = 0
		while n >= 1000 and i < #SUFFIXES do
			n /= 1000
			i += 1
		end
		if n >= 100 then
			text = tostring(math.floor(n))
		elseif n >= 10 then
			text = trimZeros(string.format("%.1f", math.floor(n * 10) / 10))
		else
			text = trimZeros(string.format("%.2f", math.floor(n * 100) / 100))
		end
		text ..= SUFFIXES[i]
	end
	return if negative then "-" .. text else text
end

function Format.money(n: number): string
	return "$" .. Format.short(n)
end

return Format
