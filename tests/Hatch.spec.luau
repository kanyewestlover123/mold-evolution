--!strict
local Hatch = require("../src/shared/Core/Hatch")
local Inventory = require("../src/shared/Core/Inventory")
local Balance = require("../src/shared/Config/Balance")
local GameConfig = require("../src/shared/Config/GameConfig")

local order = {}
for _, r in Balance.rarities do
	table.insert(order, r.name)
end

local function fixed(...: number): () -> number
	local values = { ... }
	local i = 0
	return function()
		i += 1
		return values[(i - 1) % #values + 1]
	end
end

return {
	["egg 1 odds boundaries: 0.49 Common, 0.5 Uncommon, 0.999 Legendary"] = function()
		local odds = Balance.eggs[1].odds
		assert(Hatch.rollRarity(odds, order, fixed(0.49)) == "Common")
		assert(Hatch.rollRarity(odds, order, fixed(0.5)) == "Uncommon")
		assert(Hatch.rollRarity(odds, order, fixed(0.999)) == "Legendary")
	end,

	["egg 3 never gives below Rare; top roll is Secret"] = function()
		local odds = Balance.eggs[3].odds
		assert(Hatch.rollRarity(odds, order, fixed(0)) == "Rare")
		assert(Hatch.rollRarity(odds, order, fixed(0.995)) == "Secret")
	end,

	["a roll of 1.0 (float edge) still returns the top rarity"] = function()
		assert(Hatch.rollRarity(Balance.eggs[2].odds, order, fixed(1)) == "Mythic")
	end,

	["100k seeded hatches of egg 1 land within 1% of the odds"] = function()
		-- Roblox's Random is not a Lune global; seeded math.random stands in.
		math.randomseed(42)
		local function rng(): number
			return math.random()
		end
		local n = 100000
		local seen: { [string]: number } = {}
		for _ = 1, n do
			local s = Hatch.hatch(Balance.eggs[1], order, Balance.spores, rng)
			seen[s.rarity] = (seen[s.rarity] or 0) + 1
		end
		for rarity, p in Balance.eggs[1].odds do
			local got = (seen[rarity] or 0) / n
			assert(math.abs(got - p) < 0.01, `{rarity}: {got} vs {p}`)
		end
		assert(seen.Mythic == nil and seen.Secret == nil)
	end,

	["reveal is Legendary and above"] = function()
		assert(not Hatch.isReveal("Epic", order, "Legendary"))
		assert(Hatch.isReveal("Legendary", order, "Legendary"))
		assert(Hatch.isReveal("Secret", order, "Legendary"))
	end,

	["5 normals fuse to 1 gold, 5 golds to 1 rainbow, rainbow is the top"] = function()
		local counts = {}
		local equipped = {}
		Inventory.add(counts, "spore_c01_crumb", "normal", 25)
		for _ = 1, 5 do
			assert(Inventory.fuse(counts, equipped, "spore_c01_crumb", "normal", 5) == "gold")
		end
		assert(Inventory.count(counts, "spore_c01_crumb", "normal") == 0)
		assert(Inventory.fuse(counts, equipped, "spore_c01_crumb", "gold", 5) == "rainbow")
		assert(Inventory.count(counts, "spore_c01_crumb", "rainbow") == 1)
		assert(Inventory.fuse(counts, equipped, "spore_c01_crumb", "rainbow", 5) == nil)
	end,

	["4 normals cannot fuse, and equipped copies do not count"] = function()
		local counts = {}
		Inventory.add(counts, "s", "normal", 5)
		local equipped = { { id = "s", variant = "normal" :: any } }
		assert(Inventory.fuse(counts, equipped, "s", "normal", 5) == nil)
		assert(Inventory.count(counts, "s", "normal") == 5, "failed fuse must not consume")
	end,

	["equip needs a free slot and an unequipped copy"] = function()
		local counts = {}
		Inventory.add(counts, "s", "normal", 2)
		local eq = {}
		assert(Inventory.canEquip(counts, eq, "s", "normal", 3))
		table.insert(eq, { id = "s", variant = "normal" :: any })
		table.insert(eq, { id = "s", variant = "normal" :: any })
		assert(not Inventory.canEquip(counts, eq, "s", "normal", 3), "only 2 owned")
		Inventory.add(counts, "t", "normal", 1)
		table.insert(eq, { id = "t", variant = "normal" :: any })
		Inventory.add(counts, "u", "normal", 1)
		assert(not Inventory.canEquip(counts, eq, "u", "normal", 3), "slots full")
	end,

	["equip best ranks variants and respects owned copies and slots"] = function()
		local counts = {
			a = { normal = 5, gold = 1 },
			b = { rainbow = 2 },
			unknown = { rainbow = 99 },
		}
		local equipped = Inventory.best(counts, 4, function(id, variant)
			if id == "a" then
				return if variant == "gold" then 10 else 5
			elseif id == "b" then
				return 8
			end
			return nil
		end)
		assert(#equipped == 4)
		assert(equipped[1].id == "a" and equipped[1].variant == "gold")
		assert(equipped[2].id == "b" and equipped[3].id == "b")
		assert(equipped[4].id == "a" and equipped[4].variant == "normal")
		assert(counts.b.rainbow == 2)
	end,

	["sanitize drops unowned, unknown and over-slot entries"] = function()
		local counts = {}
		Inventory.add(counts, "s", "normal", 1)
		local eq: { any } = {
			{ id = "s", variant = "normal" },
			{ id = "s", variant = "normal" },
			{ id = "ghost", variant = "normal" },
			{ id = "s", variant = "plaid" },
		}
		Inventory.sanitize(counts, eq, 6, function(id)
			return id ~= "ghost"
		end)
		assert(#eq == 1)
	end,

	["hatch animation: fast mode keeps up with auto-hatch"] = function()
		local A = GameConfig.hatch.animation
		local one = Hatch.timeline(A, 1, true, false)
		assert(
			one.total < GameConfig.hatch.autoHatchInterval,
			`fast hatch takes {one.total}s, auto-hatch fires every {GameConfig.hatch.autoHatchInterval}s`
		)
	end,

	["hatch animation: Legendary+ always gets the full build-up and a long hold"] = function()
		local A = GameConfig.hatch.animation
		local fast = Hatch.timeline(A, 1, true, true)
		local full = Hatch.timeline(A, 1, false, false)
		assert(fast.shake == full.shake, "a reveal must not be rushed")
		assert(fast.hold >= A.revealHold)
	end,

	["hatch animation: multi-hatch staggers the cracks and holds longer"] = function()
		local A = GameConfig.hatch.animation
		local one = Hatch.timeline(A, 1, false, false)
		local three = Hatch.timeline(A, GameConfig.hatch.multiCount, false, false)
		assert(three.crack > one.crack and three.hold > one.hold)
		local sum = three.intro + three.shake + three.crack + three.hold + three.outro
		assert(math.abs(sum - three.total) < 1e-9)
	end,
}
