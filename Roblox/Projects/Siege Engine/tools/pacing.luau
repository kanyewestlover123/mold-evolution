-- Pacing simulator (Addendum 1, stage A1; S17: 20 zones).
-- Plays a pretend "normal" player (train a while, throw once, place the plant,
-- back to training, buy upgrades when they can) and reports when they first
-- throw into each zone and how often they level up.
-- check.luau and s17_test.luau run it and check the S17 pacing targets.
--
-- Every number that changes the GAME lives in Config (Crank, Training,
-- CrankStations, Seeds, Bands, Critters, Discovery). The numbers below only
-- describe how the pretend player behaves.

local Player = {
	TrainSeconds = 45, -- trains this long between throws...
	MinTrainSeconds = 12, -- S17: ...but throws sooner (after at least this long) once the next zone is in reach, like a real player chasing it
	ThrowCycleSeconds = 30, -- walk to the pad, aim, plant reveal, walk to the garden, place, walk back (flight time is added)
	BubbleCatchRate = 0.5, -- taps half of the 2x bubbles
	ThrowShare = 0.95, -- Green (GREAT!) shots, the full range (2026-11-19: Perfect goes no further, it's the luck shot)
	PenSlots = nil :: number?, -- S22: nil = the garden's real size (Config.Pen.StartSlots, plus the expansions they buy)
}

local Pacing = {}
local Format: any = nil -- optional, set by tools that print money (Pacing.Format = Format)
Pacing.Player = Player

-- Expected income of one plant in a zone with a luck value.
-- 2026-11-18: same rules as the server's roll (GameMath.rollCritter): Beginner Luck and
-- the Starter Throws floor by throw number `shots`, and the mutations' average multiplier.
-- 2026-11-19: + `depth` (how far into the zone, Config.ZoneUnlock), as the server rolls.
local function expectedIncome(cfg: any, GM: any, band: number, luck: number, shots: number?, depth: number?): number
	local used = GM.rollBand(cfg, band)
	local pool = GM.rollPool(
		cfg,
		used,
		luck,
		nil,
		GM.beginnerStep and GM.beginnerStep(cfg, shots) or nil,
		if used == band then depth else nil
	)
	local floor = GM.starterThrow and GM.starterThrow(cfg, shots) or nil
	local minStep = if floor and floor.MinStep then floor.MinStep else 0
	local top = 0
	for _, e in pool do
		top = math.max(top, e.step or 0)
	end
	minStep = math.min(minStep, top)
	local sum, total = 0, 0
	for _, e in pool do
		if (e.step or 0) >= minStep then
			sum += e.def.Income * e.weight
			total += e.weight
		end
	end
	-- the average mutation multiplier (a floor mutation replaces anything weaker)
	local want = if floor and floor.Mutation then GM.mutation(cfg, floor.Mutation) else nil
	local wantMul = if want then want.Multiplier else 1
	local none = 1
	local mul = 0
	for _, m in cfg.Mutations do
		if not m.Weather and (m.Chance or 0) > 0 then
			none -= m.Chance
			mul += m.Chance * math.max(m.Multiplier, wantMul)
		end
	end
	mul += math.max(0, none) * wantMul
	return if total > 0 then sum / total * mul else 0
end

-- Average XP multiplier from catching some 2x bubbles
local function bubbleMultiplier(cfg: any): number
	local T = cfg.Training
	local every = (T.BubbleEveryMin + T.BubbleEveryMax) / 2 + T.BubbleSeconds / 2
	local covered = math.min(1, T.BoostSeconds / every) * Player.BubbleCatchRate
	-- S22: crit reps add CritChance x (CritMultiplier - 1) on average
	local crit = 1 + (T.CritChance or 0) * ((T.CritMultiplier or 1) - 1)
	return (1 + (T.BoostMultiplier - 1) * covered) * crit
end

-- Runs the pretend player for `minutes`. Returns:
--   reach[band] = minute they first throw into that zone (nil = never)
--   log = a few lines describing what happened
--   stats = { levelUps = { minute of each level-up }, levels = { [band] = level on reaching it } }
function Pacing.run(cfg: any, GM: any, LM: any, minutes: number, quiet: boolean?): ({ [number]: number }, { string }, any)
	Format = Pacing.Format
	local level, xp = 1, 0
	local station = 1
	local ownedBall = 1
	local money = 0
	local pen: { number } = {}
	local income = 0
	local t = 0
	local throws = 0
	local reach: { [number]: number } = {}
	local log: { string } = {}
	local levelUps: { any } = {} -- { wall minute, training seconds so far }
	local trainClock = 0
	local levelAt: { [number]: number } = {}
	local boost = bubbleMultiplier(cfg)
	local finalBand = #cfg.Bands

	local slots = Player.PenSlots or cfg.Pen.StartSlots -- S22: grows with Expand Garden
	local expands = 0
	local function note(text: string)
		if not quiet then
			table.insert(log, text)
		end
	end

	local function addPlant(inc: number)
		table.insert(pen, inc)
		table.sort(pen, function(a, b)
			return a > b
		end)
		while #pen > slots do
			table.remove(pen)
		end
		income = 0
		for _, v in pen do
			income += v
		end
	end

	local function shop()
		local bought = true
		while bought do
			bought = false
			local nextSt = cfg.CrankStations[station + 1]
			local nextBall = cfg.Seeds[ownedBall + 1]
			-- the guide's order: Sprouty Seed first, then trainers, seeds when they're cheap next to the next trainer
			if ownedBall == 1 and nextBall and money >= nextBall.Price then
				money -= nextBall.Price
				ownedBall += 1
				bought = true
				note(string.format("%7.1f min  buys %s", t / 60, nextBall.Name))
			elseif nextSt and money >= nextSt.Price then
				money -= nextSt.Price
				station += 1
				bought = true
				note(string.format("%7.1f min  buys %s", t / 60, nextSt.Name))
			elseif nextBall and money >= nextBall.Price and (not nextSt or nextBall.Price * 3 <= nextSt.Price) then
				money -= nextBall.Price
				ownedBall += 1
				bought = true
				note(string.format("%7.1f min  buys %s", t / 60, nextBall.Name))
			elseif slots < cfg.Pen.MaxSlots and money >= GM.expandPrice(cfg, expands) and (not nextSt or GM.expandPrice(cfg, expands) * 3 <= nextSt.Price) then
				-- S22: Expand Garden when it's cheap next to the next trainer
				money -= GM.expandPrice(cfg, expands)
				expands += 1
				slots = math.min(cfg.Pen.MaxSlots, slots + cfg.Pen.ExpandSlots)
				bought = true
				note(string.format("%7.1f min  expands the garden to %d (%s)", t / 60, slots, Format and Format.money(GM.expandPrice(cfg, expands - 1)) or ""))
			end
		end
	end

	local function throwDistance(lv: number, share: number): number
		return math.min(LM.maxRange(cfg.Crank, GM.crankPower(cfg, lv)) * share, cfg.Map.ValleyLength - 12)
	end

	local limit = minutes * 60
	while t < limit and not reach[finalBand] do
		-- train (S17: until the next zone is in reach, between MinTrainSeconds and TrainSeconds)
		local share = if throws < cfg.Launch.GuaranteedPerfectShots then cfg.Launch.Perfect.Power else Player.ThrowShare
		local bestBand = 1 -- they start in zone 1, so throwing there is no progress
		for b in reach do
			bestBand = math.max(bestBand, b)
		end
		local trained = 0
		while trained < Player.TrainSeconds do
			if trained >= Player.MinTrainSeconds and LM.bandAt(cfg.Bands, throwDistance(level, share)) > bestBand then
				break
			end
			local rep = GM.repSeconds(cfg, GM.crankPower(cfg, level))
			trained += rep
			trainClock += rep
			local before = level
			level, xp = GM.addXp(cfg, level, xp, cfg.CrankStations[station].XpPerRep * boost)
			if level ~= before then
				local at = (t + trained) / 60
				for _ = before + 1, level do
					table.insert(levelUps, { at, trainClock })
				end
			end
		end
		t += trained
		money += income * trained

		-- throw
		throws += 1
		local distance = throwDistance(level, share)
		local band = math.max(1, LM.bandAt(cfg.Bands, distance))
		for b = 1, band do
			if not reach[b] then
				reach[b] = t / 60
				levelAt[b] = level
				if b > 1 then
					money += GM.discoveryReward(cfg, b) -- S17: zone discovery cash
				end
				note(string.format("%7.1f min  reaches %s (level %d, Throw Power %d, %d studs, $%.3g/s)", t / 60, cfg.Bands[b].Name, level, GM.crankPower(cfg, level), distance, income))
			end
		end
		local luck = GM.rollLuck(cfg, ownedBall, false, LM.zoneLuck(cfg, distance))
		addPlant(expectedIncome(cfg, GM, band, luck, throws, LM.zoneDepth and LM.zoneDepth(cfg, distance) or nil))
		if Pacing.OnThrow then
			Pacing.OnThrow(t / 60, band, luck, income, money) -- S23: lets tools/s23_index_sim.luau roll real plants (2026-11-18: + income and money, for the seed price check)
		end
		local cycle = Player.ThrowCycleSeconds + LM.flightDuration(cfg.Launch, distance, cfg.Bands)
		t += cycle
		money += income * cycle
		shop()
	end
	note(string.format("garden: %d boxes after %d expansions", slots, expands))
	note(string.format("after %.0f min: level %d, Throw Power %d, range %d studs, $%.3g/s, %d throws, trainer %d, seed %d", t / 60, level, GM.crankPower(cfg, level), LM.maxRange(cfg.Crank, GM.crankPower(cfg, level)), income, throws, station, ownedBall))
	return reach, log, { levelUps = levelUps, levels = levelAt, station = station, seed = ownedBall }
end

-- S17: seconds of TRAINING between level-ups (time spent throwing doesn't count),
-- for levels gained between minute `from` and minute `to`: the average, and the
-- longest single wait.
function Pacing.levelGaps(stats: any, from: number, to: number): (number, number)
	local last, worst, sum, n = nil, 0, 0, 0
	for _, e in stats.levelUps do
		if e[1] >= from and e[1] <= to then
			if last then
				worst = math.max(worst, e[2] - last)
				sum += e[2] - last
				n += 1
			end
			last = e[2]
		end
	end
	return if n > 0 then sum / n else 0, worst
end

return Pacing
