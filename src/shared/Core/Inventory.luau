--!strict
-- Inventory: spore counts, fusing and equip slots.
--
-- Counts are stored per spore ID and variant: counts[sporeId][variant] = n.
-- Equipped spores are a list of { id, variant } entries, at most `slots` long.
-- Equipping the same kind twice needs two of it in the counts.

local Inventory = {}

export type Variant = "normal" | "gold" | "rainbow"
export type Counts = { [string]: { [string]: number } }
export type Entry = { id: string, variant: Variant }

local NEXT_VARIANT: { [string]: Variant } = {
	normal = "gold",
	gold = "rainbow",
}

function Inventory.isVariant(v: unknown): boolean
	return v == "normal" or v == "gold" or v == "rainbow"
end

function Inventory.count(counts: Counts, id: string, variant: Variant): number
	local byVariant = counts[id]
	return if byVariant then byVariant[variant] or 0 else 0
end

function Inventory.add(counts: Counts, id: string, variant: Variant, n: number)
	if n <= 0 then
		return
	end
	local byVariant = counts[id]
	if not byVariant then
		byVariant = {}
		counts[id] = byVariant
	end
	byVariant[variant] = (byVariant[variant] or 0) + n
end

--- Remove n. Returns false (and changes nothing) if there are not enough.
function Inventory.remove(counts: Counts, id: string, variant: Variant, n: number): boolean
	local have = Inventory.count(counts, id, variant)
	if n <= 0 or have < n then
		return false
	end
	local byVariant = counts[id]
	byVariant[variant] = have - n
	if byVariant[variant] == 0 then
		byVariant[variant] = nil
	end
	if next(byVariant) == nil then
		counts[id] = nil
	end
	return true
end

function Inventory.equippedCount(equipped: { Entry }, id: string, variant: Variant): number
	local n = 0
	for _, e in equipped do
		if e.id == id and e.variant == variant then
			n += 1
		end
	end
	return n
end

--- Fuse `fuseCost` identical spores into one of the next variant.
--- Equipped copies cannot be fused: only the unequipped ones count.
--- Returns the new variant, or nil if not allowed.
function Inventory.fuse(
	counts: Counts,
	equipped: { Entry },
	id: string,
	from: Variant,
	fuseCost: number
): Variant?
	local to = NEXT_VARIANT[from]
	if not to then
		return nil -- rainbow is the top
	end
	local free = Inventory.count(counts, id, from) - Inventory.equippedCount(equipped, id, from)
	if free < fuseCost then
		return nil
	end
	Inventory.remove(counts, id, from, fuseCost)
	Inventory.add(counts, id, to, 1)
	return to
end

function Inventory.canEquip(
	counts: Counts,
	equipped: { Entry },
	id: string,
	variant: Variant,
	slots: number
): boolean
	if #equipped >= slots then
		return false
	end
	return Inventory.count(counts, id, variant) > Inventory.equippedCount(equipped, id, variant)
end

--- Remove the first matching entry. Returns false if none was equipped.
function Inventory.unequip(equipped: { Entry }, id: string, variant: Variant): boolean
	for i, e in equipped do
		if e.id == id and e.variant == variant then
			table.remove(equipped, i)
			return true
		end
	end
	return false
end

--- Drop equipped entries that are no longer owned or exceed the slot count.
--- Call after loading data and after anything that changes counts or slots.
function Inventory.sanitize(
	counts: Counts,
	equipped: { Entry },
	slots: number,
	isKnown: (string) -> boolean
)
	local kept: { Entry } = {}
	for _, e in equipped do
		if
			#kept < slots
			and isKnown(e.id)
			and Inventory.isVariant(e.variant)
			and Inventory.count(counts, e.id, e.variant)
				> Inventory.equippedCount(kept, e.id, e.variant)
		then
			table.insert(kept, e)
		end
	end
	table.clear(equipped)
	for _, e in kept do
		table.insert(equipped, e)
	end
end

--- Select owned copies in descending order of infection strength contribution.
function Inventory.best(
	counts: Counts,
	slots: number,
	powerOf: (string, Variant) -> number?
): { Entry }
	local candidates: { { id: string, variant: Variant, count: number, power: number } } = {}
	local variants: { Variant } = { "normal", "gold", "rainbow" }
	for id, byVariant in counts do
		for _, variant in variants do
			local count = byVariant[variant] or 0
			local power = if count > 0 then powerOf(id, variant) else nil
			if power then
				table.insert(
					candidates,
					{ id = id, variant = variant, count = count, power = power }
				)
			end
		end
	end
	table.sort(candidates, function(a, b)
		if a.power ~= b.power then
			return a.power > b.power
		elseif a.id ~= b.id then
			return a.id < b.id
		end
		return a.variant < b.variant
	end)

	local equipped: { Entry } = {}
	for _, candidate in candidates do
		local take = math.min(slots - #equipped, candidate.count)
		for _ = 1, take do
			table.insert(equipped, { id = candidate.id, variant = candidate.variant })
		end
		if #equipped == slots then
			break
		end
	end
	return equipped
end

return Inventory
