--!strict
-- Turns big numbers into short text: 1500 -> "1.5K", 6000000 -> "6M".

local Format = {}

-- S21: big numbers go much further now (zone 20 earns ~1.8e45/s), so the list goes on past Dc
local SUFFIXES = { "K", "M", "B", "T", "Qa", "Qi", "Sx", "Sp", "Oc", "No", "Dc", "Ud", "Dd", "Td", "Qad", "Qid", "Sxd", "Spd", "Ocd", "Nod", "Vg" }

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
		-- S21: divide once (repeated /1000 drifted on huge numbers: 2.5e36 showed as 2.49Ud)
		local i = math.clamp(math.floor(math.log10(n) / 3), 1, #SUFFIXES)
		n /= 10 ^ (3 * i)
		if n >= 1000 and i < #SUFFIXES then
			n /= 1000
			i += 1
		elseif n < 1 and i > 1 then
			n *= 1000
			i -= 1
		end
		local EPS = 1e-9 -- so 2.5 never floors to 2.49
		if n >= 100 then
			text = tostring(math.floor(n + EPS))
		elseif n >= 10 then
			text = trimZeros(string.format("%.1f", math.floor(n * 10 + EPS) / 10))
		else
			text = trimZeros(string.format("%.2f", math.floor(n * 100 + EPS) / 100))
		end
		text ..= SUFFIXES[i]
	end
	return if negative then "-" .. text else text
end

function Format.money(n: number): string
	return "$" .. Format.short(n)
end

-- S1: whole number with commas: 1284 -> "1,284" (the distance counter)
function Format.commas(n: number): string
	local s = tostring(math.floor(math.abs(n) + 0.5))
	local out = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	if out:sub(1, 1) == "," then
		out = out:sub(2)
	end
	return if n < 0 then "-" .. out else out
end

return Format
