--!strict
-- Format: how numbers are written for players, the same on server and client.

local Format = {}

local SUFFIXES = { "", "K", "M", "B", "T", "Qa", "Qi" }

-- One decimal, without a trailing ".0" (2.0 -> "2", 2.5 -> "2.5").
local function oneDecimal(n: number): string
	local text = string.format("%.1f", n)
	return (text:gsub("%.0$", ""))
end

--- 950 -> "950", 1.5 -> "1.5", 1234 -> "1.2K", 5600000 -> "5.6M".
function Format.short(n: number): string
	local i = 1
	-- 999.95 rounds up to "1000.0", so it already takes the next suffix.
	while math.abs(n) >= 999.95 and i < #SUFFIXES do
		n /= 1000
		i += 1
	end
	return oneDecimal(n) .. SUFFIXES[i]
end

return Format
