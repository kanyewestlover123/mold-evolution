-- S5 Seed Shop checks outside Studio (Lune): the seed tiers, the Seed Shop
-- odds (they must match the real roll), the seed stands on the real map, and
-- the real ShopServer buying / equipping from the stands.
-- Usage (from "Projects/Siege Engine"):  lune run tools/s5_seed_shop_test.luau
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")
local Instance, CFrame, Vector3, Color3 = roblox.Instance, roblox.CFrame, roblox.Vector3, roblox.Color3

local failures = 0
local function check(ok: boolean, msg: string)
	print((if ok then "  ok   " else "  FAIL ") .. msg)
	if not ok then
		failures += 1
	end
end

local baseEnv = {
	Instance = Instance,
	Vector3 = Vector3,
	Vector2 = roblox.Vector2,
	CFrame = CFrame,
	Color3 = Color3,
	UDim = roblox.UDim,
	UDim2 = roblox.UDim2,
	Enum = roblox.Enum,
	Font = roblox.Font,
	NumberRange = roblox.NumberRange,
	NumberSequence = roblox.NumberSequence,
	ColorSequence = roblox.ColorSequence,
}
local function loadWith(path: string, env: any): any
	return luau.load(fs.readFile(path), { debugName = path, environment = setmetatable(env, { __index = _G }) })()
end
local Config = loadWith("src/ReplicatedStorage/Config.lua", table.clone(baseEnv))
local GM = loadWith("src/ReplicatedStorage/GameMath.lua", table.clone(baseEnv))
local LM = loadWith("src/ReplicatedStorage/LaunchMath.lua", table.clone(baseEnv))
local Format = loadWith("src/ReplicatedStorage/Format.lua", table.clone(baseEnv))
local Seeds = Config.Seeds

