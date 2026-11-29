--!strict
-- GameMath: shared formulas, used by the server and every phone so both agree.
-- Critter rolls (with luck), income and prices.
-- The server uses these to decide results; phones use them only to draw.
-- S1: castles are gone and seeds replaced the wrecking balls.

local GameMath = {}

-- Luck of a throw: the seed's Luck, times the Perfect bonus on a Perfect
function GameMath.shotLuck(cfg: any, seedIndex: number, perfect: boolean): number
	local seed = cfg.Seeds[seedIndex] or cfg.Seeds[1]
	return seed.Luck * (if perfect then cfg.Launch.Perfect.LuckMultiplier else 1)
end

-- S3: the luck a roll uses: the seed's Luck x the Perfect bonus x the zone LUCK
-- where the seed stopped (LaunchMath.zoneLuck). The server calls this.
-- `meter` (2026-11-19) = the meter colour's LuckMultiplier for a throw below GREAT (0.7..1;
-- nil = 1). A Perfect uses Perfect.LuckMultiplier through `perfect` instead.
function GameMath.rollLuck(cfg: any, seedIndex: number, perfect: boolean, zoneLuck: number, meter: number?): number
	local z = if zoneLuck and zoneLuck == zoneLuck then zoneLuck else 1 -- (NaN or missing counts as 1)
	local m = if typeof(meter) == "number" and meter == meter and meter > 0 then math.min(meter, 1) else 1
	return GameMath.shotLuck(cfg, seedIndex, perfect) * math.max(1, z) * m
end
----------------------------------------------------------------------
-- Critters (S3: plants). Config.Critters = the plants that can be rolled;
-- Config.LegacyCritters = old saved critters, found here but never rolled.
----------------------------------------------------------------------
function GameMath.critter(cfg: any, id: string): any
	for _, c in cfg.Critters do
		if c.Id == id then
			return c
		end
	end
	for _, c in cfg.LegacyCritters or {} do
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

-- The current name of a rarity ("Mythic" from old saves -> "Mythical")
function GameMath.rarityName(cfg: any, rarityId: string?): string
	local id = rarityId or ""
	local alias = cfg.RarityAliases and cfg.RarityAliases[id]
	return alias or id
end

function GameMath.rarityIndex(cfg: any, rarityId: string): number
	local id = GameMath.rarityName(cfg, rarityId)
	for i, r in cfg.Rarities do
		if r.Id == id then
			return i
		end
	end
	return 1
end

function GameMath.rarityColor(cfg: any, rarityId: string): Color3
	local r = cfg.Rarities[GameMath.rarityIndex(cfg, rarityId)]
	return r.Color
end

-- Income per second of one critter (species + mutation + S7: weather mutation)
function GameMath.income(cfg: any, speciesId: string, mutationId: string?, weatherId: string?): number
	local c = GameMath.critter(cfg, speciesId)
	if not c then
		return 0
	end
	local m = GameMath.mutation(cfg, mutationId)
	local w = GameMath.mutation(cfg, weatherId)
	return c.Income * (if m then m.Multiplier else 1) * (if w then w.Multiplier else 1)
end

function GameMath.sellPrice(cfg: any, speciesId: string, mutationId: string?, weatherId: string?): number
	return math.floor(GameMath.income(cfg, speciesId, mutationId, weatherId) * cfg.Pen.SellSeconds)
end

-- S7: the name a mutation shows ("Golden" is saved, "Gold" is shown). "" for none.
function GameMath.mutationName(cfg: any, id: string?): string
	local m = GameMath.mutation(cfg, id)
	return if m then (m.Name or m.Id) else ""
end

-- S7: one weather event from Config.Weather.Events (nil for none / unknown)
function GameMath.weatherEvent(cfg: any, id: string?): any
	if not id or id == "" or not cfg.Weather then
		return nil
	end
	for _, e in cfg.Weather.Events do
		if e.Id == id then
			return e
		end
	end
	return nil
end

-- S7: roll the any-throw mutation (Big, Gold, Rainbow). One roll, so a plant gets
-- at most one and each one's chance is exactly its Chance. nil = none.
function GameMath.rollMutation(cfg: any, rng: () -> number): any
	local r = rng()
	for _, m in cfg.Mutations do
		if not m.Weather and (m.Chance or 0) > 0 then
			r -= m.Chance
			if r < 0 then
				return m
			end
		end
	end
	return nil
end

-- S7: roll the weather mutation for a plant grown during weather event `eventId`.
function GameMath.rollWeatherMutation(cfg: any, eventId: string?, rng: () -> number): any
	local e = GameMath.weatherEvent(cfg, eventId)
	if not e or (e.Chance or 0) <= 0 then
		return nil
	end
	if rng() < e.Chance then
		return GameMath.mutation(cfg, e.Mutation)
	end
	return nil
end

