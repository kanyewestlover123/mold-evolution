--!strict
-- PlayerService: derived stats (IS, level, slots, boosts), XP and coin
-- grants, the HUD state sync, and what the character wears (mold + spores).

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Assets = require(Shared.Assets)
local Net = require(Shared.Net)
local Balance = require(Shared.Config.Balance)
local GameConfig = require(Shared.Config.GameConfig)
local Strength = require(Shared.Core.Strength)
local Progression = require(Shared.Core.Progression)
local Economy = require(Shared.Core.Economy)
local Inventory = require(Shared.Core.Inventory)

local DataService = require(script.Parent.DataService)

local PlayerService = {}

local params = Balance.params

-- Lookups built once from the config
local moldById: { [string]: any } = {}
for _, m in Balance.molds do
	moldById[m.id] = m
end
local sporeById: { [string]: any } = {}
for _, s in Balance.spores do
	sporeById[s.id] = s
end
local rarityPower: { [string]: number } = {}
for _, r in Balance.rarities do
	rarityPower[r.name] = r.power
end

PlayerService.moldById = moldById
PlayerService.sporeById = sporeById

function PlayerService.isKnownSpore(id: string): boolean
	return sporeById[id] ~= nil
end

function PlayerService.slots(player: Player): number
	local d = DataService.get(player)
	if not d then
		return GameConfig.slots.start
	end
	return Economy.slotCount(d.purchases.vip, d.purchases.slotsFilled, GameConfig.slots)
end

function PlayerService.sporePower(data: DataService.Data): number
	local equipped = {}
	for _, e in data.equippedSpores do
		local s = sporeById[e.id]
		if s then
			table.insert(equipped, { rarity = s.rarity, variant = e.variant })
		end
	end
	return Strength.sporePower(equipped, rarityPower, params)
end

--- IS for `trained` points of training with everything else the player has
--- now (mold, spores, level, rebirths, VIP).
local function strengthFor(d: DataService.Data, trained: number): number
	local mold = moldById[d.equippedMold]
	local vip = if d.purchases.vip then params.vipMultiplier else 1
	return Strength.infectionStrength(
		trained,
		if mold then mold.multiplier else 1,
		PlayerService.sporePower(d),
		d.level,
		d.rebirths,
		vip
	)
end

--- How much shown strength (IS) one point of training adds right now. The
--- training pop-ups use it so "+N" matches the STRENGTH counter's rise.
function PlayerService.strengthPerTrained(player: Player): number
	local d = DataService.get(player)
	return if d then strengthFor(d, 1) else 1
end

function PlayerService.infectionStrength(player: Player): number
	local d = DataService.get(player)
	return if d then strengthFor(d, d.trainedIS) else 0
end

function PlayerService.xpToMax(data: DataService.Data): number
	return Progression.xpToMax(params, data.rebirths)
end

--- Grant XP (already multiplied by boosts/VIP). Handles level ups.
function PlayerService.addXp(player: Player, amount: number)
	local d = DataService.get(player)
	if not d or amount <= 0 then
		return
	end
	local cap = PlayerService.xpToMax(d)
	d.xp = Progression.addXp(d.xp, amount, cap)
	local newLevel = Progression.levelFromXp(d.xp, cap)
	if newLevel > d.level then
		d.level = newLevel
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if root then
			Assets.playEffect("fx_levelup", root)
		end
	end
	DataService.changed(player)
end

function PlayerService.addCoins(player: Player, amount: number)
	local d = DataService.get(player)
	if not d or amount <= 0 then
		return
	end
	d.coins += math.floor(amount)
	DataService.changed(player)
end

function PlayerService.notify(player: Player, text: string)
	Net.server("Notify"):FireClient(player, text)
end

--- A sound only this player hears. Assets.playSound on the server would play
--- it for everyone in the place.
function PlayerService.playSound(player: Player, soundId: string)
	Net.server("Sfx"):FireClient(player, soundId)
end

-- HUD sync -------------------------------------------------------------------

local dirty: { [Player]: boolean } = {}
local lastSent: { [Player]: number } = {}
local SYNC_INTERVAL = 0.2

