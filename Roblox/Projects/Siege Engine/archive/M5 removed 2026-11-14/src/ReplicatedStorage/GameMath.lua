--!strict
-- GameMath: shared formulas, used by the server and every phone so both agree.
-- Where each band's castle stands, critter rolls (with luck), income and prices.
-- The server uses these to decide results; phones use them only to draw.
-- Changed after the M3 playtest: one castle per band, no HP, balls give luck.

local GameMath = {}

----------------------------------------------------------------------
-- Castles (one per band)
----------------------------------------------------------------------
function GameMath.castleLook(cfg: any, band: number): any
	return cfg.BandCastleLooks[band] or cfg.BandCastleLooks[1]
end

-- Raised up on a cloud? (Cloud band)
function GameMath.castleLift(cfg: any, band: number): number
	local look = GameMath.castleLook(cfg, band)
	if look.OnCloud then
		return 3 * look.Scale
	end
	return 0
end

-- Where a band's castle stands (on the valley floor, Y = 0)
function GameMath.castleSpot(cfg: any, band: number): Vector3
	local b = cfg.Bands[band]
	local nextStart = if cfg.Bands[band + 1] then cfg.Bands[band + 1].Start else cfg.Map.ValleyLength
	return Vector3.new(cfg.Castles.X, 0, b.Start + (nextStart - b.Start) * cfg.Castles.Depth)
end

-- Where the ball hits it (middle of the front wall)
function GameMath.castleHitPoint(cfg: any, band: number): Vector3
	local scale = GameMath.castleLook(cfg, band).Scale
	return GameMath.castleSpot(cfg, band) + Vector3.new(0, scale * 3.5 + GameMath.castleLift(cfg, band), 0)
end

-- Luck of a shot: the ball's Luck, times the Perfect bonus on a Perfect
function GameMath.shotLuck(cfg: any, ballIndex: number, perfect: boolean): number
	local ball = cfg.WreckingBalls[ballIndex] or cfg.WreckingBalls[1]
	return ball.Luck * (if perfect then cfg.Launch.Perfect.LuckMultiplier else 1)
end
----------------------------------------------------------------------
-- Critters
----------------------------------------------------------------------
function GameMath.critter(cfg: any, id: string): any
	for _, c in cfg.Critters do
		if c.Id == id then
			return c
		end
	end
	return nil
end

function GameMath.mutation(cfg: any, id: string?): any
	if not id or id == "" then
		return nil
	end
	for _, m in cfg.Mutations do
		if m.Id == id then
			return m
		end
	end
	return nil
end

function GameMath.rarityIndex(cfg: any, rarityId: string): number
	for i, r in cfg.Rarities do
		if r.Id == rarityId then
			return i
		end
	end
	return 1
end

function GameMath.rarityColor(cfg: any, rarityId: string): Color3
	local r = cfg.Rarities[GameMath.rarityIndex(cfg, rarityId)]
	return r.Color
end

-- Income per second of one critter (species + mutation)
function GameMath.income(cfg: any, speciesId: string, mutationId: string?): number
	local c = GameMath.critter(cfg, speciesId)
	if not c then
		return 0
	end
	local m = GameMath.mutation(cfg, mutationId)
	return c.Income * (if m then m.Multiplier else 1)
end

function GameMath.sellPrice(cfg: any, speciesId: string, mutationId: string?): number
	return math.floor(GameMath.income(cfg, speciesId, mutationId) * cfg.Pen.SellSeconds)
end

-- Price of the next "Expand Pen" (expands = how many bought already)
function GameMath.expandPrice(cfg: any, expands: number): number
	local p = cfg.Pen.ExpandBasePrice * cfg.Pen.ExpandPriceGrowth ^ expands
	-- round to 2 significant figures so prices look tidy ($150, $330, $730, $1.6K)
	local mag = 10 ^ math.max(0, math.floor(math.log10(p)) - 1)
	return math.floor(p / mag + 0.5) * mag
end

