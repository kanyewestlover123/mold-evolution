--!strict
-- RewardService: playtime gifts. Counts each player's play time on the server,
-- opens gifts on request and starts a new set when the old one runs out.
-- The client only draws the countdowns (RewardsController).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared.Config.Balance)
local Monetization = require(Shared.Config.Monetization)
local Economy = require(Shared.Core.Economy)
local Inventory = require(Shared.Core.Inventory)
local Rewards = require(Shared.Core.Rewards)
local Format = require(Shared.Format)
local Net = require(Shared.Net)

local DataService = require(script.Parent.DataService)
local PlayerService = require(script.Parent.PlayerService)
local SporeService = require(script.Parent.SporeService)

local RewardService = {}

local gifts = Balance.rewards :: { Rewards.Gift }
local RESET_SECONDS = Balance.params.rewardResetHours * 3600

local countedTo: { [Player]: number } = {} -- os.clock() up to which play time is counted

-- The countdowns run on the client from two fixed server times, so this is only
-- sent when something changes (join, a gift opened, a new set).
local function sync(player: Player, state: Rewards.State)
	Net.server("Rewards"):FireClient(player, {
		playStart = workspace:GetServerTimeNow() - state.playSeconds,
		resetAt = state.startedAt + RESET_SECONDS,
		claimed = state.claimed,
	})
end

local function give(player: Player, d: DataService.Data, gift: Rewards.Gift, silent: boolean?)
	if gift.kind == "coins" then
		local coins = Rewards.coins(
			gift,
			d.zonesCleared,
			Balance.zones,
			Economy.boostMultiplier(d.purchases.coinBoostSteps),
			if d.purchases.vip then Monetization.vip.coinMultiplier else 1
		)
		PlayerService.addCoins(player, coins)
		if not silent then
			PlayerService.notify(player, `Gift {gift.index}: +{Format.short(coins)} coins!`)
		end
	elseif gift.kind == "egg" then
		SporeService.giveEggs(player, gift.egg :: number, gift.amount, silent)
	else
		SporeService.giveSpores(
			player,
			gift.index,
			gift.rarity :: string,
			gift.variant :: Inventory.Variant,
			gift.amount,
			silent
		)
	end
end

-- Replace a set whose time is up. Ready gifts the player never opened are added
-- first, so nobody loses one they earned. Returns true if there is a new set.
local function renew(player: Player, d: DataService.Data): boolean
	local state = d.rewards
	if not Rewards.isExpired(state, os.time(), RESET_SECONDS) then
		return false
	end
	local left = Rewards.ready(gifts, state.playSeconds, state.claimed)
	Rewards.restart(state, os.time())
	for _, gift in left do
		give(player, d, gift, true)
	end
	if #left > 0 then
		local what = if #left == 1 then "1 unopened gift was" else `{#left} unopened gifts were`
		PlayerService.notify(player, `New gifts! {what} added.`)
	end
	return true
end

-- Count play time up to now. Says so when that makes another gift ready.
local function count(player: Player, d: DataService.Data)
	local now = os.clock()
	local last = countedTo[player]
	if not last then
		return -- not set up yet, or already left
	end
	countedTo[player] = now
	local state = d.rewards
	local before = state.playSeconds
	state.playSeconds += now - last
	for _, gift in gifts do
		local opensAt = gift.minutes * 60
		if before < opensAt and state.playSeconds >= opensAt then
			PlayerService.notify(player, `Gift {gift.index} is ready!`)
		end
	end
end

local function open(player: Player, index: unknown)
	local d = DataService.get(player)
	if not d or not countedTo[player] or typeof(index) ~= "number" then
		return
	end
	local gift = gifts[index]
	if not gift then
		return
	end
	-- The hatch animation would cover a fight, so gifts wait for the hub.
	if player:GetAttribute("ActiveZone") ~= nil then
		PlayerService.notify(player, "Open your gifts in the hub.")
		return
	end
	count(player, d)
	if Rewards.claim(d.rewards, gift) then
		give(player, d, gift)
	end
	sync(player, d.rewards)
end

--- Studio only (DevService).
function RewardService.devAddPlaytime(player: Player, seconds: number)
	local d = DataService.get(player)
	if d then
		d.rewards.playSeconds = math.max(0, d.rewards.playSeconds + seconds)
		sync(player, d.rewards)
	end
end

--- Studio only (DevService): the next second starts a new set.
function RewardService.devExpire(player: Player)
	local d = DataService.get(player)
	if d then
		d.rewards.startedAt = 0
	end
end

function RewardService.start()
	DataService.onLoaded(function(player, d)
		renew(player, d)
		countedTo[player] = os.clock()
		sync(player, d.rewards)
	end)
	Players.PlayerRemoving:Connect(function(player)
		countedTo[player] = nil
	end)
	Net.onServer("ClaimReward", 0.2, open)

	task.spawn(function()
		while true do
			task.wait(1)
			for player in countedTo do
				local d = DataService.get(player)
				if d then
					count(player, d)
					if renew(player, d) then
						sync(player, d.rewards)
					end
				end
			end
		end
	end)
end

return RewardService
