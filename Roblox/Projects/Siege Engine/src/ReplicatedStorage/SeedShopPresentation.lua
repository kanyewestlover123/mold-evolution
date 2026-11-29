--!strict
-- Read-only view data. All odds come from GameMath.seedOdds; no purchase logic.
local View = {}

function View.state(cfg: any, index: number, mine: { [number]: boolean }, equipped: number, cash: number): string
	if index == equipped then return "EQUIPPED" end
	if mine[index] then return "OWNED" end
	return if cash >= cfg.Seeds[index].Price then "BUY!" else "LOCKED"
end

function View.percent(cfg: any, chance: number): string
	if chance <= 0 then return "0%" end
	if chance < cfg.SeedShop.MinShownChance then
		return "<" .. string.format("%.2f", cfg.SeedShop.MinShownChance * 100) .. "%"
	end
	return string.format("%.2f%%", chance * 100)
end

function View.odds(cfg: any, gameMath: any, index: number, band: number): any
	local normal = gameMath.seedOdds(cfg, index, band, 1, false)
	local best = if cfg.SeedShop.ShowBestCase then gameMath.seedOdds(cfg, index, band, cfg.Flight.LuckEnd, true) else nil
	local bestByRarity = {}
	if best then
		for _, row in best.rarities do bestByRarity[row.rarity] = row.chance end
	end
	local rows = {}
	for _, row in normal.rarities do
		table.insert(rows, { rarity = row.rarity, normal = View.percent(cfg, row.chance),
			best = if best then View.percent(cfg, bestByRarity[row.rarity] or 0) else nil })
	end
	return { band = normal.band, rows = rows }
end


-- S23: how a shop seed moves at time t. Returns lift (x diameter), yaw, roll, flip
-- (radians) and squash (1 = none). phase keeps the cards out of step.
function View.idle(style: string, t: number, phase: number): (number, number, number, number, number)
	local x = t + phase
	if style == "Hop" then
		local u = (x * 1.6) % 1
		local h = 4 * u * (1 - u) -- one bounce
		local squash = if u < 0.12 or u > 0.88 then 0.82 else 1
		return h * 0.22, x * 0.5, 0, 0, squash
	elseif style == "Spin" then
		return math.sin(x * 2) * 0.05, x * 2.6, math.rad(-8), 0, 1
	elseif style == "Wobble" then
		return math.sin(x * 2.2) * 0.04, math.sin(x * 0.7) * 0.6 + phase, math.sin(x * 3.4) * 0.35, 0, 1
	elseif style == "Flip" then
		local u = (x / 3) % 1 -- a flip every 3 seconds, taking the last third
		local flip = if u > 0.66 then (u - 0.66) / 0.34 * math.pi * 2 else 0
		local lift = if u > 0.66 then math.sin((u - 0.66) / 0.34 * math.pi) * 0.2 else math.sin(x * 2) * 0.04
		return lift, x * 0.4, 0, flip, 1
	end
	-- Float
	return math.sin(x * 1.4) * 0.09, x * 0.45, math.rad(-8) + math.sin(x * 0.9) * 0.08, 0, 1
end

-- S23: where trail dot i (1..n) is at time t, as a share of the trail (0 = at the
-- seed, 1 = the far end) and how faded it is (0 = solid, 1 = gone).
function View.trailDot(i: number, n: number, t: number, speed: number): (number, number)
	local u = ((i - 1) / n + t * speed) % 1
	return u, math.clamp(u * 1.15, 0, 1)
end

-- S23: the odds browser's rows for one seed in one zone, with the real roll maths.
-- normal = a throw that stops at the start of the zone (its zone LUCK there, no Perfect);
-- best = a Perfect that stops at the end of the zone. found = { [plantId] = true }.
-- Rows: { id, name, known, oneIn, bestOneIn }, commonest first. No rarity words.
function View.oddsRows(cfg: any, gm: any, lm: any, seedIndex: number, band: number, found: { [string]: boolean }?): { any }
	local b = cfg.Bands[band]
	if not b then return {} end
	local normal = gm.seedOdds(cfg, seedIndex, band, lm.zoneLuck(cfg, b.Start), false)
	local best = gm.seedOdds(cfg, seedIndex, band, lm.zoneLuckEnd(cfg, band), true)
	local bestById = {}
	for _, p in best.plants do bestById[p.id] = p.oneIn end
	local rows = {}
	for _, p in normal.plants do
		local known = found ~= nil and found[p.id] == true
		table.insert(rows, {
			id = p.id,
			name = if known then p.name else cfg.SeedShopArt.OddsUnknownName,
			known = known,
			oneIn = p.oneIn,
			bestOneIn = bestById[p.id] or p.oneIn,
		})
	end
	return rows
end

return View