-- The roll weights for a band, with luck. Each rarity step above the
-- commonest critter in that band is multiplied by luck once more
-- (luck 2: one step up x2, two steps up x4 ...).
function GameMath.rollPool(cfg: any, band: number, luck: number): ({ any }, number)
	local lowest = math.huge
	for _, c in cfg.Critters do
		if c.Band == band then
			lowest = math.min(lowest, GameMath.rarityIndex(cfg, c.Rarity))
		end
	end
	local pool = {}
	local total = 0
	for _, c in cfg.Critters do
		if c.Band == band and c.Odds > 0 then
			local steps = GameMath.rarityIndex(cfg, c.Rarity) - lowest
			local w = c.Odds * math.max(1, luck) ^ steps
			total += w
			table.insert(pool, { def = c, weight = w })
		end
	end
	return pool, total
end

-- Roll a critter for a band's castle. luck: from GameMath.shotLuck. rng() returns 0..1.
-- Returns the critter definition, the mutation definition (or nil), and the
-- "1 in X" odds of that critter with this luck.
function GameMath.rollCritter(cfg: any, band: number, luck: number, rng: () -> number): (any, any, number)
	local pool, total = GameMath.rollPool(cfg, band, luck)
	assert(total > 0, "Config.Critters has no critter for band " .. band)
	local pick = rng() * total
	local chosen = pool[#pool]
	for _, entry in pool do
		pick -= entry.weight
		if pick < 0 then
			chosen = entry
			break
		end
	end
	local mutation = nil
	for _, m in cfg.Mutations do
		if rng() < m.Chance then
			mutation = m
			break
		end
	end
	return chosen.def, mutation, math.max(1, math.floor(total / chosen.weight + 0.5))
end

----------------------------------------------------------------------
-- M4: Crank Power, levels and training
----------------------------------------------------------------------
-- Crank Power at a level (level 1 = the starting Crank Power)
function GameMath.crankPower(cfg: any, level: number): number
	return cfg.Crank.StartPower + (math.max(1, level) - 1) * cfg.Crank.PowerPerLevel
end

-- XP needed to go from `level` to the next one
function GameMath.xpToNext(cfg: any, level: number): number
	return math.max(1, math.floor(cfg.Crank.XpBase * cfg.Crank.XpGrowth ^ (math.max(1, level) - 1) + 0.5))
end

-- Add XP: returns the new level, the XP left over, and how many levels were gained
function GameMath.addXp(cfg: any, level: number, xp: number, gain: number): (number, number, number)
	local gained = 0
	xp += gain
	while level < cfg.Crank.MaxLevel and xp >= GameMath.xpToNext(cfg, level) do
		xp -= GameMath.xpToNext(cfg, level)
		level += 1
		gained += 1
	end
	if level >= cfg.Crank.MaxLevel then
		xp = 0
	end
	return level, xp, gained
end

-- Seconds per rep (one turn of the wheel). Stronger players crank faster.
function GameMath.repSeconds(cfg: any, power: number): number
	local T = cfg.Training
	local k = math.clamp((power - cfg.Crank.StartPower) / math.max(1, T.FastAtPower - cfg.Crank.StartPower), 0, 1)
	return T.RepSecondsSlow + (T.RepSecondsFast - T.RepSecondsSlow) * k
end

-- Lowest Crank Power whose max range reaches `distance` with a shot of `share` (0.95 = Green)
function GameMath.powerToReach(cfg: any, distance: number, share: number): number
	return math.max(cfg.Crank.StartPower, math.ceil((distance / share - cfg.Crank.RangeBase) / cfg.Crank.RangePerPower))
end

----------------------------------------------------------------------
-- M4: balls and stations
----------------------------------------------------------------------
-- The "next" ball: the one after the best ball you own (nil = you own the last one).
-- owned: { [number]: boolean }
function GameMath.nextBall(cfg: any, owned: { [number]: boolean }): number?
	local best = 1
	for i in owned do
		if owned[i] and i > best then
			best = i
		end
	end
	if cfg.WreckingBalls[best + 1] then
		return best + 1
	end
	return nil
end

-- "1,3,4" -> { [1] = true, [3] = true, [4] = true } (ball 1 is always owned)
function GameMath.parseOwned(text: string?): { [number]: boolean }
	local owned: { [number]: boolean } = { [1] = true }
	for n in string.gmatch(text or "", "%d+") do
		owned[tonumber(n) :: number] = true
	end
	return owned
end

function GameMath.nextStation(cfg: any, stationIndex: number): number?
	if cfg.CrankStations[stationIndex + 1] then
		return stationIndex + 1
	end
	return nil
end

----------------------------------------------------------------------
-- M5: the onboarding guide
----------------------------------------------------------------------
GameMath.GUIDE_STEPS = 6 -- fire, place, train, reach, ball, station

local function fill(text: string, values: { [string]: any }): string
	return (string.gsub(text, "{(%w+)}", function(key)
		local v = values[key]
		return if v ~= nil then tostring(v) else "{" .. key .. "}"
	end))
end

-- Is guide step `step` done? s = { shots, carrying, level, bands = { ["2"] = true }, balls = { [2] = true }, station }
function GameMath.guideStepDone(cfg: any, step: number, s: any): boolean
	local G = cfg.Guide
	if step == 1 then
		return s.shots >= G.FireShots
	elseif step == 2 then
		return not s.carrying
	elseif step == 3 then
		return s.level >= G.LevelGoal
	elseif step == 4 then
		for key, on in s.bands do
			if on and (tonumber(key) or 0) >= G.ReachBand then
				return true
			end
		end
		return false
	elseif step == 5 then
		for i, on in s.balls do
			if on and i >= G.BallGoal then
				return true
			end
		end
		return false
	elseif step == 6 then
		return s.station >= G.StationGoal
	end
	return true
end

-- Works out where a player is in the guide.
-- step: the saved step. s: as above, plus money. money: turns a number into "$60".
-- Returns the new step (steps already done are skipped; never goes back),
-- the quest text ("" = nothing to show) and the target
-- ("Pad", "Pen", "Crank", "BallShop", "Upgrade" or "" = none).
-- While carrying a critter the text is "" (the critter screen already says
-- "Place your critter") but the target is the pen, so the arrows lead there.
function GameMath.guide(cfg: any, step: number, s: any, money: (number) -> string): (number, string, string)
	local G = cfg.Guide
	if not G.Enabled then
		return GameMath.GUIDE_STEPS + 1, "", ""
	end
	step = math.max(1, math.floor(step))
	while step <= GameMath.GUIDE_STEPS and GameMath.guideStepDone(cfg, step, s) do
		step += 1
	end
	if step > GameMath.GUIDE_STEPS then
		return step, "", ""
	end
	if s.carrying then
		return step, "", "Pen"
	end
	local T = G.Texts
	if step == 1 then
		return step, fill(T.Fire, { n = math.min(s.shots, G.FireShots), goal = G.FireShots }), "Pad"
	elseif step == 3 then
		return step, fill(T.Train, { n = math.min(s.level, G.LevelGoal), goal = G.LevelGoal }), "Crank"
	elseif step == 4 then
		local band = cfg.Bands[G.ReachBand]
		return step, fill(T.Reach, { name = if band then band.Name else "?" }), "Pad"
	elseif step == 5 or step == 6 then
		local def = if step == 5 then cfg.WreckingBalls[G.BallGoal] else cfg.CrankStations[G.StationGoal]
		local price = if def then def.Price else 0
		local values = { name = if def then def.Name else "?", price = money(price), have = money(math.min(s.money, price)) }
		if s.money < price then
			-- can't afford it yet: go earn (fire more shots)
			return step, fill(if step == 5 then T.EarnBall else T.EarnStation, values), "Pad"
		end
		return step, fill(if step == 5 then T.BuyBall else T.BuyStation, values), if step == 5 then "BallShop" else "Upgrade"
	end
	return step, "", "Pen" -- step 2 (only reached while carrying, handled above)
end

----------------------------------------------------------------------
-- M5: friend boost and the critter Index
----------------------------------------------------------------------
function GameMath.friendBoost(cfg: any, friends: number): number
	local F = cfg.FriendBoost
	return math.clamp(friends, 0, F.MaxFriends) * F.PerFriend
end

-- Critters of one band, in Config order
function GameMath.bandCritters(cfg: any, band: number): { any }
	local list = {}
	for _, def in cfg.Critters do
		if def.Band == band then
			table.insert(list, def)
		end
	end
	return list
end

return GameMath