-- S24: the smallest reveal level a result's mutations ask for (Config.Mutations RevealLevel;
-- Diamond and Galaxy ask for 4: sky flash, a beam everyone sees and a chat line). 0 = none.
function GameMath.mutationReveal(cfg: any, mutation: any?, weatherMutation: any?): number
	local level = 0
	for _, m in { mutation, weatherMutation } do
		if m and typeof(m.RevealLevel) == "number" then
			level = math.max(level, m.RevealLevel)
		end
	end
	local levels = cfg.Growth and cfg.Growth.Drama or {}
	return math.clamp(level, 0, #levels)
end

-- S7: the "1 in X" odds of a whole result: the plant's odds, times its mutations'
-- odds when Config.LuckLabels.IncludeMutations is on.
function GameMath.resultOneIn(cfg: any, plantOneIn: number, mutation: any?, weatherMutation: any?, eventId: string?): number
	local oneIn = plantOneIn
	local labels = cfg.LuckLabels
	if labels and labels.IncludeMutations then
		if mutation and (mutation.Chance or 0) > 0 then
			oneIn *= 1 / mutation.Chance
		end
		local e = GameMath.weatherEvent(cfg, eventId)
		if weatherMutation and e and (e.Chance or 0) > 0 then
			oneIn *= 1 / e.Chance
		end
	end
	return math.max(1, math.floor(oneIn + 0.5))
end

-- S7: the luck label for odds of 1 in `oneIn`: its number (1 = LUCKY! ... 4 = INSANE LUCK!)
-- and text. 0 and "" when the odds are too common for a label.
-- S17: a label with a Rarity (SECRET!!) only counts for a plant of that rarity.
function GameMath.luckTier(cfg: any, oneIn: number, rarity: string?): (number, string)
	local tier, text = 0, ""
	local labels = cfg.LuckLabels
	if labels then
		for i, t in labels.Tiers do
			if oneIn >= t.OneIn and (t.Rarity == nil or t.Rarity == rarity) then
				tier, text = i, t.Text
			end
		end
	end
	return tier, text
end

-- Price of the next "Expand Pen" (expands = how many bought already)
function GameMath.expandPrice(cfg: any, expands: number): number
	-- S22: a price list (one per expansion) wins over the base x growth rule
	local list = cfg.Pen.ExpandPrices
	if list and #list > 0 then
		return list[math.clamp(expands + 1, 1, #list)]
	end
	local p = cfg.Pen.ExpandBasePrice * cfg.Pen.ExpandPriceGrowth ^ expands
	-- round to 2 significant figures so prices look tidy ($150, $330, $730, $1.6K)
	local mag = 10 ^ math.max(0, math.floor(math.log10(p)) - 1)
	return math.floor(p / mag + 0.5) * mag
end

----------------------------------------------------------------------
-- S4: garden planter boxes (Config.Garden). Used by the server to put plants
-- in boxes and by the phone/map to draw the boxes in the same places.
----------------------------------------------------------------------
-- How many planter boxes the garden layout has room for
function GameMath.gardenCapacity(cfg: any): number
	local G = cfg.Garden
	return G.Columns * G.Rows
end

-- How many boxes a player can use: their bought slots, never more than the layout holds.
-- S9: bonus = extra boxes from the Extra Garden Slots gamepass (can go past Pen.MaxSlots).
function GameMath.gardenSlots(cfg: any, penSlots: number, bonus: number?): number
	local b = math.max(0, bonus or 0)
	return math.max(0, math.min(penSlots + b, cfg.Pen.MaxSlots + b, GameMath.gardenCapacity(cfg)))
end

-- Where box number `slot` sits, as (x, z) studs from the middle of the garden
-- floor (PenArea). -z is the gate side. Box 1 is the front row's left end.
function GameMath.gardenSlotOffset(cfg: any, slot: number): (number, number)
	local G = cfg.Garden
	local col = (slot - 1) % G.Columns + 1
	local row = (slot - 1) // G.Columns + 1
	local o = col - (G.Columns + 1) / 2 -- -2.5 .. 2.5 for 6 columns
	local x = o * G.ColumnSpacing
	if o > 0 then
		x += G.AisleWidth / 2
	elseif o < 0 then
		x -= G.AisleWidth / 2
	end
	-- the front row sits FrontGap from the gate fence; each next row is further back
	local half = (cfg.Map.PenSize - 2) / 2 -- PenArea is PenSize - 2 across
	local z = -half + G.FrontGap + (row - 1) * G.RowSpacing
	return x, z
end

-- The free box nearest to (x, z) (garden-floor studs), or nil when every box
-- is taken. taken[slot] = true for boxes in use. Without x/z: the lowest free box.
-- S9: bonus = Extra Garden Slots boxes (see gardenSlots).
function GameMath.freeGardenSlot(cfg: any, taken: { [number]: boolean }, slots: number, x: number?, z: number?, bonus: number?): number?
	local best, bestD = nil, math.huge
	for slot = 1, GameMath.gardenSlots(cfg, slots, bonus) do
		if not taken[slot] then
			if x == nil or z == nil then
				return slot
			end
			local sx, sz = GameMath.gardenSlotOffset(cfg, slot)
			local d = (sx - x) ^ 2 + (sz - z) ^ 2
			if d < bestD then
				best, bestD = slot, d
			end
		end
	end
	return best
end

-- S3: can plants from this zone be rolled? (Sky Garden stays locked until it opens.)
function GameMath.bandRollable(cfg: any, band: number): boolean
	local R = cfg.Rolls or {}
	return not (R.LockedBands and R.LockedBands[band])
end

-- How much one rarity step is boosted at this luck: luck ^ LuckPower,
-- with luck counted between 1 and Config.Rolls.MaxLuck.
-- S9: boost = paid/server luck (100x Luck Throw, Server Luck Boost). It multiplies
-- on top and is NOT held to MaxLuck, so a 100x throw really is 100x.
function GameMath.luckStep(cfg: any, luck: number, boost: number?): number
	local R = cfg.Rolls or {}
	local l = if luck and luck == luck then luck else 1
	l = math.clamp(l, 1, R.MaxLuck or math.huge)
	local b = if boost and boost == boost then math.max(1, boost) else 1
	-- S21: paid/server boosts use their own power (BoostPower), so lowering LuckPower for
	-- the bigger zone LUCK didn't make a 100x Luck Throw or the Lucky Aura any weaker
	return l ^ (R.LuckPower or 1) * b ^ (R.BoostPower or R.LuckPower or 1)
end

-- S21: LUCKY AURA. A Secret plant gives everyone in the server Config.LuckyAura.Luck
-- extra luck (a boost, like the Server Luck Boost) until `endsAt` (server time).
function GameMath.luckyAura(cfg: any, nowT: number, endsAt: number?): number
	local A = cfg.LuckyAura
	if not (A and A.Enabled) or typeof(endsAt) ~= "number" or nowT >= endsAt then
		return 1
	end
	return math.max(1, A.Luck)
end

-- S21: when a new Lucky Aura (started at nowT) ends. A second one while it runs starts the
-- full time again but never stacks: the most left is always Config.LuckyAura.Seconds.
function GameMath.luckyAuraEnds(cfg: any, nowT: number, endsAt: number?): number
	local A = cfg.LuckyAura
	local ends = if typeof(endsAt) == "number" then endsAt else 0
	return math.max(ends, nowT + (A and A.Seconds or 0))
end

-- S21: does this plant start a Lucky Aura? (Config.LuckyAura.Rarity, "Secret")
function GameMath.startsLuckyAura(cfg: any, def: any): boolean
	local A = cfg.LuckyAura
	return A ~= nil and A.Enabled == true and def ~= nil and def.Rarity == A.Rarity
end

-- The roll weights for a band, with luck. Each rarity step above the
-- commonest plant in that band multiplies its Odds by GameMath.luckStep once more.
-- Locked bands give an empty pool.
-- 2026-11-18: BEGINNER LUCK. How much extra a player's throw number `shots` (1 = their
-- first throw ever) multiplies each rarity step by (Config.BeginnerLuck). 1 = none.
function GameMath.beginnerStep(cfg: any, shots: number?): number
	local B = cfg.BeginnerLuck
	if not (B and B.Enabled) or typeof(shots) ~= "number" or shots ~= shots or shots < 1 then
		return 1
	end
	local throws = math.max(1, B.Throws or 1)
	local left = math.clamp(1 - (math.floor(shots) - 1) / throws, 0, 1)
	return 1 + (math.max(1, B.Start or 1) - 1) * left
end

-- 2026-11-18: STARTER THROWS. The floor for throw number `shots` (Config.StarterThrows),
-- or nil when that throw has none.
function GameMath.starterThrow(cfg: any, shots: number?): any
	local S = cfg.StarterThrows
	if not (S and S.Enabled) or typeof(shots) ~= "number" or shots ~= shots then
		return nil
	end
	return S[math.floor(shots)]
end

-- 2026-11-19: the highest rarity step of zone `band` (0 = its commonest) that can grow `depth`
-- (0..1) into the zone (Config.ZoneUnlock, hidden from players). nil depth or the switch off =
-- every plant (math.huge).
function GameMath.openSteps(cfg: any, band: number, depth: number?): number
	local U = cfg.ZoneUnlock
	if not (U and U.Enabled) or typeof(depth) ~= "number" or depth ~= depth then
		return math.huge
	end
	local n = GameMath.zonePlantCount(cfg, band)
	if n <= 1 then
		return math.huge
	end
	local start = math.clamp(math.ceil(n * (U.OpenAtStart or 1) - 1e-9), 1, n)
	local share = math.clamp(depth / math.max(1e-6, U.AllOpenAt or 1), 0, 1)
	local open = start + math.floor((n - start) * share + 1e-9)
	return math.clamp(open, 1, n) - 1
end

-- `beginner` (2026-11-18) = an extra multiplier on each rarity step (GameMath.beginnerStep), nil = 1.
-- Config.Rolls.StepOdds multiplies each plant's Odds by its rarity step (2026-11-18).
-- `depth` (2026-11-19) = how far into the zone the seed landed (0..1): plants above
-- GameMath.openSteps are left out. nil = every plant (packs, shown odds).
function GameMath.rollPool(cfg: any, band: number, luck: number, boost: number?, beginner: number?, depth: number?): ({ any }, number)
	local pool = {}
	local total = 0
	if not GameMath.bandRollable(cfg, band) then
		return pool, total
	end
	local lowest = math.huge
	for _, c in cfg.Critters do
		if c.Band == band then
			lowest = math.min(lowest, GameMath.rarityIndex(cfg, c.Rarity))
		end
	end
	local step = GameMath.luckStep(cfg, luck, boost)
	if typeof(beginner) == "number" and beginner == beginner and beginner > 1 then
		step *= beginner
	end
	local stepOdds = (cfg.Rolls and cfg.Rolls.StepOdds) or {}
	local openTop = GameMath.openSteps(cfg, band, depth)
	for _, c in cfg.Critters do
		local steps = if c.Band == band then GameMath.rarityIndex(cfg, c.Rarity) - lowest else 0
		if c.Band == band and c.Odds > 0 and steps <= openTop then
			local w = c.Odds * step ^ steps * (stepOdds[steps] or 1)
			total += w
			table.insert(pool, { def = c, weight = w, step = steps })
		end
	end
	return pool, total
end

-- The zone a roll really uses: never a locked zone (falls back to the nearest
-- open zone below it that has plants), never below zone 1.
function GameMath.rollBand(cfg: any, band: number): number
	local highest = 1
	for _, c in cfg.Critters do
		highest = math.max(highest, c.Band)
	end
	local b = if band and band == band then band else 1
	b = math.clamp(math.floor(b), 1, highest)
	local function hasPlants(z: number): boolean
		for _, c in cfg.Critters do
			if c.Band == z and c.Odds > 0 then
				return true
			end
		end
		return false
	end
	while b > 1 and not (GameMath.bandRollable(cfg, b) and hasPlants(b)) do
		b -= 1
	end
	return b
end

-- S17: how many rarity steps a plant is above the commonest plant of its zone
-- (0 = the zone's commonest, 6 = its rarest).
function GameMath.rarityStep(cfg: any, def: any): number
	local lowest = math.huge
	for _, c in cfg.Critters do
		if c.Band == def.Band then
			lowest = math.min(lowest, GameMath.rarityIndex(cfg, c.Rarity))
		end
	end
	if lowest == math.huge then
		return 0
	end
	return math.max(0, GameMath.rarityIndex(cfg, def.Rarity) - lowest)
end

-- 2026-11-18 more plants: zones have 7 to 15 plants now, so the looks that go by "how rare is
-- it in its zone" (size, aura, pedestal, reveal size, server announce) use the TIER step:
-- the rarity step stretched onto 0..Config.PlantTiers.Top (14). In a 15-plant zone it IS the
-- rarity step; in a 7-plant zone steps 0..6 become 0, 2, 5, 7, 9, 12, 14, so zones 1-2 look
-- exactly as before. Odds still use the plain rarity step (GameMath.rollPool).
function GameMath.tierStep(cfg: any, def: any): number
	local step = GameMath.rarityStep(cfg, def)
	local top = (cfg.PlantTiers and cfg.PlantTiers.Top) or 6
	local n = if def.Band then GameMath.zonePlantCount(cfg, def.Band) else 0
	if n <= 1 then
		return 0
	end
	return math.clamp(math.floor(step * top / (n - 1) + 0.5), 0, top)
end

----------------------------------------------------------------------
-- S17: zone discovery and completion
----------------------------------------------------------------------
-- Every zone from 1 up to (and including) `band`: { [band] = true }.
function GameMath.zonesUpTo(cfg: any, band: number): { [number]: boolean }
	local zones = {}
	for b = 1, math.clamp(math.floor(band), 1, #cfg.Bands) do
		zones[b] = true
	end
	return zones
end

-- The commonest plant of a zone (its first in Config.Critters order), or nil.
function GameMath.commonestPlant(cfg: any, band: number): any
	local best, bestIndex = nil, math.huge
	for _, c in cfg.Critters do
		if c.Band == band then
			local i = GameMath.rarityIndex(cfg, c.Rarity)
			if i < bestIndex then
				best, bestIndex = c, i
			end
		end
	end
	return best
end

-- Cash for discovering a zone (Config.Discovery).
function GameMath.discoveryReward(cfg: any, band: number): number
	local c = GameMath.commonestPlant(cfg, band)
	local D = cfg.Discovery or {}
	return if c then math.floor(c.Income * (D.RewardSeconds or 0)) else 0
end

-- S23: how many plants a zone has (7 for every zone today).
function GameMath.zonePlantCount(cfg: any, band: number): number
	local n = 0
	for _, c in cfg.Critters do
		if c.Band == band then
			n += 1
		end
	end
	return n
end

-- S23: found, total for one zone ("5/7" on its Index tab).
function GameMath.zoneProgress(cfg: any, band: number, discovered: { [string]: boolean }?): (number, number)
	local found, total = 0, 0
	for _, c in cfg.Critters do
		if c.Band == band then
			total += 1
			if discovered and discovered[c.Id] then
				found += 1
			end
		end
	end
	return found, total
end

-- The zones whose plants are ALL found in the Index: { band, band, ... } in order.
function GameMath.completedZones(cfg: any, discovered: { [string]: boolean }?): { number }
	local total: { [number]: number } = {}
	local found: { [number]: number } = {}
	for _, c in cfg.Critters do
		if cfg.Bands[c.Band] and GameMath.bandRollable(cfg, c.Band) then
			total[c.Band] = (total[c.Band] or 0) + 1
			if discovered and discovered[c.Id] then
				found[c.Band] = (found[c.Band] or 0) + 1
			end
		end
	end
	local done = {}
	for band = 1, #cfg.Bands do
		if (total[band] or 0) > 0 and found[band] == total[band] then
			table.insert(done, band)
		end
	end
	return done
end

-- The garden income multiplier from completed zones (1 = none; +5% each by default).
function GameMath.completionMultiplier(cfg: any, discovered: { [string]: boolean }?): number
	local bonus = (cfg.ZoneCompletion or {}).IncomeBonus or 0
	return 1 + bonus * #GameMath.completedZones(cfg, discovered)
end

-- 2026-11-18 playtest (the same plant 5 times in a row): how much a plant's chance is
-- multiplied by on this roll, given the streak so far. recent = { id = the plant id the
-- player got last, count = how many times in a row } (nil = no streak). Config.Rolls.NoRepeat.
function GameMath.repeatWeight(cfg: any, plantId: string, recent: any?): number
	local N = cfg.Rolls and cfg.Rolls.NoRepeat
	if not (N and N.Enabled) or typeof(recent) ~= "table" or recent.id ~= plantId then
		return 1
	end
	local count = if typeof(recent.count) == "number" then math.floor(recent.count) else 0
	if count < 1 then
		return 1
	end
	if N.MaxInARow and count >= N.MaxInARow then
		return 0
	end
	local list = N.Weight or {}
	local w = list[math.min(count, #list)]
	return if typeof(w) == "number" then math.clamp(w, 0, 1) else 1
end

-- The streak after getting `plantId`: { id, count } (count goes up for the same plant, else 1).
function GameMath.nextStreak(recent: any?, plantId: string): { id: string, count: number }
	if typeof(recent) == "table" and recent.id == plantId and typeof(recent.count) == "number" then
		return { id = plantId, count = math.floor(recent.count) + 1 }
	end
	return { id = plantId, count = 1 }
end

-- Roll a plant for the zone a seed stopped in. luck: from GameMath.rollLuck. rng() returns 0..1.
-- Returns the plant definition, the mutation definition (or nil), and the
-- "1 in X" odds of that plant with this luck.
-- S9: boost = paid/server luck on top (see luckStep; nil = none).
-- 2026-11-18: `shots` = this throw's number for the player (1 = their first throw ever),
-- for Beginner Luck and the Starter Throws floor. nil (Extra seed, packs, tests) = neither.
-- The "1 in X" returned is always the plant's real odds in the pool it was rolled from.
-- 2026-11-18: `recent` = the player's streak ({ id, count }, GameMath.nextStreak), for
-- Config.Rolls.NoRepeat. The "1 in X" stays the plant's normal odds (what the shop shows).
function GameMath.rollCritter(
	cfg: any,
	band: number,
	luck: number,
	rng: () -> number,
	boost: number?,
	shots: number?,
	recent: any?,
	depth: number?
): (any, any, number)
	local asked = band
	band = GameMath.rollBand(cfg, band)
	-- 2026-11-19: `depth` = how far into its zone the seed landed (Config.ZoneUnlock); a roll
	-- moved to another zone (rollBand) uses that whole zone
	local pool, total = GameMath.rollPool(cfg, band, luck, boost, GameMath.beginnerStep(cfg, shots), if band == asked then depth else nil)
	assert(total > 0, "Config.Critters has no plant for band " .. band)
	local floor = GameMath.starterThrow(cfg, shots)
	local minStep = if floor and typeof(floor.MinStep) == "number" then floor.MinStep else 0
	-- never ask for more than the zone has
	local topStep = 0
	for _, entry in pool do
		topStep = math.max(topStep, entry.step)
	end
	minStep = math.min(minStep, topStep)
	-- 2026-11-18 playtest: the plant you just got is less likely next time, and after
	-- Config.Rolls.NoRepeat.MaxInARow in a row it can't come again (GameMath.repeatWeight)
	local weights = {}
	local allowed = 0
	for i, entry in pool do
		local w = if entry.step >= minStep then entry.weight * GameMath.repeatWeight(cfg, entry.def.Id, recent) else 0
		weights[i] = w
		allowed += w
	end
	if allowed <= 0 then
		-- the only plant left was blocked: roll as if there were no streak
		for i, entry in pool do
			weights[i] = if entry.step >= minStep then entry.weight else 0
			allowed += weights[i]
		end
	end
	local pick = rng() * allowed
	local chosen = pool[#pool] -- (rounding can leave a sliver: the last plant, as before)
	for i, entry in pool do
		if weights[i] > 0 then
			chosen = entry -- (rounding: the last allowed plant)
			pick -= weights[i]
			if pick < 0 then
				break
			end
		end
	end
	local mutation = GameMath.rollMutation(cfg, rng)
	local want = if floor and floor.Mutation then GameMath.mutation(cfg, floor.Mutation) else nil
	if want and not want.Weather and (not mutation or (mutation.Multiplier or 1) < (want.Multiplier or 1)) then
		mutation = want
	end
	return chosen.def, mutation, math.max(1, math.floor(total / chosen.weight + 0.5))
end

----------------------------------------------------------------------
-- S2: the growth reveal's timeline (Config.Growth), in seconds after the seed stops.
-- The server uses walkEnd to know when the plant reaches the garden; phones use
-- the rest to draw the reveal.
----------------------------------------------------------------------
-- S10 feel fix: `drama` (0 = ordinary ... 4 = insane luck, see GameMath.drama) stretches
-- the reveal: a longer build-up before it sprouts, the name filling in letter by
-- letter, and a longer moment to enjoy the result. Config.Growth.Drama holds the seconds.
function GameMath.growthTimes(cfg: any, drama: number?): { sprout: number, bud: number, full: number, wake: number, name: number, card: number, walk: number, walkEnd: number }
	local G = cfg.Growth
	local levels = G.Drama or {}
	local d = levels[math.clamp(math.floor(drama or 0), 0, #levels)] or { Build = 0, Name = 0, Hold = G.CardHoldSeconds }
	local sprout = G.PauseSeconds + (d.Build or 0)
	local full = sprout + G.StageSeconds * 2
	local wake = full + G.StageSeconds
	local name = wake + G.WakeSeconds -- the blank name appears and fills in
	local card = name + (d.Name or 0) -- the payoff: full name, colour flash, burst
	local walk = card + (d.Hold or G.CardHoldSeconds)
	return {
		sprout = sprout, -- stage 1 pops up
		bud = sprout + G.StageSeconds, -- stage 2
		full = full, -- stage 3 (eyes shut)
		wake = wake, -- eyes open, the little jump
		name = name, -- the name starts filling in
		card = card, -- the payoff moment (name complete)
		walk = walk, -- roots out, it walks off
		walkEnd = walk + G.WalkSeconds, -- the camera snaps back; the plant is in your hands
	}
end

-- S10 feel fix: how dramatic a result's reveal is (0 = ordinary ... 4). The luck
-- label tier of the whole result's odds, raised for the top plants.
-- S17: step = how many rarity steps the plant is above its zone's commonest
-- (GameMath.rarityStep). The lift is the smaller of DramaRarity[rarity] and
-- DramaStep[step], so a zone's commonest plant never gets a big reveal just
-- because it is, say, Divine. nil step = the old rule (rarity only).
function GameMath.drama(cfg: any, luckTier: number, rarity: string?, step: number?): number
	-- S21: luck labels map to reveal levels through Config.Growth.DramaFromLuck (only a
	-- Secret plant's SECRET!! label reaches the top level, 5)
	local fromLuck = cfg.Growth.DramaFromLuck
	local d = if fromLuck and luckTier and fromLuck[luckTier] then fromLuck[luckTier] else (luckTier or 0)
	local bump = cfg.Growth.DramaRarity and rarity and cfg.Growth.DramaRarity[rarity]
	if bump and step ~= nil and cfg.Growth.DramaStep then
		bump = math.min(bump, cfg.Growth.DramaStep[step] or 0)
	end
	if bump then
		d = math.max(d, bump)
	end
	local levels = cfg.Growth.Drama or {}
	return math.clamp(d, 0, #levels)
end

----------------------------------------------------------------------
-- M4: Crank Power, levels and training
----------------------------------------------------------------------
-- Crank Power at a level (level 1 = the starting Crank Power)
-- S17: each level adds Config.Crank.PowerPerLevel, until the level reaches a
-- Config.Crank.PowerSteps entry's FromLevel; from there each level adds its PerLevel.
function GameMath.powerPerLevel(cfg: any, level: number): number
	local per = cfg.Crank.PowerPerLevel
	for _, step in cfg.Crank.PowerSteps or {} do
		if level >= step.FromLevel then
			per = step.PerLevel
		end
	end
	return per
end

function GameMath.crankPower(cfg: any, level: number): number
	local C = cfg.Crank
	local l = math.max(1, math.floor(level))
	local power = C.StartPower
	local from, per = 2, C.PowerPerLevel -- levels from..l add `per` each
	for _, step in C.PowerSteps or {} do
		if l < step.FromLevel then
			break
		end
		power += math.max(0, step.FromLevel - from) * per
		from, per = step.FromLevel, step.PerLevel
	end
	return power + math.max(0, l - from + 1) * per
end

-- S17: the lowest level whose Throw Power is at least `power` (the inverse of crankPower)
function GameMath.levelForPower(cfg: any, power: number): number
	local lo, hi = 1, cfg.Crank.MaxLevel
	if GameMath.crankPower(cfg, hi) < power then
		return hi
	end
	while lo < hi do
		local mid = (lo + hi) // 2
		if GameMath.crankPower(cfg, mid) >= power then
			hi = mid
		else
			lo = mid + 1
		end
	end
	return lo
end

-- XP needed to go from `level` to the next one
-- S17: + XpQuad x n^2 (a gentle curve that keeps late levels coming; see Config.Crank)
function GameMath.xpToNext(cfg: any, level: number): number
	local C = cfg.Crank
	local n = math.max(1, level) - 1
	local xp = C.XpBase * C.XpGrowth ^ n + (C.XpPerLevel or 0) * n + (C.XpQuad or 0) * n * n
	-- S22: early levels need more XP (Config.Crank.XpEarly), fading out by FadeLevel
	local E = C.XpEarly
	if E and E.Extra and E.FadeLevel and E.FadeLevel > 0 then
		xp *= 1 + E.Extra * math.max(0, 1 - n / E.FadeLevel) ^ (E.Curve or 1)
	end
	return math.max(1, math.floor(xp + 0.5))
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
-- M4: seeds (were balls) and stations
----------------------------------------------------------------------
-- The "next" seed: the one after the best seed you own (nil = you own the last one).
-- owned: { [number]: boolean }
function GameMath.nextBall(cfg: any, owned: { [number]: boolean }): number?
	local best = 1
	for i in owned do
		if owned[i] and i > best then
			best = i
		end
	end
	if cfg.Seeds[best + 1] then
		return best + 1
	end
	return nil
end

-- "1,3,4" -> { [1] = true, [3] = true, [4] = true } (seed 1 is always owned)
function GameMath.parseOwned(text: string?): { [number]: boolean }
	local owned: { [number]: boolean } = { [1] = true }
	for n in string.gmatch(text or "", "%d+") do
		owned[tonumber(n) :: number] = true
	end
	return owned
end

----------------------------------------------------------------------
-- S5: seed stands and Seed Shop odds
----------------------------------------------------------------------
-- Where seed n's stand stands: X (sideways) and Z (negative = back from the
-- valley edge), studs from the middle of the valley edge. Config.SeedStands.
function GameMath.seedStandOffset(cfg: any, index: number): (number, number)
	local S = cfg.SeedStands
	return S.FirstX + (index - 1) * S.Spacing, S.Z
end

-- The odds a seed gives in a zone: the same weights the server's roll uses
-- (GameMath.rollPool), so the shop never shows different odds from the real roll.
--   zoneLuck: the LUCK where the seed stops (1 = start of a zone, Config.Flight.LuckEnd = its end)
--   perfect:  a Perfect throw
-- Returns {
--   band     = the zone the roll really uses (a locked zone falls back, GameMath.rollBand),
--   luck     = the luck of that roll,
--   plants   = { { id, name, rarity, chance (0..1), oneIn } }, commonest rarity first,
--   rarities = { { rarity, chance } } for each rarity that zone has, commonest first,
-- }
function GameMath.seedOdds(cfg: any, seedIndex: number, band: number, zoneLuck: number?, perfect: boolean?, boost: number?): any
	local luck = GameMath.rollLuck(cfg, seedIndex, perfect == true, zoneLuck or 1)
	return GameMath.rollOdds(cfg, band, luck, boost)
end

-- S9: the same odds table for any luck (+ paid boost). Used for the odds shown on
-- paid random items: GameMath.packOdds and GameMath.luckyThrowOdds.
function GameMath.rollOdds(cfg: any, band: number, luck: number, boost: number?): any
	local used = GameMath.rollBand(cfg, band)
	local pool, total = GameMath.rollPool(cfg, used, luck, boost)
	local plants = {}
	local byRarity: { [string]: number } = {}
	local order = {}
	for _, entry in pool do
		local chance = if total > 0 then entry.weight / total else 0
		local def = entry.def
		table.insert(plants, {
			id = def.Id,
			name = def.Name,
			rarity = def.Rarity,
			chance = chance,
			oneIn = if chance > 0 then math.max(1, math.floor(1 / chance + 0.5)) else math.huge,
		})
		if byRarity[def.Rarity] == nil then
			byRarity[def.Rarity] = 0
			table.insert(order, def.Rarity)
		end
		byRarity[def.Rarity] += chance
	end
	table.sort(plants, function(a, b)
		local ra, rb = GameMath.rarityIndex(cfg, a.rarity), GameMath.rarityIndex(cfg, b.rarity)
		if ra ~= rb then
			return ra < rb
		end
		return a.chance > b.chance
	end)
	table.sort(order, function(a, b)
		return GameMath.rarityIndex(cfg, a) < GameMath.rarityIndex(cfg, b)
	end)
	local rarities = {}
	for _, r in order do
		table.insert(rarities, { rarity = r, chance = byRarity[r] })
	end
	return { band = used, luck = luck, boost = boost or 1, plants = plants, rarities = rarities }
end

----------------------------------------------------------------------
-- S9: gamepasses and dev products (Config.Monetization)
----------------------------------------------------------------------
-- The pass or product entry for a Key ("DoubleMoney", "LuckyThrow"), or nil
function GameMath.pass(cfg: any, key: string?): any
	for _, p in cfg.Monetization.Passes do
		if p.Key == key then
			return p
		end
	end
	return nil
end

function GameMath.product(cfg: any, key: string?): any
	for _, p in cfg.Monetization.Products do
		if p.Key == key then
			return p
		end
	end
	return nil
end

-- The product entry whose Roblox Id is `id` (ProcessReceipt), or nil. Id 0 never matches.
function GameMath.productById(cfg: any, id: number): any
	if typeof(id) ~= "number" or id == 0 then
		return nil
	end
	for _, p in cfg.Monetization.Products do
		if p.Id == id then
			return p
		end
	end
	return nil
end

-- The furthest zone a player has reached (from profile.BandsCleared); 1 if none
function GameMath.furthestBand(bandsCleared: { [string]: boolean }?): number
	local best = 1
	for k, v in bandsCleared or {} do
		local n = tonumber(k)
		if v and n and n > best then
			best = n
		end
	end
	return best
end

-- Odds shown on the Seed Pack button: one plant from `band` (the buyer's furthest
-- zone) at Config.Monetization.PackLuck. Same table as seedOdds.
function GameMath.packOdds(cfg: any, band: number): any
	return GameMath.rollOdds(cfg, band, cfg.Monetization.PackLuck, 1)
end

-- Odds shown on the 100x Luck Throw button for a throw with this seed that stops at the
-- start of `band` (zone LUCK 1x, no Perfect: the least it does). Same table as seedOdds.
function GameMath.luckyThrowOdds(cfg: any, seedIndex: number, band: number): any
	return GameMath.seedOdds(cfg, seedIndex, band, 1, false, cfg.Monetization.LuckyThrowLuck)
end

function GameMath.nextStation(cfg: any, stationIndex: number): number?
	if cfg.CrankStations[stationIndex + 1] then
		return stationIndex + 1
	end
	return nil
end

----------------------------------------------------------------------
-- S8: Index
----------------------------------------------------------------------
-- The plants the Index shows, in Config order (zone by zone, Common first).
-- Zones not in the valley yet (Sky Garden) are left out unless Config.Index.CountLockedZones.
function GameMath.indexList(cfg: any): { any }
	local all = (cfg.Index or {}).CountLockedZones == true
	local list = {}
	for _, c in cfg.Critters do
		if all or (cfg.Bands[c.Band] ~= nil and GameMath.bandRollable(cfg, c.Band)) then
			table.insert(list, c)
		end
	end
	return list
end

-- found, total for "Found: 12/42". discovered = profile.Discovered ({ [plantId] = true })
function GameMath.indexCount(cfg: any, discovered: { [string]: boolean }?): (number, number)
	local list = GameMath.indexList(cfg)
	local found = 0
	for _, c in list do
		if discovered and discovered[c.Id] then
			found += 1
		end
	end
	return found, #list
end

-- "Selim grew a DIVINE Dawn Duchess!" (with "(Gold + Shocked)" after it when mutated)
function GameMath.announceText(cfg: any, playerName: string, def: any, mutationId: string?, weatherId: string?): string
	-- S10: never say the rarity word; the plant's name (and mutations) carry it
	local article = if string.find(string.upper(def.Name), "^[AEIOU]") then "an" else "a"
	local text = playerName .. " grew " .. article .. " " .. def.Name .. "!"
	local muts = {}
	for _, id in { mutationId, weatherId } do
		local name = GameMath.mutationName(cfg, id)
		if name ~= "" then
			table.insert(muts, name)
		end
	end
	if #muts > 0 then
		text ..= " (" .. table.concat(muts, " + ") .. ")"
	end
	return text
end

-- S21: how big a plant is drawn: its Size, x Config.PlantSize.StepScale for its place in
-- its zone (rarer = much bigger), x its mutation's Scale (Big, Rainbow, Gold), x extra
-- (Config.PlantSize.Garden in gardens). Old critters (not plants) skip the step scale.
-- 2026-11-18: how many times bigger a plant's mutations make it: the bigger Scale of the
-- two, x Config.PlantSize.MutationStack when it has both. 1 = no mutation.
function GameMath.mutationScale(cfg: any, mutation: any?, weather: any?): number
	local a = if mutation and typeof(mutation.Scale) == "number" then mutation.Scale else 1
	local b = if weather and typeof(weather.Scale) == "number" then weather.Scale else 1
	local s = math.max(1, a, b)
	if a > 1 and b > 1 then
		s *= (cfg.PlantSize and cfg.PlantSize.MutationStack) or 1
	end
	return s
end

-- 2026-11-18: the plant's size is worked out without mutations first (SoftCap applies
-- there), THEN the mutations multiply it, so a mutated plant is always its full
-- Scale times bigger. Past Config.PlantSize.HugeCap it grows slower. weather = the
-- weather mutation (optional).
function GameMath.plantScale(cfg: any, def: any, mutation: any?, extra: number?, weather: any?): number
	local s = (def.Size or 1) * (extra or 1)
	local P = cfg.PlantSize
	if P and P.StepScale and def.Shape == "Plant" and def.Band then
		s *= P.StepScale[GameMath.tierStep(cfg, def)] or 1
	end
	-- S21: above SoftCap a plant only grows a little more (a top plant was taller than the trees)
	if P and P.SoftCap and s > P.SoftCap then
		s = P.SoftCap + (s - P.SoftCap) * (P.OverCap or 0.35)
	end
	s *= GameMath.mutationScale(cfg, mutation, weather)
	if P and P.HugeCap and s > P.HugeCap then
		s = P.HugeCap + (s - P.HugeCap) * (P.OverCap or 0.35)
	end
	return s
end

-- 2026-11-18: HUGE MUTANTS. How big a mutated plant is drawn during its pump-up, as a
-- share of its full mutated size: 1/k before it starts (its normal, unmutated size), then
-- Config.HugeReveal.Beats inflating beats, a settle bounce, and exactly 1 after.
-- k = mutated size / normal size (>= 1); since = seconds since the first beat started.
-- Also returns which beat is playing (0 = not started, Beats + 1 = settling or done).
function GameMath.hugePump(cfg: any, k: number, since: number): (number, number)
	local H = cfg.HugeReveal
	if not (H and H.Enabled) or not (k > 1.0001) then
		return 1, 0
	end
	if since ~= since or since <= 0 then
		return 1 / k, 0
	end
	local n = math.max(1, math.floor(H.Beats or 1))
	local B = math.max(1e-3, H.BeatSeconds or 0.2)
	local over = math.log(math.max(1, H.BeatOvershoot or 1)) / math.log(k) -- the overshoot, in shares of the growth
	local e -- share of the growth reached (0 = normal size, 1 = full mutated size)
	local beat
	if since < n * B then
		local i = math.floor(since / B)
		local u = (since - i * B) / B
		local from, to = i / n, (i + 1) / n
		beat = i + 1
		if u < 0.6 then
			local q = 1 - (1 - u / 0.6) ^ 3 -- fast swell, easing out
			e = from + (to + over - from) * q
		elseif i == n - 1 then
			e = to + over -- the last beat holds its swell into the settle
		else
			local q = (u - 0.6) / 0.4
			q = q * q * (3 - 2 * q)
			e = to + over * (1 - q) -- a little sag back before the next beat
		end
	else
		beat = n + 1
		local settle = math.max(1e-3, H.SettleSeconds or 0.3)
		local sp = (since - n * B) / settle
		if sp < 1 then
			e = 1 + over * math.cos(sp * math.pi * 1.5) * (1 - sp) -- one soft bounce
		else
			e = 1
		end
	end
	return k ^ (e - 1), beat
end

-- S21: a zone's name with its emoji ("🌻 Sunflower Fields"); upper = "🌻 SUNFLOWER FIELDS"
-- 2026-11-19 money fix: the zone a plant comes from, as words and a colour ("🌶 Ember Valley",
-- the zone's Label colour; white if it has none). "" for an old critter without a zone.
function GameMath.zoneTag(cfg: any, def: any): (string, Color3?)
	local band = def and def.Band
	local b = band and cfg.Bands[band]
	if not b then
		return "", nil
	end
	return GameMath.zoneTitle(cfg, band), b.Label
end

function GameMath.zoneTitle(cfg: any, band: number, upper: boolean?): string
	local b = cfg.Bands[band]
	if not b then
		return ""
	end
	local name = if upper then string.upper(b.Name) else b.Name
	return if b.Emoji and b.Emoji ~= "" then b.Emoji .. " " .. name else name
end

----------------------------------------------------------------------
-- S8: Quests (Config.Quests)
----------------------------------------------------------------------
local COUNT_KINDS = { Throw = true, Grow = true, GrowRarity = true, Plant = true, Sell = true }

-- 1500 -> "1.5K", 2000000 -> "2M" (same style as Format.short, kept here so GameMath needs nothing else)
local function Format_short(n: number): string
	local units = { "", "K", "M", "B", "T", "Qa" }
	local i = 1
	while n >= 1000 and i < #units do
		n /= 1000
		i += 1
	end
	local text = if n >= 100 or n == math.floor(n) then tostring(math.floor(n)) else string.format("%.1f", math.floor(n * 10) / 10)
	text = string.gsub(text, "%.0$", "")
	return text .. units[i]
end

-- True for quests that count things done after the quest starts.
function GameMath.questCounts(kind: string): boolean
	return COUNT_KINDS[kind] == true
end

-- The quest at a step (1, 2, 3, ...). Steps past the list come from Repeat,
-- with bigger goals each time round. Returns a table:
-- { Step, Kind, Goal, Rarity, Target, Text (template), Reward (nil on repeats), Repeat }
function GameMath.questAt(cfg: any, step: number): any
	local Q = cfg.Quests
	local s = math.max(1, math.floor(step))
	local fixed = Q.List[s]
	if fixed then
		local goal = fixed.Goal
		if fixed.Kind == "CompleteZone" then
			goal = GameMath.zonePlantCount(cfg, fixed.Band or 1) -- S23: every plant of that zone
		end
		return {
			Step = s, Kind = fixed.Kind, Goal = goal, Rarity = fixed.Rarity, Band = fixed.Band,
			Target = fixed.Target or "", Text = fixed.Text, Reward = fixed.Reward,
			RewardSeconds = fixed.RewardSeconds, Repeat = false,
		}
	end
	local n = #Q.Repeat
	local k = s - #Q.List - 1 -- 0, 1, 2, ...
	local r = Q.Repeat[k % n + 1]
	local round = k // n
	local goal = r.Goal + (r.GoalStep or 0) * round
	if r.MaxGoal then
		goal = math.min(goal, r.MaxGoal) -- S23: e.g. Perfect streaks stop growing at some point
	end
	return {
		Step = s, Kind = r.Kind, Goal = goal, Rarity = r.Rarity,
		Target = "", Text = r.Text, Reward = nil, Repeat = true,
	}
end

-- The quest's words with {goal}, {zone}, {seed}, {trainer} and {rarity} filled in.
function GameMath.questText(cfg: any, q: any): string
	local goal = q.Goal
	local goalText = if q.Kind == "Income" or goal >= 10000 then Format_short(goal) else tostring(goal)
	local zone = cfg.Bands[q.Band or goal] -- S23: CompleteZone names its zone with Band
	local seed = cfg.Seeds[goal]
	local trainer = cfg.CrankStations[goal]
	local fills = {
		goal = goalText,
		zone = if zone then zone.Name else "",
		seed = if seed then seed.Name else "",
		trainer = if trainer then trainer.Name else "",
		rarity = GameMath.rarityName(cfg, q.Rarity or ""),
	}
	return (string.gsub(q.Text, "{(%a+)}", function(key)
		return fills[key]
	end))
end

-- Reward money: fixed quests pay their Reward; repeat quests pay
-- RewardSeconds of the garden's income per second (at least MinReward).
function GameMath.questReward(cfg: any, q: any, incomePerSecond: number): number
	if q.Reward then
		return q.Reward
	end
	local Q = cfg.Quests
	-- S23: late fixed quests pay RewardSeconds of income, so they keep up with the economy
	return math.max(Q.MinReward, math.floor(math.max(0, incomePerSecond) * (q.RewardSeconds or Q.RewardSeconds)))
end

-- How far along a "true or not yet" quest is (Zone, Seed, Trainer, Power, Find,
-- Boxes, Income, Distance), from the save. income = the garden's $/s.
function GameMath.questValue(cfg: any, q: any, profile: any, income: number): number
	local kind = q.Kind
	if kind == "Zone" then
		local best = 0
		for key, on in profile.BandsCleared or {} do
			local band = tonumber(key)
			if on and band and band > best then
				best = band
			end
		end
		return best
	elseif kind == "Seed" then
		local best = 1
		for key, on in profile.Balls or {} do
			local i = tonumber(key)
			if on and i and i > best then
				best = i
			end
		end
		return best
	elseif kind == "Trainer" then
		return profile.Station or 1
	elseif kind == "Power" then
		return GameMath.crankPower(cfg, profile.CrankLevel or 1)
	elseif kind == "Find" then
		return (GameMath.indexCount(cfg, profile.Discovered))
	elseif kind == "Boxes" then
		return GameMath.gardenSlots(cfg, profile.PenSlots or cfg.Pen.StartSlots, profile.PenBonus)
	elseif kind == "Income" then
		return income
	elseif kind == "Distance" then
		return math.floor(profile.BestThrow or 0)
	elseif kind == "Discover" then -- S23: the furthest zone you've discovered
		local best = 1
		for key, on in profile.DiscoveredZones or {} do
			local band = tonumber(key)
			if on and band and band > best then
				best = band
			end
		end
		return best
	elseif kind == "CompleteZone" then -- S23: plants of zone q.Band found for the Index
		local found = 0
		for _, c in cfg.Critters do
			if c.Band == q.Band and profile.Discovered and profile.Discovered[c.Id] then
				found += 1
			end
		end
		return found
	elseif kind == "Zones" then -- S23: zones whose plants are all found
		return #GameMath.completedZones(cfg, profile.Discovered)
	elseif kind == "Perfect" then -- S23: Perfect throws in a row right now
		return profile.PerfectStreak or 0
	end
	return 0
end

-- How much a game event moves a count quest. event = "Throw", "Grow", "Plant", "Sell";
-- data.rarity for "Grow".
function GameMath.questStep(cfg: any, q: any, event: string, data: any?): number
	local kind = q.Kind
	if kind == "GrowRarity" then
		if event ~= "Grow" or not data or not data.rarity then
			return 0
		end
		return if GameMath.rarityIndex(cfg, data.rarity) >= GameMath.rarityIndex(cfg, q.Rarity or "Common") then 1 else 0
	end
	return if kind == event then 1 else 0
end

----------------------------------------------------------------------
-- 2026-11-19: admins, the owner sign and gifts (Config.Admin)
----------------------------------------------------------------------
-- Is this player the game's owner? creatorType "User" or "Group"; groupRank = the
-- player's rank in the owning group (255 = its owner).
function GameMath.isOwner(cfg: any, userId: number, creatorType: string, creatorId: number, groupRank: number?): boolean
	local A = cfg.Admin
	if not (A and A.Enabled and A.GameOwner) or creatorId <= 0 then
		return false
	end
	if creatorType == "User" then
		return userId == creatorId
	elseif creatorType == "Group" then
		return (groupRank or 0) >= 255
	end
	return false
end

-- Admin = the owner, anyone in Config.Admin.UserIds, or (Studio only) every test player.
function GameMath.isAdmin(cfg: any, userId: number, owner: boolean, isStudio: boolean): boolean
	local A = cfg.Admin
	if not (A and A.Enabled) then
		return false
	end
	if owner or (isStudio and A.StudioAdmin) then
		return true
	end
	for _, id in A.UserIds or {} do
		if id == userId then
			return true
		end
	end
	return false
end

-- Checks a gift request. Returns the plant, its mutation and weather mutation
-- (nil = none), or nil and why not. Only plants that can grow (not old saved ones);
-- `mutation` must be a normal mutation and `weather` a weather one.
function GameMath.giftPlant(cfg: any, speciesId: any, mutationId: any, weatherId: any): (any, any, any, string?)
	if typeof(speciesId) ~= "string" then
		return nil, nil, nil, "no plant"
	end
	local def = nil
	for _, c in cfg.Critters do
		if c.Id == speciesId then
			def = c
		end
	end
	if not def then
		return nil, nil, nil, "unknown plant"
	end
	local m, w = nil, nil
	if typeof(mutationId) == "string" and mutationId ~= "" then
		m = GameMath.mutation(cfg, mutationId)
		if not m or m.Weather then
			return nil, nil, nil, "unknown mutation"
		end
	end
	if typeof(weatherId) == "string" and weatherId ~= "" then
		w = GameMath.mutation(cfg, weatherId)
		if not w or not w.Weather then
			return nil, nil, nil, "unknown weather mutation"
		end
	end
	return def, m, w, nil
end

-- How many plants one gift press sends (1 .. Config.Admin.GiftMax, whole numbers)
function GameMath.giftCount(cfg: any, n: any): number
	local most = (cfg.Admin and cfg.Admin.GiftMax) or 1
	if typeof(n) ~= "number" or n ~= n then
		return 1
	end
	return math.clamp(math.floor(n), 1, most)
end

----------------------------------------------------------------------
-- 2026-11-19: which saved luck throw the next throw uses. The free Favorite
-- 25x first (the popup promised "your next throw"), then 500x, then 100x.
-- Returns "Favorite" / "Mega" / "Lucky" / nil and that LUCK (0 = none).
----------------------------------------------------------------------
function GameMath.nextLuckThrow(cfg: any, favorite: number?, mega: number?, lucky: number?): (string?, number)
	local M = cfg.Monetization
	if (favorite or 0) > 0 and cfg.Favorite then
		return "Favorite", cfg.Favorite.Luck
	elseif (mega or 0) > 0 then
		return "Mega", M.MegaLuck
	elseif (lucky or 0) > 0 then
		return "Lucky", M.LuckyThrowLuck
	end
	return nil, 0
end

-- 2026-11-19: is the favorite popup due? played = seconds played this session,
-- lastShown = `played` when it last showed (nil = not yet). Never once claimed.
function GameMath.favoriteDue(cfg: any, played: number, claimed: boolean, lastShown: number?, isStudio: boolean): boolean
	local F = cfg.Favorite
	if not (F and F.Enabled) or claimed then
		return false
	end
	local first = F.ShowAfterMinutes * 60
	if isStudio and (F.StudioShowAfterSeconds or 0) > 0 then
		first = F.StudioShowAfterSeconds
	end
	if lastShown == nil then
		return played >= first
	end
	return played - lastShown >= F.RemindMinutes * 60
end

-- 2026-11-19: training stops for being away? (Config.Training.AfkMinutes, 0 = never)
function GameMath.trainingAfkStop(cfg: any, awaySeconds: number): boolean
	local minutes = cfg.Training.AfkMinutes or 0
	return minutes > 0 and awaySeconds > minutes * 60
end

-- 2026-11-19: Roblox has counted this trainer idle long enough: move them to a fresh
-- server before Roblox's 20 minute kick (Config.Training.RejoinIdleMinutes).
function GameMath.afkRejoinDue(cfg: any, idleSeconds: any, training: boolean): boolean
	local T = cfg.Training
	if not (T.AntiIdle and training) or typeof(idleSeconds) ~= "number" then
		return false
	end
	return idleSeconds >= (T.RejoinIdleMinutes or 17) * 60
end

return GameMath