----------------------------------------------------------------------
print("Seed tiers:")
check(#Seeds >= 5, "at least the brief's 5 seed tiers")
check(Seeds[1].Price == 0, "the Basic Seed is free")
local rising = true
for i = 2, #Seeds do
	if not (Seeds[i].Price > Seeds[i - 1].Price and Seeds[i].Luck > Seeds[i - 1].Luck) then
		rising = false
	end
end
check(rising, "each seed costs more and has more Luck than the one before")

----------------------------------------------------------------------
print("Seed Shop odds:")
local highestBand = 1
for _, c in Config.Critters do
	highestBand = math.max(highestBand, c.Band)
end
local sumsOk, matchOk, betterOk, bestCaseOk = true, true, true, true
for band = 1, highestBand do
	if GM.bandRollable(Config, band) then
		local prevTop, prevBottom
		for i = 1, #Seeds do
			local o = GM.seedOdds(Config, i, band)
			local total = 0
			for _, p in o.plants do
				total += p.chance
			end
			if math.abs(total - 1) > 1e-9 then
				sumsOk = false
			end
			-- the same weights the real roll uses
			local pool, wsum = GM.rollPool(Config, band, GM.rollLuck(Config, i, false, 1))
			for _, entry in pool do
				for _, p in o.plants do
					if p.id == entry.def.Id and math.abs(p.chance - entry.weight / wsum) > 1e-12 then
						matchOk = false
					end
				end
			end
			if #pool ~= #o.plants then
				matchOk = false
			end
			local top, bottom = o.rarities[#o.rarities].chance, o.rarities[1].chance
			if prevTop and not (top > prevTop and bottom < prevBottom) then
				betterOk = false
			end
			prevTop, prevBottom = top, bottom
			local best = GM.seedOdds(Config, i, band, Config.Flight.LuckEnd, true)
			if not (best.rarities[#best.rarities].chance >= top) then
				bestCaseOk = false
			end
		end
	end
end
check(sumsOk, "every seed's chances add up to 100% in every zone")
check(matchOk, "shop odds use exactly the real roll's weights")
check(betterOk, "a better seed always makes the rarest rarity more likely and the commonest less likely")
check(bestCaseOk, "the 'up to' odds (Perfect, end of zone) are never worse than the normal odds")

-- a locked zone (Sky Garden) shows the zone the roll really uses
local locked = nil
for band = 1, highestBand do
	if not GM.bandRollable(Config, band) then
		locked = band
	end
end
if locked then
	local o = GM.seedOdds(Config, 1, locked)
	check(o.band == GM.rollBand(Config, locked) and o.band ~= locked, "a locked zone falls back to the zone that is really rolled")
end

-- sorted commonest first, and the "1 in X" agrees with the chance
local o = GM.seedOdds(Config, 3, 2)
local sorted = true
for k = 2, #o.plants do
	if GM.rarityIndex(Config, o.plants[k].rarity) < GM.rarityIndex(Config, o.plants[k - 1].rarity) then
		sorted = false
	end
end
check(sorted, "plants are listed commonest rarity first")
check(o.plants[1].oneIn == math.max(1, math.floor(1 / o.plants[1].chance + 0.5)), "'1 in X' matches the chance")

-- the real roll lands on the shown odds (200,000 rolls, Golden Seed, Berry Forest)
math.randomseed(5)
local counts = {}
local N = 200000
local luck = GM.rollLuck(Config, 3, false, 1)
for _ = 1, N do
	local def = GM.rollCritter(Config, 2, luck, function()
		return math.random()
	end)
	counts[def.Id] = (counts[def.Id] or 0) + 1
end
local closeOk = true
for _, p in o.plants do
	local seen = (counts[p.id] or 0) / N
	local sd = math.sqrt(p.chance * (1 - p.chance) / N)
	if math.abs(seen - p.chance) > 5 * sd + 1e-4 then
		closeOk = false
		print(string.format("      %s shown %.4f rolled %.4f", p.name, p.chance, seen))
	end
end
check(closeOk, "200,000 real rolls match the shown odds")

----------------------------------------------------------------------
print("Seed displays removed:")
local MapBuilder = loadWith("src/ServerScriptService/MapBuilder.lua", table.clone(baseEnv))
local dm = roblox.Instance.new("DataModel")
local workspace = dm:GetService("Workspace")
local lighting = dm:GetService("Lighting")
local map = MapBuilder.Build(Config, Format, { Workspace = workspace, Lighting = lighting })
local stands = map:FindFirstChild("Launch") and map.Launch:FindFirstChild("SeedStands")
check(stands == nil, "hub seed displays removed by request")

----------------------------------------------------------------------
print("Buying and equipping from the shop (real ShopServer):")
local function signal()
	local s = { fns = {} }
	function s:Connect(fn)
		table.insert(self.fns, fn)
		return { Disconnect = function() end }
	end
	return s
end
local sent = {}
local remote = { OnServerEvent = signal() }
function remote:FireClient(player, kind, data)
	table.insert(sent, { player = player, kind = kind, data = data })
end
local function last(kind: string): any
	for k = #sent, 1, -1 do
		if sent[k].kind == kind then
			return sent[k].data
		end
	end
	return nil
end
local function count(kind: string): number
	local n = 0
	for _, e in sent do
		if e.kind == kind then
			n += 1
		end
	end
	return n
end

local actionClock = 0
local profiles, readyFns = {}, {}
local Data = {}
function Data.Get(p)
	return profiles[p]
end
function Data.AddMoney(p, n)
	profiles[p].Money = math.max(0, profiles[p].Money + n)
end
function Data.Spend(p, n)
	local pr = profiles[p]
	if pr.Money < n then
		return false
	end
	pr.Money -= n
	return true
end
function Data.OnReady(fn)
	table.insert(readyFns, fn)
end
local Plots = { Get = function() return nil end }
local Players = { PlayerAdded = signal(), PlayerRemoving = signal() }
function Players:GetPlayers()
	return {}
end
local PPS = { PromptTriggered = signal() }
local RunService = { IsStudio = function() return false end }
local SeedModelsMarker = {}
local ReplicatedStorage = {}
function ReplicatedStorage:WaitForChild()
	return SeedModelsMarker
end
local SeedModels = loadWith("src/ReplicatedStorage/SeedModels.lua", table.clone(baseEnv))
local services = { Players = Players, ReplicatedStorage = ReplicatedStorage, RunService = RunService, ProximityPromptService = PPS }
local env = table.clone(baseEnv)
env.game = { GetService = function(_, name) return services[name] end }
env.os = { clock = function() return actionClock end }
env.require = function(x)
	if x == SeedModelsMarker then
		return SeedModels
	end
	return require(x)
end
local Shop = loadWith("src/ServerScriptService/ShopServer.lua", env)
-- (Lune has no WaitForChild; everything is already built, so FindFirstChild does the same job)
local mapProxy = {}
function mapProxy:WaitForChild(name)
	return map:FindFirstChild(name)
end
function mapProxy:FindFirstChild(name)
	return map:FindFirstChild(name)
end
Shop.Start(Config, GM, remote, Data, Plots, mapProxy, MapBuilder, Format)

local function join(p, profile)
 profiles[p] = profile
 for _,fn in readyFns do fn(p,profile) end
end
local function press(p, action, index)
 actionClock += 10
 for _,fn in remote.OnServerEvent.fns do fn(p,action,index) end
end
local a=Instance.new("Player");a.Name="A"
join(a,{Money=0,Balls={["1"]=true},Ball=1,Station=1})
check(a:GetAttribute("BallIndex")==1 and a:GetAttribute("NextSeed")==2,"new player retains Basic Seed")
press(a,"BuyBall",2)
check(profiles[a].Money==0 and not profiles[a].Balls["2"],"unaffordable seed cannot be bought")
profiles[a].Money=Seeds[2].Price+40
press(a,"BuyBall",2)
check(profiles[a].Money==40 and profiles[a].Balls["2"] and a:GetAttribute("BallIndex")==2,"shop buys and equips at the unchanged price")
press(a,"EquipBall",1)
check(a:GetAttribute("BallIndex")==1 and profiles[a].Money==40,"owned seed equips free")
profiles[a].Money=Seeds[#Seeds].Price
press(a,"BuyBall",#Seeds)
check(profiles[a].Money==0 and a:GetAttribute("BallIndex")==#Seeds,"any affordable seed remains purchasable")
for _,bad in {0,#Seeds+1,2.5,"2"} do press(a,"BuyBall",bad) end
check(profiles[a].Money==0 and a:GetAttribute("BallIndex")==#Seeds,"invalid purchases ignored")
local b=Instance.new("Player");b.Name="B"
join(b,{Money=0,Balls=nil,Ball=9,Station=1})
check(profiles[b].Balls["1"] and b:GetAttribute("BallIndex")==1,"missing seed save restored safely")
print(if failures==0 then "ALL S5 SEED SHOP CHECKS PASSED (simple shop, no hub displays)" else failures.." CHECKS FAILED")
if failures>0 then error("S5 checks failed") end
