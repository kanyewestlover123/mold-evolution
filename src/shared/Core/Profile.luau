--!strict
-- Profile: the saved player data shape, defaults and migrations.
--
-- To change the shape: bump SCHEMA_VERSION and add a migration that turns
-- version N-1 data into version N. Never edit old migrations. A new field with a
-- safe default needs neither: fillMissing adds it on load.

local Boosts = if script then require(script.Parent.Boosts) else require("./Boosts")
local Rewards = if script then require(script.Parent.Rewards) else require("./Rewards")

local Profile = {}

Profile.SCHEMA_VERSION = 1

export type Variant = "normal" | "gold" | "rainbow"

export type Purchases = {
	vip: boolean,
	trainingBoostSteps: number,
	coinBoostSteps: number,
	hatch3x: boolean,
	autoHatch: boolean,
	slotsFilled: boolean, -- the "fill pet slots to max" product
	receipts: { string }, -- recent processed PurchaseIds, newest last
}

export type Data = {
	schemaVersion: number,
	coins: number,
	trainedIS: number,
	xp: number,
	level: number,
	rebirths: number,
	ownedMolds: { [string]: boolean },
	equippedMold: string,
	spores: { [string]: { [string]: number } },
	equippedSpores: { { id: string, variant: Variant } },
	zonesCleared: number,
	purchases: Purchases,
	rewards: Rewards.State, -- playtime gifts
	boosts: Boosts.State, -- timed boosts from gifts
}

Profile.MAX_RECEIPTS = 50

function Profile.default(startingTrained: number, firstMoldId: string): Data
	return {
		schemaVersion = Profile.SCHEMA_VERSION,
		coins = 0,
		trainedIS = startingTrained,
		xp = 0,
		level = 0,
		rebirths = 0,
		ownedMolds = { [firstMoldId] = true },
		equippedMold = firstMoldId,
		spores = {},
		equippedSpores = {},
		zonesCleared = 0,
		purchases = {
			vip = false,
			trainingBoostSteps = 0,
			coinBoostSteps = 0,
			hatch3x = false,
			autoHatch = false,
			slotsFilled = false,
			receipts = {},
		},
		rewards = Rewards.newState(),
		boosts = {},
	}
end

-- migrations[n] upgrades version n-1 data to version n.
local migrations: { [number]: (any) -> () } = {}

-- Replace any missing or wrongly typed field with its default. `defaults` is a
-- fresh table per load, so handing its sub-tables over is safe.
local function fillMissing(target: any, defaults: any)
	for k, v in defaults do
		if typeof(target[k]) ~= typeof(v) then
			target[k] = v
		end
	end
end

--- Turn whatever came out of the DataStore into current-version data.
--- Returns the data and an error string if the data is from a NEWER version
--- (a newer server wrote it; this server must not overwrite it).
function Profile.load(raw: unknown, startingTrained: number, firstMoldId: string): (Data?, string?)
	local defaults = Profile.default(startingTrained, firstMoldId)
	if raw == nil then
		return defaults, nil
	end
	if typeof(raw) ~= "table" then
		return nil, "saved data is not a table"
	end
	local data = raw :: any
	local version = if typeof(data.schemaVersion) == "number" then data.schemaVersion else 0
	if version > Profile.SCHEMA_VERSION then
		return nil, `saved data is schema {version}, this server knows {Profile.SCHEMA_VERSION}`
	end
	for v = version + 1, Profile.SCHEMA_VERSION do
		local migrate = migrations[v]
		if migrate then
			migrate(data)
		end
		data.schemaVersion = v
	end
	fillMissing(data, defaults)
	fillMissing(data.purchases, defaults.purchases)
	fillMissing(data.rewards, defaults.rewards)
	if next(data.ownedMolds) == nil then
		data.ownedMolds[firstMoldId] = true
	end
	if not data.ownedMolds[data.equippedMold] then
		data.equippedMold = firstMoldId
	end
	return data :: Data, nil
end

--- Remember a processed receipt; keeps the newest MAX_RECEIPTS.
function Profile.rememberReceipt(data: Data, purchaseId: string)
	local list = data.purchases.receipts
	table.insert(list, purchaseId)
	while #list > Profile.MAX_RECEIPTS do
		table.remove(list, 1)
	end
end

function Profile.hasReceipt(data: Data, purchaseId: string): boolean
	return table.find(data.purchases.receipts, purchaseId) ~= nil
end

return Profile