local function snapshot(player: Player): { [string]: any }?
	local d = DataService.get(player)
	if not d then
		return nil
	end
	local mold = moldById[d.equippedMold]
	local owned = {}
	for id in d.ownedMolds do
		table.insert(owned, id)
	end
	return {
		coins = d.coins,
		trainedIS = d.trainedIS,
		infectionStrength = PlayerService.infectionStrength(player),
		moldMultiplier = if mold then mold.multiplier else 1,
		sporePower = PlayerService.sporePower(d),
		xp = d.xp,
		xpToMax = PlayerService.xpToMax(d),
		level = d.level,
		rebirths = d.rebirths,
		canRebirth = Progression.canRebirth(d.level),
		ownedMolds = owned,
		equippedMold = d.equippedMold,
		spores = d.spores,
		equippedSpores = d.equippedSpores,
		slots = PlayerService.slots(player),
		slotCap = GameConfig.slots.cap,
		zonesCleared = d.zonesCleared,
		vip = d.purchases.vip,
		hatch3x = d.purchases.hatch3x,
		autoHatch = d.purchases.autoHatch,
		trainingBoost = Economy.boostMultiplier(d.purchases.trainingBoostSteps),
		coinBoost = Economy.boostMultiplier(d.purchases.coinBoostSteps),
		trainingBoostSteps = d.purchases.trainingBoostSteps,
		coinBoostSteps = d.purchases.coinBoostSteps,
		missingSlots = Economy.missingSlots(
			d.purchases.vip,
			d.purchases.slotsFilled,
			GameConfig.slots
		),
		offline = DataService.isOffline(player),
	}
end

-- Appearance -----------------------------------------------------------------

local function clearTagged(character: Model, tag: string)
	for _, c in character:GetChildren() do
		if c:GetAttribute("Worn") == tag then
			c:Destroy()
		end
	end
end

local function weldTo(model: Model, root: BasePart, offset: CFrame)
	model:PivotTo(root.CFrame * offset)
	for _, p in model:GetDescendants() do
		if p:IsA("BasePart") then
			p.Anchored = false
			p.CanCollide = false
			p.CanTouch = false
			p.CanQuery = false
			p.Massless = true
			local w = Instance.new("WeldConstraint")
			w.Part0 = root
			w.Part1 = p
			w.Parent = p
		end
	end
end

--- Put the equipped mold on the character and list the equipped spores on it
--- (placeholders until art).
function PlayerService.refreshAppearance(player: Player)
	local d = DataService.get(player)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not d or not character or not root or not root:IsA("BasePart") then
		return
	end
	clearTagged(character, "mold")
	clearTagged(character, "spore")

	local mold = Assets.get(d.equippedMold)
	mold:SetAttribute("Worn", "mold")
	weldTo(mold, root, CFrame.new(0, 3.5, 0))
	mold.Parent = character

	-- Spores are not welded on: every client draws them trailing behind the
	-- character (SporeFollowController) from this list of asset IDs.
	local ids: { string } = {}
	for _, e in d.equippedSpores do
		local s = sporeById[e.id]
		if s then
			table.insert(
				ids,
				if e.variant == "gold"
					then s.goldId
					elseif e.variant == "rainbow" then s.rainbowId
					else s.id
			)
		end
	end
	character:SetAttribute("Spores", table.concat(ids, ","))
end

local function onCharacter(player: Player, character: Model)
	local humanoid = character:WaitForChild("Humanoid", 10)
	if humanoid and humanoid:IsA("Humanoid") then
		humanoid.WalkSpeed = GameConfig.player.walkSpeed
	end
	character:WaitForChild("HumanoidRootPart", 10)
	PlayerService.refreshAppearance(player)
end

function PlayerService.start()
	DataService.onLoaded(function(player, data)
		Inventory.sanitize(
			data.spores,
			data.equippedSpores,
			PlayerService.slots(player),
			PlayerService.isKnownSpore
		)
		dirty[player] = true
		if player.Character then
			task.spawn(onCharacter, player, player.Character)
		end
		player.CharacterAdded:Connect(function(c)
			onCharacter(player, c)
		end)
	end)

	DataService.onChanged(function(player)
		dirty[player] = true
	end)

	Players.PlayerRemoving:Connect(function(player)
		dirty[player] = nil
		lastSent[player] = nil
		Net.forget(player)
	end)

	local stateRemote = Net.server("State")
	RunService.Heartbeat:Connect(function()
		local now = os.clock()
		for player in dirty do
			if now - (lastSent[player] or 0) >= SYNC_INTERVAL then
				dirty[player] = nil
				lastSent[player] = now
				local snap = snapshot(player)
				if snap then
					stateRemote:FireClient(player, snap)
				end
			end
		end
	end)
end

return PlayerService
