--!strict
-- PlayerService: derived stats (IS, level, slots, boosts), XP and coin
-- grants, the HUD state sync, and what the character wears (mold + spores).

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Aura = require(Shared.Core.Aura)
local Molds = require(Shared.Core.Molds)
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
-- Only active molds can be bought or worn (Core/Molds); parked ones stay owned.
local moldById: { [string]: any } = {}
for _, m in Molds.list do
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

--- Strength comes only from training: it is the trained total.
function PlayerService.infectionStrength(player: Player): number
	local d = DataService.get(player)
	return if d then d.trainedIS else 0
end

--- Mold, spores, rebirths and VIP multiply each training rep (not strength).
--- `sporePower` may be passed in when the caller already has it.
function PlayerService.trainingMultiplier(d: DataService.Data, sporePower: number?): number
	local mold = moldById[d.equippedMold]
	return Strength.trainingMultiplier(
		if mold then mold.multiplier else 1,
		sporePower or PlayerService.sporePower(d),
		d.rebirths,
		if d.purchases.vip then params.vipMultiplier else 1
	)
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
	local newLevel = Progression.levelFromXp(d.xp, cap, d.rebirths)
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
	d.coins = Economy.addCoins(d.coins, amount)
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
	local sporePower = PlayerService.sporePower(d)
	local missingSlots =
		Economy.missingSlots(d.purchases.vip, d.purchases.slotsFilled, GameConfig.slots)
	return {
		coins = d.coins,
		trainedIS = d.trainedIS,
		infectionStrength = PlayerService.infectionStrength(player),
		moldMultiplier = if mold then mold.multiplier else 1,
		trainingMultiplier = PlayerService.trainingMultiplier(d, sporePower),
		sporePower = sporePower,
		xp = d.xp,
		xpToMax = PlayerService.xpToMax(d),
		level = d.level,
		rebirths = d.rebirths,
		canRebirth = Progression.canRebirth(d.level, d.rebirths),
		ownedMolds = owned,
		equippedMold = d.equippedMold,
		spores = d.spores,
		equippedSpores = d.equippedSpores,
		slots = GameConfig.slots.cap - missingSlots,
		slotCap = GameConfig.slots.cap,
		zonesCleared = d.zonesCleared,
		vip = d.purchases.vip,
		hatch3x = d.purchases.hatch3x,
		autoHatch = d.purchases.autoHatch,
		trainingBoost = Economy.boostMultiplier(d.purchases.trainingBoostSteps),
		coinBoost = Economy.boostMultiplier(d.purchases.coinBoostSteps),
		trainingBoostSteps = d.purchases.trainingBoostSteps,
		coinBoostSteps = d.purchases.coinBoostSteps,
		missingSlots = missingSlots,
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
			if p ~= root then
				local w = Instance.new("WeldConstraint")
				w.Part0 = root
				w.Part1 = p
				w.Parent = p
			end
		end
	end
end

local function hideAvatarPart(character: Model, item: Instance)
	local parent = item.Parent
	if item:IsA("BasePart") and (parent == character or (parent and parent:IsA("Accessory"))) then
		item.Transparency = 1
		item.CastShadow = false
	elseif item:IsA("Decal") and parent and parent.Parent == character then
		item.Transparency = 1
	end
end

local function mountMold(character: Model, root: BasePart, mold: Model)
	local body = assert(mold.PrimaryPart, "Mold must have a primary part")
	local bounds, size = mold:GetBoundingBox()
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	-- For R6, HipHeight omits the leg. R15 already includes leg length.
	local leg = character:FindFirstChild("Left Leg")
	local standingHeight = root.Size.Y / 2 + (if humanoid then humanoid.HipHeight else 2)
	if humanoid and humanoid.RigType == Enum.HumanoidRigType.R6 and leg and leg:IsA("BasePart") then
		standingHeight += leg.Size.Y
	end
	local boundsInBody = body.CFrame:ToObjectSpace(bounds)
	local offset =
		CFrame.new(-boundsInBody.X, size.Y / 2 - standingHeight - boundsInBody.Y, -boundsInBody.Z)
	local pivotInBody = body.CFrame:ToObjectSpace(mold:GetPivot())
	mold:PivotTo(root.CFrame * offset * pivotInBody)
	weldTo(mold, body, pivotInBody)
	local joint = Instance.new("Motor6D")
	joint.Name = "MoldBodyJoint"
	joint.Part0 = root
	joint.Part1 = body
	joint.C0 = offset
	joint.Parent = body
end

--- Keep the invisible Humanoid for movement and display the equipped mold as its body.
function PlayerService.refreshAppearance(player: Player)
	local d = DataService.get(player)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not d or not character or not root or not root:IsA("BasePart") then
		return
	end
	local tier = Aura.tier(d.equippedMold)
	character:SetAttribute("MoldTier", tier)
	clearTagged(character, "spore")

	local currentMold = character:FindFirstChild("MoldBody")
	if
		not currentMold
		or not currentMold:IsA("Model")
		or currentMold:GetAttribute("MoldId") ~= d.equippedMold
	then
		clearTagged(character, "mold")
		local mold = Assets.get(d.equippedMold)
		mold.Name = "MoldBody"
		mold:SetAttribute("Worn", "mold")
		mold:SetAttribute("MoldId", d.equippedMold)
		for _, item in mold:GetDescendants() do
			if item:IsA("BillboardGui") or item:IsA("ProximityPrompt") then
				item:Destroy()
			end
		end
		-- Normalize the authored models so even a compact mesh grows on upgrade.
		local extent = mold:GetExtentsSize()
		local span = math.max(extent.X, extent.Y, extent.Z)
		local fraction = (tier - 1) / math.max(1, Molds.count - 1)
		local target = 3.25 + 5 * fraction
		if span > 0 then
			mold:ScaleTo(mold:GetScale() * target / span)
		end
		mountMold(character, root, mold)
		mold.Parent = character
		currentMold = mold
	end

	local n = #d.equippedSpores
	local bodySize = (currentMold :: Model):GetExtentsSize()
	local sporeRadius = math.max(4, Vector2.new(bodySize.X, bodySize.Z).Magnitude / 2 + 1)
	for i, e in d.equippedSpores do
		local s = sporeById[e.id]
		if s then
			local id = if e.variant == "gold"
				then s.goldId
				elseif e.variant == "rainbow" then s.rainbowId
				else s.id
			local model = Assets.get(id)
			model:SetAttribute("Worn", "spore")
			local angle = math.pi * (0.5 + (i - 0.5) / math.max(n, 1))
			weldTo(
				model,
				root,
				CFrame.new(math.cos(angle) * sporeRadius, 1, math.sin(angle) * sporeRadius)
			)
			model.Parent = character
		end
	end
end

local function onCharacter(player: Player, character: Model)
	local humanoid = character:WaitForChild("Humanoid", 10)
	if humanoid and humanoid:IsA("Humanoid") then
		humanoid.WalkSpeed = GameConfig.player.walkSpeed
	end
	character:WaitForChild("HumanoidRootPart", 10)
	if player.Character ~= character then
		return
	end
	if humanoid and humanoid:IsA("Humanoid") then
		humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	end
	character.DescendantAdded:Connect(function(item)
		hideAvatarPart(character, item)
	end)
	for _, item in character:GetDescendants() do
		hideAvatarPart(character, item)
	end
	PlayerService.refreshAppearance(player)
end

function PlayerService.start()
	DataService.onLoaded(function(player, data)
		-- A mold that was parked after the player wore it: wear their best active one.
		if not Molds.isActive(data.equippedMold) then
			data.equippedMold = Molds.bestOwned(data.ownedMolds)
			data.ownedMolds[data.equippedMold] = true
		end
		data.level = Progression.levelFromXp(data.xp, PlayerService.xpToMax(data), data.rebirths)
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
