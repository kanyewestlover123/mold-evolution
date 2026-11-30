--!strict
-- Hatch: server-side egg rolls. The random source is injected so specs can
-- pin results; the server passes a Random:NextNumber.

local Hatch = {}

export type Rng = () -> number -- uniform in [0, 1)

export type Egg = {
	index: number,
	id: string,
	price: number,
	odds: { [string]: number },
}

export type Spore = {
	id: string,
	name: string,
	rarity: string,
}

--- Pick a rarity. `order` is the rarity list lowest to highest, so the walk is
--- deterministic regardless of table iteration order.
function Hatch.rollRarity(odds: { [string]: number }, order: { string }, rng: Rng): string
	local roll = rng()
	local cumulative = 0
	local last: string? = nil
	for _, rarity in order do
		local p = odds[rarity]
		if p and p > 0 then
			cumulative += p
			last = rarity
			if roll < cumulative then
				return rarity
			end
		end
	end
	-- Float rounding can leave roll just above the final cumulative sum.
	assert(last, "egg has no odds")
	return last
end

--- Pick a spore of that rarity, uniformly.
function Hatch.pickSpore(spores: { Spore }, rarity: string, rng: Rng): Spore
	local pool = {}
	for _, s in spores do
		if s.rarity == rarity then
			table.insert(pool, s)
		end
	end
	assert(#pool > 0, `no spores of rarity {rarity}`)
	local i = math.clamp(math.floor(rng() * #pool) + 1, 1, #pool)
	return pool[i]
end

function Hatch.hatch(egg: Egg, order: { string }, spores: { Spore }, rng: Rng): Spore
	local rarity = Hatch.rollRarity(egg.odds, order, rng)
	return Hatch.pickSpore(spores, rarity, rng)
end

--- Does this rarity get the reveal animation? (`from` and everything above it)
function Hatch.isReveal(rarity: string, order: { string }, from: string): boolean
	local fromIdx, rarIdx = 0, 0
	for i, name in order do
		if name == from then
			fromIdx = i
		end
		if name == rarity then
			rarIdx = i
		end
	end
	return fromIdx > 0 and rarIdx >= fromIdx
end

-- Hatch animation timing (client display only) ------------------------------

export type Phases = { intro: number, shake: number, crack: number, hold: number, outro: number }
export type AnimTuning = {
	full: Phases,
	fast: Phases,
	revealHold: number,
	multiStagger: number,
	multiHoldExtra: number,
}
export type Timeline = {
	intro: number,
	shake: number,
	crack: number, -- includes the stagger between eggs in a multi-hatch
	hold: number,
	outro: number,
	stagger: number,
	total: number,
}

--- Phase lengths for one hatch of `count` eggs. `fast` is used when more
--- hatches are waiting (repeat or auto-hatch). A Legendary+ result always gets
--- the full build-up and the long reveal hold, fast or not.
function Hatch.timeline(anim: AnimTuning, count: number, fast: boolean, reveal: boolean): Timeline
	local p = if fast and not reveal then anim.fast else anim.full
	local stagger = if count > 1 then anim.multiStagger else 0
	local hold = if reveal then math.max(anim.revealHold, p.hold) else p.hold
	if count > 1 then
		hold += anim.multiHoldExtra
	end
	local crack = p.crack + stagger * (count - 1)
	return {
		intro = p.intro,
		shake = p.shake,
		crack = crack,
		hold = hold,
		outro = p.outro,
		stagger = stagger,
		total = p.intro + p.shake + crack + hold + p.outro,
	}
end

return Hatch
