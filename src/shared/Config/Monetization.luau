--!strict
-- Monetization: every Robux price and product ID lives here and nowhere else.
--
-- ALL PRICES ARE PLACEHOLDERS (CLAUDE.md: final prices are decided late).
-- Prices here are for display only; Roblox charges what is set on the product
-- page. When a product is created on the Creator Dashboard, paste its ID below.
-- An ID of 0 means "not created yet": the prompt is skipped and logged.

local Monetization = {}

-- Game passes (one-time)
Monetization.passes = {
	vip = { id = 0, price = 599 },
	hatch3x = { id = 0, price = 149 }, -- placeholder price (Lord, 11 December 2026)
	autoHatch = { id = 0, price = 249 }, -- placeholder price (Lord, 11 December 2026)
}

-- VIP effects (x1.25 IS is the sheet's Params "VIP IS multiplier")
Monetization.vip = {
	coinMultiplier = 1.25,
	xpMultiplier = 1.25,
}

-- Developer products. Stepped prices need one product per step.
-- Slot fill: the product depends on how many slots are missing (1, 2 or 3).
Monetization.slotFill = {
	[1] = { id = 0, price = 199 },
	[2] = { id = 0, price = 299 },
	[3] = { id = 0, price = 399 },
}

-- Boosts: step N takes the boost from Nx to (N+1)x. Additive, max 6x.
Monetization.trainingBoost = {
	{ id = 0, price = 3 },
	{ id = 0, price = 8 },
	{ id = 0, price = 15 },
	{ id = 0, price = 30 },
	{ id = 0, price = 90 },
}

Monetization.coinBoost = {
	{ id = 0, price = 3 },
	{ id = 0, price = 8 },
	{ id = 0, price = 15 },
	{ id = 0, price = 30 },
	{ id = 0, price = 90 },
}

return Monetization
