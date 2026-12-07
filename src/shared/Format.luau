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

--- Countdown text: 59 -> "0:59", 754 -> "12:34", 12599 -> "3:29:59".
--- Rounds up, so "0:00" only shows when the wait is really over.
function Format.clock(seconds: number): string
	local total = math.max(0, math.ceil(seconds))
	local hours = total // 3600
	local minutes = total % 3600 // 60
	if hours > 0 then
		return string.format("%d:%02d:%02d", hours, minutes, total % 60)
	end
	return string.format("%d:%02d", minutes, total % 60)
end

return Format
