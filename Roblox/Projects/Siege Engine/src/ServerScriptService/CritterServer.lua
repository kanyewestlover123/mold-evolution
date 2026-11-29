--!strict
-- CritterServer: critters, carrying, the pen and income.
-- S2 (hand delivery fix): a landed seed's plant is saved as "Held" straight
-- away, and is put in your hands when the growth reveal ends (or when you skip
-- it, or respawn). You carry it home and place it, as before (see Release).
-- Changed after the M3 playtest (like Throw Food For Animals):
--   * a seed lands -> roll a critter from that zone (seed luck boosts rarer ones)
--   * the critter goes into your hands (everyone sees you carrying it)
--   * walk into your pen and press PLACE: it's placed where you stand
--   * you can't fire again until it's placed (or sold from My Critters)
--   * the pen: slots, Expand Pen, income every second, offline earnings
--   * My Critters actions: Pick Up, Place, Sell, Equip Best
-- S4 (garden): the pen is now the garden. Each plant in it stands in its own
-- planter box (record field `sl`, box 1..slots, laid out by GameMath.gardenSlotOffset).
-- Placing puts the plant in the free box nearest where you tapped (or stood);
-- My Plants "Place" and Equip Best use the lowest free boxes. Picking up or
-- selling frees the box. A full garden = every box used.
--
-- Each player's critters are listed in a "Critters" folder on their Player
-- (one Configuration per critter, with attributes), so every phone can draw
-- every pen and the owner's My Critters panel.
--   Species, Mutation ("" = none), Income, State ("Pen", "Held", "Stored"),
--   Slot (S4: its planter box number while State is "Pen", else nil),
--   PlaceAt (S4: the world position of the middle of that box's floor, else nil)
-- The player's "Carrying" attribute is the species they hold ("" = nothing).
--
-- Messages on the Game remote:
--   to owner:    "Caught" {...}, "Delivered" {id, species}, "Placed" {id, species, income, at, slot},
--                "Offline" {amount, seconds}, "Notice" text
--   to everyone: "Announce" {player, name, rarity, mutation, weather}
-- S8: "Announce" is for Divine or rarer and adds userId, species and text
-- ("Selim grew a DIVINE Dawn Duchess!"). "Caught" adds indexFound/indexTotal.
-- The Player has an "Index" folder (attribute per found plant Id = true) and
-- IndexFound / IndexTotal attributes. profile.Grown counts plants grown ever.
-- S7: a plant can also have a weather mutation (record field `w`, entry attribute
-- "Weather"); income multiplies by both. "Caught" also carries the luck label.
--   from phone:  "PlaceHeld", "PickUp" id, "Place" id, "Sell" id, "SellAll", "EquipBest", "ExpandPen"
--   (playtest 2026-11-18: "SellAll" from the Sell stall sells every plant NOT in your garden;
--   the owner gets "Sold" {amount, count})
-- S10: selling sends the owner "Sold" {id, species, amount} (for its sound and feedback).
-- S9 (inventory): carrying a plant never blocks throwing.
--   from phone:  "Equip" id   (a plant in My Plants or the garden -> your hands; the
--                              one you held goes back to My Plants)
--                "Unequip"    (the plant in your hands -> My Plants)
--   A throw's new plant goes into your hands and the one you held goes to My Plants
--   (Config.Inventory.NewPlantToHand). Equip Best with a full garden puts the best
--   plant that didn't fit into your hands (Config.Inventory.EquipBestFillsHand).
--   "Caught" adds source ("Throw", "Extra" = +1 Seed gamepass, "Pack" = Seed Pack),
--   boost (paid/server luck used, 1 = none) and swapped (id of the plant that went
--   from your hands back to My Plants, or 0).
--   Extra Garden Slots gamepass: the Player's PenSlots attribute is the boxes you
--   can use (bought + pass); PenBought = bought, PenBonus = from the pass.
-- S9 fix (hotbar): every plant that is Held or Stored is also a Tool in the Roblox
--   hotbar (Config.Inventory.HotbarTools): in the Backpack when Stored, in the
--   character when Held (not while it is still growing in the reveal). The server
--   makes, names, moves and removes them; the save stays the truth. Each Tool:
--   RequiresHandle false, CanBeDropped false, attributes PlantTool = true,
--   PlantId (number = the Critters entry name), Species, Mutation, Weather,
--   Rarity, Income. Tapping a hotbar item moves its Tool into the character
--   (= Equip) or back to the Backpack (= Unequip); the server checks it and then
--   puts every Tool where the save says. The carried model is still CarriedCritter.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local Format: any = { money = function(n: number): string return "$" .. tostring(n) end } -- S22: the real Format is loaded in Start

local CritterServer = {}

local Config: any
local GameMath: any
local Data: any
local Plots: any
local Pose: any
local CritterModels: any
local remote: RemoteEvent
local map: Instance
local rng = Random.new()
local lastAction: { [Player]: number } = {}
-- S2: a plant that is saved as Held but still growing in the reveal; it goes into
-- the player's hands at `at` (server time). token: only the latest timer counts.
local pending: { [Player]: { id: number, at: number, token: number } } = {}
local pendingToken = 0
local releasedShot: { [Player]: any } = {} -- the last shot that gave a plant (no double awards)
-- S7: returns the weather event that counts for a seed that stopped at a server time (nil = none)
local weatherAt: ((t: number) -> string?)? = nil
-- S8: Progress (quests hear about plants grown, planted and sold). Set by Main.
local progress: any = { Note = function() end }
-- S9 fix: hotbar Tools (made below; refreshPen and syncCarry call it)
local syncTools: (player: Player) -> () = function() end
local toolSyncing: { [Player]: boolean } = {} -- true while the server itself moves Tools

-- S9 fix: Studio only (Config.Testing.StudioInventoryLog): what the inventory did, in Output
local function inventoryLog(player: Player, text: string)
	if Config.Testing and Config.Testing.StudioInventoryLog and RunService and RunService:IsStudio() then
		print(("[Inventory] %s: %s"):format(player.Name, text))
	end
end

local function now(): number
	return Workspace:GetServerTimeNow()
end

-- S9: planter boxes from the Extra Garden Slots gamepass (MonetizationServer sets
-- Pass_ExtraSlots on the Player before this script hears the save arrive)
local function bonusOf(player: Player): number
	return if player:GetAttribute("Pass_ExtraSlots") == true then Config.Monetization.ExtraSlots else 0
end

-- S9: the 2x Money gamepass
local function moneyMultiplier(player: Player): number
	return if player:GetAttribute("Pass_DoubleMoney") == true then Config.Monetization.DoubleMoney else 1
end

local function sellPriceFor(player: Player, speciesId: string, mutationId: string?, weatherId: string?): number
	local price = GameMath.sellPrice(Config, speciesId, mutationId, weatherId)
	if Config.Monetization.DoubleMoneySell then
		price *= moneyMultiplier(player)
	end
	return price
end

----------------------------------------------------------------------
-- The replicated Critters folder
----------------------------------------------------------------------
local function folderOf(player: Player): Folder
	local f = player:FindFirstChild("Critters")
	if f and f:IsA("Folder") then
		return f
	end
	local nf = Instance.new("Folder")
	nf.Name = "Critters"
	nf.Parent = player
	return nf
end

local function penArea(player: Player): BasePart?
	local plot = Plots.Get(player)
	local pen = plot and plot:FindFirstChild("Pen")
	local area = pen and pen:FindFirstChild("PenArea")
	if area and area:IsA("BasePart") then
		return area
	end
	return nil
end

-- S4: the world position of the middle of a planter box's floor (nil without a plot)
local function slotWorld(player: Player, slot: number?): Vector3?
	local area = penArea(player)
	if not (area and slot) then
		return nil
	end
	local x, z = GameMath.gardenSlotOffset(Config, slot)
	return area.CFrame:PointToWorldSpace(Vector3.new(x, -area.Size.Y / 2, z))
end

local function writeEntry(player: Player, rec: any)
	local f = folderOf(player)
	local e = f:FindFirstChild(tostring(rec.i))
	if not e then
		e = Instance.new("Configuration")
		e.Name = tostring(rec.i)
		e:SetAttribute("Species", rec.s)
		e:SetAttribute("Mutation", rec.m or "")
		e:SetAttribute("Weather", rec.w or "") -- S7: weather mutation ("" = none)
		e:SetAttribute("Income", GameMath.income(Config, rec.s, rec.m, rec.w))
		e:SetAttribute("SellPrice", GameMath.sellPrice(Config, rec.s, rec.m, rec.w))
	end
	if rec.st ~= "Pen" then
		rec.sl = nil -- only plants in the garden have a box
	end
	e:SetAttribute("Slot", rec.sl)
	e:SetAttribute("PlaceAt", if rec.st == "Pen" then slotWorld(player, rec.sl) else nil)
	e:SetAttribute("State", rec.st)
	e.Parent = f
end

-- S8: the Index. Each player has an "Index" folder whose attributes are the
-- plants they've found (attribute name = plant Id, value true), plus
-- IndexFound / IndexTotal attributes on the Player ("Found: 12/42").
local function indexFolder(player: Player): Instance
	local f = player:FindFirstChild("Index")
	if not f then
		f = Instance.new("Folder")
		f.Name = "Index"
		f.Parent = player
	end
	return f :: Instance
end

local function publishIndexCount(player: Player, profile: any)
	local found, total = GameMath.indexCount(Config, profile.Discovered)
	player:SetAttribute("IndexFound", found)
	player:SetAttribute("IndexTotal", total)
end

local function markFound(player: Player, profile: any, speciesId: string)
	if GameMath.critter(Config, speciesId) then
		indexFolder(player):SetAttribute(speciesId, true)
	end
	publishIndexCount(player, profile)
end

local function publishIndex(player: Player, profile: any)
	local f = indexFolder(player)
	for _, c in GameMath.indexList(Config) do
		f:SetAttribute(c.Id, if profile.Discovered[c.Id] then true else nil)
	end
	publishIndexCount(player, profile)
end

local function removeEntry(player: Player, id: number)
	local e = folderOf(player):FindFirstChild(tostring(id))
	if e then
		e:Destroy()
	end
end

----------------------------------------------------------------------
-- Pen helpers
----------------------------------------------------------------------
local function count(profile: any, state: string): number
	local n = 0
	for _, r in profile.Critters do
		if r.st == state then
			n += 1
		end
	end
	return n
end

-- S4: which planter boxes are in use
local function takenSlots(profile: any): { [number]: boolean }
	local taken = {}
	for _, r in profile.Critters do
		if r.st == "Pen" and r.sl then
			taken[r.sl] = true
		end
	end
	return taken
end

-- S4: put a plant in the free box nearest (x, z) on the garden floor (or the
-- lowest free box). Returns false, changing nothing, when every box is used.
local function plantInBox(player: Player, profile: any, rec: any, x: number?, z: number?): boolean
	local slot = GameMath.freeGardenSlot(Config, takenSlots(profile), profile.PenSlots, x, z, bonusOf(player))
	if not slot then
		return false
	end
	rec.st = "Pen"
	rec.sl = slot
	return true
end

local function findRecord(profile: any, id: any): (any, number?)
	if typeof(id) ~= "number" then
		return nil, nil
	end
	for i, r in profile.Critters do
		if r.i == id then
			return r, i
		end
	end
	return nil, nil
end

local function heldRecord(profile: any): any
	for _, r in profile.Critters do
		if r.st == "Held" then
			return r
		end
	end
	return nil
end

-- What the player visibly carries: the Held record, unless it is still growing
-- in the reveal (it's saved as Held, but goes into the hands when the reveal ends)
local function carriedRecord(player: Player, profile: any): any
	local rec = profile and heldRecord(profile)
	local p = pending[player]
	if rec and p and p.id == rec.i then
		return nil
	end
	return rec
end

local function plotPen(player: Player): Instance?
	local plot = Plots.Get(player)
	return plot and plot:FindFirstChild("Pen")
end

-- Update the pen's signs and the player's slot attributes
local function refreshPen(player: Player)
	local profile = Data.Get(player)
	if not profile then
		return
	end
	local inPen = count(profile, "Pen")
	local bonus = bonusOf(player)
	profile.PenBonus = bonus -- S9: for quests (GameMath.questValue)
	player:SetAttribute("PenSlots", GameMath.gardenSlots(Config, profile.PenSlots, bonus)) -- S9: boxes you can use
	player:SetAttribute("PenBought", profile.PenSlots)
	player:SetAttribute("PenBonus", bonus)
	player:SetAttribute("PenCount", inPen)
	player:SetAttribute("PenExpands", profile.PenExpands)
	syncTools(player) -- S9 fix: the hotbar follows the save

	local pen = plotPen(player)
	if not pen then
		return
	end
	local full = pen:FindFirstChild("PenFullSign", true)
	if full and full:IsA("BillboardGui") then
		-- carrying a critter home to a full pen
		full.Enabled = carriedRecord(player, profile) ~= nil
			and GameMath.freeGardenSlot(Config, takenSlots(profile), profile.PenSlots, nil, nil, bonusOf(player)) == nil
	end
	local sign = pen:FindFirstChild("ExpandSign")
	if sign then
		local maxed = profile.PenSlots >= Config.Pen.MaxSlots
		local price = GameMath.expandPrice(Config, profile.PenExpands)
		for _, gui in sign:GetDescendants() do
			if gui:IsA("TextLabel") and gui.Name == "Price" then
				gui.Text = if maxed then "MAXED" else Format.money(price) -- S22: big prices read $5M, not $5000000
			end
		end
		local prompt = sign:FindFirstChildWhichIsA("ProximityPrompt", true)
		if prompt then
			prompt.Enabled = not maxed
			prompt.ObjectText = if maxed then "Garden maxed" else "+" .. Config.Pen.ExpandSlots .. " planter boxes"
		end
	end
end

local function resetSigns(pen: Instance)
	local full = pen:FindFirstChild("PenFullSign", true)
	if full and full:IsA("BillboardGui") then
		full.Enabled = false
	end
	local sign = pen:FindFirstChild("ExpandSign")
	if sign then
		for _, gui in sign:GetDescendants() do
			if gui:IsA("TextLabel") and gui.Name == "Price" then
				gui.Text = ""
			end
		end
	end
end

----------------------------------------------------------------------
-- Carrying: the critter model in the character's arms (seen by everyone)
----------------------------------------------------------------------
local CARRY_NAME = "CarriedCritter"

local function dropCarry(player: Player)
	local char = player.Character
	local old = char and char:FindFirstChild(CARRY_NAME)
	if old then
		old:Destroy()
	end
	Pose.Set(player, "Carry", false)
end

-- Make the character hold what the save says they're holding (or nothing)
local function syncCarry(player: Player)
	local profile = Data.Get(player)
	local rec = carriedRecord(player, profile)
	dropCarry(player)
	player:SetAttribute("Carrying", if rec then rec.s else "")
	syncTools(player) -- S9 fix: the held plant's Tool goes into the character
	if not rec then
		return
	end
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local def = GameMath.critter(Config, rec.s)
	if not (char and root and root:IsA("BasePart") and def) then
		return
	end
	local m = CritterModels.build(def, GameMath.mutation(Config, rec.m), GameMath.mutation(Config, rec.w))
	m.Name = CARRY_NAME
	local R = Config.CritterRelease
	local scale = (m:GetAttribute("Scale") :: number?) or 1
	local k = math.min(R.CarryScale, R.CarryMaxSize / scale)
	pcall(function()
		(m :: any):ScaleTo(k)
	end)
	local held = scale * k
	local base = m.PrimaryPart :: BasePart
	base.Anchored = false
	base.Massless = true
	for _, p in m:GetDescendants() do
		if p:IsA("BasePart") then
			p.CanCollide = false
			p.Massless = true
		end
	end
	-- in front of the chest, at the hands, facing the same way as the player
	local weld = Instance.new("Weld")
	weld.Part0 = root
	weld.Part1 = base
	weld.C0 = CFrame.new(0, 0.2 - held * 0.6, -(1.6 + held * 1.4))
	m:PivotTo(root.CFrame * weld.C0) -- start in place so it doesn't flash at the world centre
	weld.Parent = base
	m.Parent = char
	Pose.Set(player, "Carry", true)
end

----------------------------------------------------------------------
-- S9: Equip / Unequip (My Plants buttons and the hotbar both use these)
----------------------------------------------------------------------
-- A plant (in My Plants or the garden) into your hands; the one you held goes to My Plants
local function equipRecord(player: Player, profile: any, r: any)
	local old = heldRecord(profile)
	if old and old ~= r then
		old.st = "Stored"
		writeEntry(player, old)
	end
	r.st = "Held"
	writeEntry(player, r)
	syncCarry(player)
	inventoryLog(player, ("equipped plant %d (%s)"):format(r.i, r.s))
end

-- The plant in your hands goes to My Plants
local function unequipRecord(player: Player, r: any)
	r.st = "Stored"
	writeEntry(player, r)
	syncCarry(player)
	inventoryLog(player, ("put away plant %d (%s)"):format(r.i, r.s))
end

----------------------------------------------------------------------
-- S9 fix: the Roblox hotbar (see the top of this file)
----------------------------------------------------------------------
local function backpackOf(player: Player): Instance?
	return player:FindFirstChildOfClass("Backpack")
end

local function isPlantTool(t: Instance): boolean
	return t:IsA("Tool") and t:GetAttribute("PlantTool") == true
end

-- what the hotbar shows when there's no picture: "Gold Wet Sunflower"
local function plantToolName(rec: any): string
	local names = {}
	for _, id in { rec.m or "", rec.w or "" } do
		local n = if id ~= "" then GameMath.mutationName(Config, id) else ""
		if n ~= "" then
			table.insert(names, n)
		end
	end
	local def = GameMath.critter(Config, rec.s)
	table.insert(names, if def then def.Name else rec.s)
	return table.concat(names, " ")
end

-- every plant Tool the player has (Backpack + character), by plant id; duplicates removed
local function plantTools(player: Player): { [number]: Tool }
	local out: { [number]: Tool } = {}
	local places = {}
	local backpack = backpackOf(player)
	if backpack then
		table.insert(places, backpack)
	end
	if player.Character then
		table.insert(places, player.Character)
	end
	for _, where in places do
		for _, t in where:GetChildren() do
			if isPlantTool(t) then
				local id = t:GetAttribute("PlantId")
				if typeof(id) == "number" and not out[id] then
					out[id] = t :: Tool
				else
					t:Destroy()
				end
			end
		end
	end
	return out
end

-- The player moved a plant Tool (tapped it in the hotbar). Whatever plant Tool is
-- now in the character is the one they want in their hands (none = hands empty).
local function onToolMoved(player: Player, tool: Tool)
	if toolSyncing[player] then
		return -- the server is moving it
	end
	local parent = tool.Parent
	local char = player.Character
	if not parent or (parent ~= char and parent ~= backpackOf(player)) then
		return -- removed with the old body or the player left: Respawned rebuilds it
	end
	local profile = Data.Get(player)
	if not profile then
		return
	end
	local wanted = nil
	if parent == char then
		wanted = findRecord(profile, tool:GetAttribute("PlantId")) -- the one just tapped
	elseif char then
		for _, t in char:GetChildren() do
			if isPlantTool(t) then
				wanted = findRecord(profile, t:GetAttribute("PlantId"))
				break
			end
		end
	end
	local carried = carriedRecord(player, profile)
	if wanted == carried then
		return -- already matches the save (this also covers the server's own moves)
	end
	do
		if wanted == nil then
			if carried then
				unequipRecord(player, carried)
			end
		elseif pending[player] then
			remote:FireClient(player, "Notice", "Wait for your plant to finish growing!")
			inventoryLog(player, "hotbar equip refused: a plant is still growing")
		elseif wanted.st == "Stored" then
			equipRecord(player, profile, wanted)
		end
	end
	refreshPen(player) -- also puts every Tool back where the save says
end

local function makeTool(player: Player, rec: any): Tool
	local def = GameMath.critter(Config, rec.s)
	local t = Instance.new("Tool")
	t.Name = plantToolName(rec)
	t.RequiresHandle = false
	t.CanBeDropped = false
	t.ManualActivationOnly = true
	t.ToolTip = if def then def.Name else "" -- S10: no rarity words shown
	t:SetAttribute("PlantTool", true)
	t:SetAttribute("PlantId", rec.i)
	t:SetAttribute("Species", rec.s)
	t:SetAttribute("Mutation", rec.m or "")
	t:SetAttribute("Weather", rec.w or "")
	t:SetAttribute("Rarity", if def then def.Rarity else "")
	t:SetAttribute("Income", GameMath.income(Config, rec.s, rec.m, rec.w))
	t.AncestryChanged:Connect(function()
		onToolMoved(player, t)
	end)
	return t
end

-- Put every plant Tool where the save says: Stored -> Backpack, the plant in your
-- hands -> character, anything else (garden, sold, still growing) -> no Tool.
syncTools = function(player: Player)
	if not Config.Inventory.HotbarTools or toolSyncing[player] then
		return
	end
	local profile = Data.Get(player)
	local backpack = backpackOf(player)
	if not (profile and backpack) then
		return -- no Backpack yet: done again when it arrives (watchPlayer)
	end
	toolSyncing[player] = true
	local ok, err = pcall(function()
		local char = player.Character
		local carried = carriedRecord(player, profile)
		local p = pending[player]
		local tools = plantTools(player)
		local recs = {}
		for _, r in profile.Critters do
			if r.st == "Stored" or (r.st == "Held" and not (p and p.id == r.i)) then
				table.insert(recs, r)
			end
		end
		table.sort(recs, function(a, b)
			return a.i < b.i -- oldest first: new plants join the end of the hotbar
		end)
		local keep = {}
		for _, r in recs do
			keep[r.i] = true
			local t = tools[r.i] or makeTool(player, r)
			local target = if r == carried and char and char.Parent ~= nil then char else backpack
			if t.Parent ~= target then
				t.Parent = target
			end
		end
		for id, t in tools do
			if not keep[id] then
				t:Destroy()
			end
		end
	end)
	toolSyncing[player] = nil
	if not ok then
		warn("[Inventory] hotbar update failed: " .. tostring(err))
	end
end

----------------------------------------------------------------------
-- S2 (hand delivery): a seed landed. The plant is rolled now and saved
-- straight away as "Held" (so leaving mid-reveal never loses it). Your phone
-- shows it growing where the seed stops, from stopAt; at deliverAt (the end
-- of the reveal, or sooner if you skip it or respawn) it goes into your hands
-- and you carry it home and PLACE it, like before.
--   * you already have something Held (shouldn't happen: you can't throw while
--     carrying) -> the new plant is picked up ("Stored") instead, never a 2nd Held
--   * you own Config.Pen.MaxOwned plants -> sold straight away ("Sold")
----------------------------------------------------------------------
-- Put the pending reveal plant into the player's hands now (if it's still theirs
-- and still Held). Safe to call any number of times; only the first one counts.
local function deliver(player: Player): boolean
	local p = pending[player]
	if not p then
		return false
	end
	pending[player] = nil
	local profile = Data.Get(player)
	local rec = profile and findRecord(profile, p.id)
	if not (rec and rec.st == "Held") then
		return false -- sold, reset or moved meanwhile: nothing to hand over
	end
	local e = folderOf(player):FindFirstChild(tostring(rec.i))
	if e then
		e:SetAttribute("DeliverAt", nil)
	end
	syncCarry(player)
	refreshPen(player)
	remote:FireClient(player, "Delivered", { id = rec.i, species = rec.s })
	return true
end

-- Roll and save one plant. opts: { band, spot, stopAt, luck, boost, source }
--   source "Throw": the throw's plant. It goes into your hands at the end of the
--     reveal (deliverAt). S9: if you're already holding one, that one goes back to
--     My Plants (Config.Inventory.NewPlantToHand), else the new one goes there.
--   source "Extra" (+1 Seed gamepass) / "Pack" (Seed Pack): straight to My Plants.
-- Always: full inventory (Config.Pen.MaxOwned) = sold straight away.
local function grow(player: Player, profile: any, opts: any)
	local roll = function()
		return rng:NextNumber()
	end
	local boost = if typeof(opts.boost) == "number" and opts.boost > 1 then opts.boost else 1
	-- 2026-11-18: the throw's own plant gets Beginner Luck and the Starter Throws floor
	-- (by the player's throw count, saved in profile.Shots); +1 Seed and packs don't
	local shots = if (opts.source or "Throw") == "Throw" and typeof(profile.Shots) == "number"
		then profile.Shots
		else nil
	-- 2026-11-18 playtest: no long runs of the same plant (Config.Rolls.NoRepeat), throw plants only
	local isThrow = (opts.source or "Throw") == "Throw"
	local streak = if isThrow then profile.PlantStreak else nil
	local def, mutation, plantOneIn
	-- 2026-11-19: an admin gift is a chosen plant (opts.forced), never rolled
	local chosen = opts.forced
	if chosen then
		def, mutation, plantOneIn = chosen.def, chosen.mutation, 1
	else
		def, mutation, plantOneIn = GameMath.rollCritter(Config, opts.band, opts.luck, roll, boost, shots, streak, opts.depth) -- 2026-11-19: + how far into the zone (Config.ZoneUnlock)
	end
	if isThrow then
		profile.PlantStreak = GameMath.nextStreak(streak, def.Id)
	end
	-- S24: Studio-only test switch (Config.Testing.StudioMutation): every plant gets that mutation
	local T = Config.Testing or {}
	local studio = RunService ~= nil and RunService:IsStudio()
	if not chosen and studio and typeof(T.StudioMutation) == "string" and T.StudioMutation ~= "" then
		local forced = GameMath.mutation(Config, T.StudioMutation)
		if forced and not forced.Weather then
			mutation = forced
		end
	end
	local mutationId = if mutation then mutation.Id else nil
	-- S7: the weather event on when the seed stopped can add its mutation on top
	local stopTime = if typeof(opts.stopAt) == "number" then opts.stopAt else now()
	local eventId = if weatherAt and not chosen then weatherAt(stopTime) else nil
	-- S24: Studio-only (Config.Testing.StudioWeatherMutation): every weather plant gets the mutation
	local weatherRoll = if studio and T.StudioWeatherMutation == true then function()
		return 0
	end else roll
	local weatherMut = if chosen then chosen.weather else GameMath.rollWeatherMutation(Config, eventId, weatherRoll)
	local weatherId = if weatherMut then weatherMut.Id else nil
	local oneIn = GameMath.resultOneIn(Config, plantOneIn, mutation, weatherMut, eventId)
	local luckTier, luckText = GameMath.luckTier(Config, oneIn, def.Rarity) -- S17: "SECRET!!" only for Secret plants
	-- S10: Studio-only preview of the bigger reveals (Config.Testing.StudioRevealLevel)
	local preview = Config.Testing and Config.Testing.StudioRevealLevel or 0
	if not chosen and preview > luckTier and RunService:IsStudio() then
		local t = Config.LuckLabels.Tiers[preview]
		if t then
			luckTier, luckText = preview, t.Text
		end
	end
	local isNew = not profile.Discovered[def.Id]
	profile.Discovered[def.Id] = true -- (a gift counts in the Index too)
	profile.FirstCatchDone = true
	profile.Grown = (profile.Grown or 0) + 1 -- S8: Most Plants board
	markFound(player, profile, def.Id)
	local indexFound, indexTotal = GameMath.indexCount(Config, profile.Discovered)
	-- S23: this new plant finished its zone in the Index ("ZONE COMPLETE!" after the reveal)
	local zoneComplete = 0
	if isNew then
		local zf, zt = GameMath.zoneProgress(Config, def.Band, profile.Discovered)
		if zt > 0 and zf == zt then
			zoneComplete = def.Band
			player:SetAttribute("ZonesComplete", #GameMath.completedZones(Config, profile.Discovered))
		end
	end

	local income = GameMath.income(Config, def.Id, mutationId, weatherId)
	local stopAt = stopTime
	-- S10: how big the reveal is. S17: the rarity bump counts tiers above the zone's commonest
	-- plant (Config.Growth.DramaStep), so a far zone's everyday plant isn't a huge reveal
	local drama = GameMath.drama(Config, luckTier, def.Rarity, GameMath.tierStep(Config, def))
	-- S24: Diamond and Galaxy always get at least a sky flash and a beam (Config.Mutations RevealLevel)
	drama = math.max(drama, GameMath.mutationReveal(Config, mutation, weatherMut))
	local deliverAt = stopAt + GameMath.growthTimes(Config, drama).walkEnd
	local source = opts.source or "Throw"
	local where = "Held"
	local rec = nil
	local swapped = 0
	if #profile.Critters >= Config.Pen.MaxOwned then
		-- no room to own another: sold straight away
		where = "Sold"
		Data.AddMoney(player, sellPriceFor(player, def.Id, mutationId, weatherId))
	else
		local holding = heldRecord(profile)
		if source ~= "Throw" then
			where = "Stored"
		elseif holding and Config.Inventory.NewPlantToHand then
			-- S9: the plant you were holding goes back to My Plants; the new one takes its place
			holding.st = "Stored"
			writeEntry(player, holding)
			swapped = holding.i
			syncCarry(player)
			where = "Held"
		else
			where = if holding then "Stored" else "Held"
		end
		rec = { i = profile.NextId, s = def.Id, m = mutationId, w = weatherId, st = where }
		profile.NextId += 1
		table.insert(profile.Critters, rec)
		writeEntry(player, rec)
		if where == "Held" then
			pendingToken += 1
			local token = pendingToken
			pending[player] = { id = rec.i, at = deliverAt, token = token }
			local e = folderOf(player):FindFirstChild(tostring(rec.i))
			if e then
				e:SetAttribute("DeliverAt", deliverAt) -- phones: still growing, not in hand yet
			end
			task.delay(math.max(0, deliverAt - now()), function()
				local p = pending[player]
				if p and p.token == token then
					deliver(player)
				end
			end)
		end
		refreshPen(player)
	end

	remote:FireClient(player, "Caught", {
		id = if rec then rec.i else 0,
		species = def.Id,
		mutation = mutationId or "",
		mutationName = GameMath.mutationName(Config, mutationId), -- S7: "Gold" (what the card says)
		weather = weatherId or "", -- S7: weather mutation ("Wet", "Shocked", "Starry", "" = none)
		weatherName = GameMath.mutationName(Config, weatherId),
		event = eventId or "", -- S7: the weather event that counted ("" = none)
		income = income,
		isNew = isNew,
		oneIn = oneIn, -- S7: odds of the whole result (plant x mutations, see Config.LuckLabels)
		plantOneIn = plantOneIn, -- S7: odds of the plant alone
		luckTier = luckTier, -- S7: 0 = no label, 1 = LUCKY! ... 4 = INSANE LUCK! (Config.LuckLabels.Tiers)
		luckText = luckText, -- S7: "INSANE LUCK!" ("" = none)
		drama = drama, -- S10: 0 = ordinary reveal ... 4 = the biggest (GameMath.growthTimes)
		luck = opts.luck,
		boost = boost, -- S9: paid/server luck on top (100 = 100x Luck Throw; 1 = none)
		source = source, -- S9: "Throw", "Extra" (+1 Seed gamepass) or "Pack" (Seed Pack); 2026-11-19: "Gift" (admin)
		giftFrom = opts.giftFrom, -- 2026-11-19: who gave a gift (nil otherwise)
		swapped = swapped, -- S9: id of the plant that went from your hands to My Plants (0 = none)
		band = opts.band,
		from = opts.spot, -- where the seed stops (ground height; nil for packs)
		stopAt = stopAt, -- the reveal's clock starts here (GameMath.growthTimes)
		deliverAt = if where == "Held" then deliverAt else nil, -- server time it goes into your hands
		where = where, -- "Held" (into your hands at deliverAt), "Stored" or "Sold"
		releasedAt = now(),
		autoSold = where == "Sold",
		sellPrice = sellPriceFor(player, def.Id, mutationId, weatherId),
		indexFound = indexFound, -- S8: "Found: 12/42" counting this plant
		zoneComplete = zoneComplete, -- S23: the zone this plant completed in the Index (0 = none)
		indexTotal = indexTotal,
	})
	inventoryLog(player, ("grew %s from %s -> %s (plant %s)"):format(def.Id, source, where, if rec then tostring(rec.i) else "-"))
	if source ~= "Gift" then -- 2026-11-19: gifts don't count for quests
		progress.Note(player, "Grow", { rarity = def.Rarity, species = def.Id })
	end

	-- S21: a big reveal (level BeamFrom+) puts a beam of light in the sky at the spot that
	-- everyone in the server sees; a Secret plant also starts the Lucky Aura for everyone
	local RS = Config.RevealSocial
	local okName, who, uid = pcall(function()
		return player.DisplayName, player.UserId
	end)
	who = if okName and typeof(who) == "string" then who else "Someone"
	uid = if okName and typeof(uid) == "number" then uid else 0
	if opts.quiet then
		return def, drama -- 2026-11-19: a gift is private (no sky beam, Lucky Aura or chat line)
	end
	if RS and opts.spot and typeof(opts.spot) == "Vector3" and drama >= RS.BeamFrom then
		remote:FireAllClients("Beam", {
			player = who,
			userId = uid,
			at = opts.spot,
			color = GameMath.rarityColor(Config, def.Rarity),
			drama = drama,
			startAt = stopAt + GameMath.growthTimes(Config, drama).wake, -- the beam goes up at the payoff
			text = GameMath.announceText(Config, who, def, mutationId, weatherId), -- the chat line (no rarity words)
		})
	end
	if GameMath.startsLuckyAura(Config, def) then
		local t = now()
		local ends = GameMath.luckyAuraEnds(Config, t, Workspace:GetAttribute("LuckyAuraEnds") :: number?)
		Workspace:SetAttribute("LuckyAura", Config.LuckyAura.Luck)
		Workspace:SetAttribute("LuckyAuraEnds", ends)
		Workspace:SetAttribute("LuckyAuraBy", who)
		remote:FireAllClients("LuckyAura", {
			player = who,
			userId = uid,
			luck = Config.LuckyAura.Luck,
			endsAt = ends,
			name = def.Name,
			at = opts.spot,
			startAt = stopAt + GameMath.growthTimes(Config, drama).wake,
		})
	end

	-- server-wide message for very rare plants (S8: Divine or rarer, Config.CritterRelease.AnnounceFrom)
	-- S17: and at least AnnounceMinStep tiers above the zone's commonest plant (its top two)
	local announceAt = GameMath.rarityIndex(Config, Config.CritterRelease.AnnounceFrom)
	if GameMath.rarityIndex(Config, def.Rarity) >= announceAt and GameMath.tierStep(Config, def) >= (Config.CritterRelease.AnnounceMinStep or 0) then
		remote:FireAllClients("Announce", {
			player = player.DisplayName,
			userId = player.UserId, -- S8
			name = def.Name,
			species = def.Id, -- S8
			rarity = def.Rarity,
			mutation = mutationId or "",
			weather = weatherId or "", -- S7
			text = GameMath.announceText(Config, player.DisplayName, def, mutationId, weatherId), -- S8: "Selim grew a DIVINE Dawn Duchess!"
		})
	end
	return def, drama
end

-- castle: { band = zone number, depth = how far into that zone (0..1, 2026-11-19, Config.ZoneUnlock),
-- spot = where the seed stops, stopAt = server time it stops,
-- shot = the throw (optional; the same throw never awards twice), extra = S9: how many
-- extra plants the +1 Seed gamepass adds (they go to My Plants) } (named castle from M3).
-- luck: from GameMath.rollLuck. boost: S9 paid/server luck (nil = none).
-- Returns true when a reveal was sent to the phone.
function CritterServer.Release(player: Player, castle: any, luck: number, boost: number?): boolean
	local profile = Data.Get(player)
	if not profile then
		return false
	end
	if castle.shot ~= nil then
		if releasedShot[player] == castle.shot then
			return false -- this throw already gave its plant
		end
		releasedShot[player] = castle.shot
	end
	-- an older reveal still running (shouldn't happen) finishes first
	deliver(player)
	local _, drama = grow(player, profile, { band = castle.band, depth = castle.depth, spot = castle.spot, stopAt = castle.stopAt, luck = luck, boost = boost, source = "Throw" })
	-- S9: +1 Seed per Throw gamepass: the extra seeds' plants go to My Plants
	local extra = if typeof(castle.extra) == "number" then math.clamp(math.floor(castle.extra), 0, 5) else 0
	inventoryLog(player, ("throw landed: +%d extra plant(s) from +1 Seed"):format(extra))
	for _ = 1, extra do
		grow(player, profile, { band = castle.band, depth = castle.depth, spot = castle.spot, stopAt = castle.stopAt, luck = luck, boost = boost, source = "Extra" })
	end
	return true, drama
end

-- S9 (Seed Pack): grow `n` plants from zone `band` with `luck`, straight into My Plants.
function CritterServer.Grant(player: Player, band: number, luck: number, n: number, source: string?): boolean
	local profile = Data.Get(player)
	if not profile then
		return false
	end
	for _ = 1, math.max(0, math.floor(n)) do
		grow(player, profile, { band = band, luck = luck, boost = 1, source = source or "Pack", stopAt = now() })
	end
	return true
end

-- 2026-11-19 (admin panel): give `player` a chosen plant `count` times, straight into
-- My Plants (full = sold, like every plant). `amount` = how many. The caller checks it's an admin asking.
-- Returns how many were given, or 0 and why not.
function CritterServer.Gift(player: Player, speciesId: any, mutationId: any, weatherId: any, amount: any, fromName: string): (number, string?)
	local profile = Data.Get(player)
	if not profile then
		return 0, "not loaded yet"
	end
	local def, mutation, weather, why = GameMath.giftPlant(Config, speciesId, mutationId, weatherId)
	if not def then
		return 0, why
	end
	local n = GameMath.giftCount(Config, amount)
	for _ = 1, n do
		grow(player, profile, {
			band = def.Band,
			luck = 1,
			boost = 1,
			source = "Gift",
			stopAt = now(),
			forced = { def = def, mutation = mutation, weather = weather },
			quiet = true,
			giftFrom = fromName,
		})
	end
	inventoryLog(player, ("gift: %d x %s from %s"):format(n, def.Id, fromName))
	return n, nil
end

-- S7: WeatherServer.EventAt, so plants grown during weather can get its mutation
function CritterServer.SetWeather(fn: (t: number) -> string?)
	weatherAt = fn
end

-- S8: the Progress module, so quests count plants grown, planted and sold
function CritterServer.SetProgress(p: any)
	progress = p
end

-- The reveal ended early (tap-skip): hand the plant over now.
function CritterServer.Deliver(player: Player): boolean
	return deliver(player)
end

-- True while the save has a Held plant (in your hands, or about to be): no throwing.
function CritterServer.HasHeld(player: Player): boolean
	local profile = Data.Get(player)
	return profile ~= nil and heldRecord(profile) ~= nil
end

----------------------------------------------------------------------
-- PLACE: put the carried critter down where you stand in your pen
----------------------------------------------------------------------
-- S4: where the character stands in their own garden, as studs from the middle
-- of the garden floor (PenArea space; nil = not inside)
local function standingInGarden(player: Player): Vector3?
	local area = penArea(player)
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not (area and root and root:IsA("BasePart")) then
		return nil
	end
	local rel = area.CFrame:PointToObjectSpace(root.Position)
	local half = area.Size / 2
	local slack = Config.Pen.PlaceSlack
	if math.abs(rel.X) > half.X + slack or math.abs(rel.Z) > half.Z + slack or math.abs(rel.Y) > half.Y + 6 then
		return nil
	end
	return rel
end

-- S4: where the player tapped in their garden (PenArea space), or nil if the
-- tap was outside it
local function tappedInGarden(player: Player, point: any): Vector3?
	if typeof(point) ~= "Vector3" or point ~= point then
		return nil
	end
	local area = penArea(player)
	if not area then
		return nil
	end
	local rel = area.CFrame:PointToObjectSpace(point)
	local half = area.Size / 2
	if math.abs(rel.X) > half.X or math.abs(rel.Z) > half.Z or math.abs(rel.Y) > half.Y + 6 then
		return nil
	end
	return rel
end

-- tapped: where the player tapped on the ground. S4: the plant goes into the free
-- planter box nearest the tap (if the tap was in the garden), else nearest where
-- they stand.
local function placeHeld(player: Player, profile: any, tapped: any)
	local rec = carriedRecord(player, profile) -- not while it's still growing in the reveal
	if not rec then
		return
	end
	-- you must be standing in your own garden to plant (taps from outside do nothing)
	local spot = standingInGarden(player)
	if not spot then
		remote:FireClient(player, "Notice", "Walk into your garden to plant it!")
		return
	end
	spot = tappedInGarden(player, tapped) or spot
	if not plantInBox(player, profile, rec, spot.X, spot.Z) then
		remote:FireClient(player, "Notice", "Garden full! Buy more garden space, or swap plants in My Plants.")
		return
	end
	writeEntry(player, rec)
	syncCarry(player)
	refreshPen(player)
	remote:FireClient(player, "Placed", {
		id = rec.i,
		species = rec.s,
		income = GameMath.income(Config, rec.s, rec.m, rec.w),
		at = slotWorld(player, rec.sl),
		slot = rec.sl,
	})
	progress.Note(player, "Plant")
end

----------------------------------------------------------------------
-- My Critters actions
----------------------------------------------------------------------
local function onAction(player: Player, action: string, arg: any)
	local profile = Data.Get(player)
	if not profile then
		return
	end
	local t = os.clock()
	if t - (lastAction[player] or 0) < Config.UI.ActionCooldown then
		inventoryLog(player, action .. " ignored: pressed too fast")
		return
	end
	lastAction[player] = t

	-- S2: during the growth reveal the new plant is saved as Held but not in your
	-- hands yet: it can't be placed, sold or shuffled by Equip Best until it arrives
	local p = pending[player]
	if p and (action == "PlaceHeld" or action == "EquipBest" or action == "Equip" or action == "Unequip" or (action == "Sell" and arg == p.id)) then
		remote:FireClient(player, "Notice", "Wait for your plant to finish growing!")
		inventoryLog(player, action .. " refused: a plant is still growing")
		return
	end

	if action == "PlaceHeld" then
		placeHeld(player, profile, arg)
		return
	elseif action == "Equip" then
		-- S9: a plant from My Plants (or the garden) into your hands; the one you
		-- were holding goes back to My Plants
		local r = findRecord(profile, arg)
		if not r or r.st == "Held" then
			inventoryLog(player, ("Equip %s ignored: %s"):format(tostring(arg), if r then "already in your hands" else "no such plant"))
			return
		end
		equipRecord(player, profile, r)
	elseif action == "Unequip" then
		-- S9: the plant in your hands goes to My Plants
		local r = carriedRecord(player, profile)
		if not r then
			return
		end
		unequipRecord(player, r)
	elseif action == "PickUp" then
		local r = findRecord(profile, arg)
		if r and r.st == "Pen" then
			r.st = "Stored"
			writeEntry(player, r)
		end
	elseif action == "Place" then
		local r = findRecord(profile, arg)
		if r and r.st == "Stored" then
			if plantInBox(player, profile, r) then
				writeEntry(player, r)
				progress.Note(player, "Plant")
			else
				remote:FireClient(player, "Notice", "Garden full! Buy more garden space, or swap plants in My Plants.")
			end
		end
	elseif action == "Sell" then
		local r, index = findRecord(profile, arg)
		if r and index then
			local wasHeld = r.st == "Held"
			table.remove(profile.Critters, index)
			removeEntry(player, r.i)
			local amount = sellPriceFor(player, r.s, r.m, r.w)
			Data.AddMoney(player, amount)
			remote:FireClient(player, "Sold", { id = r.i, species = r.s, amount = amount }) -- S10
			if wasHeld then
				syncCarry(player)
			end
			progress.Note(player, "Sell")
		end
	elseif action == "SellAll" then
		-- playtest 2026-11-18 (Selim: a SELL ALL at the Sell stall): every plant in your hands
		-- or picked up. Garden plants stay, and so does a plant still growing in its reveal.
		local total, sold, wasHeld = 0, 0, false
		for index = #profile.Critters, 1, -1 do
			local r = profile.Critters[index]
			if r.st ~= "Pen" and not (p and r.i == p.id) then
				wasHeld = wasHeld or r.st == "Held"
				table.remove(profile.Critters, index)
				removeEntry(player, r.i)
				total += sellPriceFor(player, r.s, r.m, r.w)
				sold += 1
				progress.Note(player, "Sell")
			end
		end
		if sold > 0 then
			Data.AddMoney(player, total)
			remote:FireClient(player, "Sold", { amount = total, count = sold })
			if wasHeld then
				syncCarry(player)
			end
		end
		inventoryLog(player, ("SellAll: %d plants for %s"):format(sold, tostring(total)))
	elseif action == "EquipBest" then
		-- The best critters go in the pen and the rest are picked up, so a full
		-- pen swaps its worst critters for better ones. The critter in your hands
		-- counts too: it goes in the pen if it's one of the best, otherwise it's
		-- picked up. Either way your hands are free to fire again.
		-- S9: you can throw while holding a plant now, and when the garden is full
		-- the best plant that didn't fit goes into your hands (see toHand below).
		local sorted = {}
		local wasHeld = false
		for _, r in profile.Critters do
			table.insert(sorted, r)
			if r.st == "Held" then
				wasHeld = true
			end
		end
		table.sort(sorted, function(a, b)
			local ia, ib = GameMath.income(Config, a.s, a.m, a.w), GameMath.income(Config, b.s, b.m, b.w)
			if ia ~= ib then
				return ia > ib
			end
			return a.i < b.i
		end)
		-- S4: plants staying in the garden keep their boxes; the ones taken out
		-- free theirs first, then new ones fill the lowest free boxes, best first
		local boxes = GameMath.gardenSlots(Config, profile.PenSlots, bonusOf(player))
		local incoming = {}
		-- S9: with a full garden, the best plant that didn't fit goes into your hands
		local toHand = if Config.Inventory.EquipBestFillsHand then sorted[boxes + 1] else nil
		for i, r in sorted do
			if i <= boxes then
				if r.st ~= "Pen" or not r.sl then
					table.insert(incoming, r)
				end
			elseif r == toHand then
				if r.st ~= "Held" then
					r.st = "Held"
					writeEntry(player, r)
				end
			elseif r.st ~= "Stored" then
				r.st = "Stored"
				writeEntry(player, r)
			end
		end
		for _, r in incoming do
			r.st = "Stored" -- out of its old state first, so its old box isn't counted
			r.sl = nil
			plantInBox(player, profile, r) -- always fits: only `boxes` plants are kept in the garden
			writeEntry(player, r)
		end
		if wasHeld or toHand then
			syncCarry(player)
		end
	elseif action == "ExpandPen" then
		CritterServer.Expand(player)
		return
	else
		return
	end
	refreshPen(player)
end

function CritterServer.Expand(player: Player)
	local profile = Data.Get(player)
	if not profile or profile.PenSlots >= Config.Pen.MaxSlots then
		return
	end
	local price = GameMath.expandPrice(Config, profile.PenExpands)
	if not Data.Spend(player, price) then
		remote:FireClient(player, "Notice", "Not enough money! More garden space costs " .. Format.money(price))
		return
	end
	profile.PenExpands += 1
	profile.PenSlots = math.min(Config.Pen.MaxSlots, profile.PenSlots + Config.Pen.ExpandSlots)
	refreshPen(player)
	remote:FireClient(player, "Notice", "Garden expanded! Room for " .. profile.PenSlots .. " plants")
	progress.Note(player, "Expanded")
end

----------------------------------------------------------------------
-- Income
----------------------------------------------------------------------
local function incomeOf(player: Player, profile: any): number
	local total = 0
	for _, r in profile.Critters do
		if r.st == "Pen" then
			total += GameMath.income(Config, r.s, r.m, r.w)
		end
	end
	-- S9: 2x Money gamepass. S17: +5% for every zone whose 7 plants are all found
	return total * moneyMultiplier(player) * GameMath.completionMultiplier(Config, profile.Discovered)
end

local function onReady(player: Player, profile: any, _isNew: boolean, away: number)
	-- old saves: critters "waiting at the gate" are now picked up.
	-- S2 (hand delivery): the plant you were carrying (or that was still growing
	-- when you left) is back in your hands. Only one can be Held; any extra from
	-- a broken save is picked up. Nothing is lost.
	pending[player] = nil
	local holding = false
	for _, r in profile.Critters do
		if r.st == "Waiting" then
			r.st = "Stored"
		elseif r.st == "Held" then
			if holding then
				r.st = "Stored"
			end
			holding = true
		end
	end
	-- S4: every plant in the garden gets its own planter box. Plants from before
	-- S4 (no box yet), or whose box is gone or doubled up, take the lowest free
	-- box; if the garden has no free box left they are picked up. Nothing is lost.
	local taken = {}
	local boxes = GameMath.gardenSlots(Config, profile.PenSlots, bonusOf(player))
	local needBox = {}
	for _, r in profile.Critters do
		local sl = r.sl
		if r.st == "Pen" and typeof(sl) == "number" and sl >= 1 and sl <= boxes and sl % 1 == 0 and not taken[sl] then
			taken[sl] = true
		else
			r.sl = nil
			if r.st == "Pen" then
				table.insert(needBox, r)
			end
		end
	end
	for _, r in needBox do
		local slot = GameMath.freeGardenSlot(Config, taken, profile.PenSlots, nil, nil, bonusOf(player))
		if slot then
			r.sl = slot
			taken[slot] = true
		else
			r.st = "Stored"
		end
	end
	-- S8: plants grown ever (Most Plants board); old saves start at the plants they own
	if typeof(profile.Grown) ~= "number" then
		profile.Grown = #profile.Critters
	end
	publishIndex(player, profile)

	-- fill the replicated folder
	local f = folderOf(player)
	f:ClearAllChildren()
	for _, r in profile.Critters do
		writeEntry(player, r)
	end
	refreshPen(player)
	syncCarry(player)

	-- offline earnings
	if away >= Config.Income.OfflineMinSeconds then
		local seconds = math.min(away, Config.Income.OfflineCapHours * 3600)
		local amount = math.floor(incomeOf(player, profile) * seconds)
		if amount > 0 then
			Data.AddMoney(player, amount)
			remote:FireClient(player, "Offline", { amount = amount, seconds = seconds, capped = away > seconds })
		end
	end
end

----------------------------------------------------------------------
-- Setup
----------------------------------------------------------------------
local function watchPlayer(p: Player)
	-- the plot can be claimed after the data loads, so refresh signs on claim too
	p:GetAttributeChangedSignal("PlotId"):Connect(function()
		-- S4: box positions depend on the plot, so rewrite them too
		local profile = Data.Get(p)
		if profile then
			for _, r in profile.Critters do
				if r.st == "Pen" then
					writeEntry(p, r)
				end
			end
		end
		refreshPen(p)
	end)
	-- S9 fix: a new Backpack (each spawn) gets the plant Tools again
	p.ChildAdded:Connect(function(c)
		if c:IsA("Backpack") then
			task.defer(syncTools, p)
		end
	end)
	-- a new body (respawn) gets the critter back in its arms
	p.CharacterAdded:Connect(function(char)
		char:WaitForChild("HumanoidRootPart", 10)
		CritterServer.Respawned(p)
	end)
end

-- A new body: the reveal is cut short (the phone drops it), so a plant still
-- growing goes into the hands now; whatever is Held is carried again.
function CritterServer.Respawned(p: Player)
	Pose.Refresh(p)
	if Data.Get(p) then
		if not deliver(p) then
			syncCarry(p)
		end
	end
end

-- S9: a gamepass changed (bought now, or the ownership check finished). Garden boxes
-- past what the player can now use give their plants back to My Plants (only if the
-- Extra Garden Slots pass was lost); signs and income update.
function CritterServer.PassesChanged(p: Player)
	local profile = Data.Get(p)
	if not profile then
		return
	end
	local boxes = GameMath.gardenSlots(Config, profile.PenSlots, bonusOf(p))
	for _, r in profile.Critters do
		if r.st == "Pen" and r.sl and r.sl > boxes then
			r.st = "Stored"
			writeEntry(p, r)
		end
	end
	refreshPen(p)
end

-- Leaving: forget the reveal timer (the plant is already saved as Held)
function CritterServer.Forget(p: Player)
	pending[p] = nil
	releasedShot[p] = nil
	lastAction[p] = nil
	toolSyncing[p] = nil
end

function CritterServer.Start(config: any, gameMath: any, gameRemote: RemoteEvent, playerData: any, plots: any, mapModel: Instance, pose: any)
	Config = config
	GameMath = gameMath
	Data = playerData
	Plots = plots
	Pose = pose
	remote = gameRemote
	map = mapModel
	CritterModels = require(game:GetService("ReplicatedStorage"):WaitForChild("CritterModels")) :: any
	-- S22: real money text on the Expand Garden sign (pcall: the test stand-in has no Format)
	pcall(function()
		local rs: any = game:GetService("ReplicatedStorage")
		local fmt = rs:FindFirstChild("Format")
		if fmt then
			Format = require(fmt) :: any
		end
	end)

	Data.OnReady(onReady)

	Players.PlayerAdded:Connect(watchPlayer)
	for _, p in Players:GetPlayers() do
		watchPlayer(p)
	end

	Players.PlayerRemoving:Connect(function(p)
		local pen = plotPen(p)
		if pen then
			resetSigns(pen)
		end
		CritterServer.Forget(p)
		Pose.Forget(p)
	end)

	-- Expand Pen prompts (one per plot; only the owner can use theirs)
	for _, plot in map:WaitForChild("Plots"):GetChildren() do
		local pen = plot:FindFirstChild("Pen")
		local sign = pen and pen:FindFirstChild("ExpandSign")
		local board = sign and sign:FindFirstChild("Board")
		if board then
			local prompt = Instance.new("ProximityPrompt")
			prompt.Name = "ExpandPrompt"
			prompt.ActionText = "Expand Garden"
			prompt.ObjectText = "+" .. Config.Pen.ExpandSlots .. " planter boxes"
			prompt.HoldDuration = 0
			prompt.MaxActivationDistance = 12
			prompt.RequiresLineOfSight = false
			prompt.Parent = board
			prompt.Triggered:Connect(function(player)
				if plot:GetAttribute("OwnerUserId") == player.UserId then
					local t = os.clock()
					if t - (lastAction[player] or 0) >= Config.UI.ActionCooldown then
						lastAction[player] = t
						CritterServer.Expand(player)
					end
				end
			end)
		end
	end

	-- Sell stall prompt: opens the Sell Plants menu on the phone (the selling happens there;
	-- playtest 2026-11-18: its own menu with SELL ALL, not My Plants)
	local stall = map:WaitForChild("Launch"):FindFirstChild("SellStall")
	local counter = stall and stall:FindFirstChild("CounterTop")
	if counter then
		local prompt = Instance.new("ProximityPrompt")
		prompt.Name = "SellPrompt"
		prompt.ActionText = "Sell Plants"
		prompt.ObjectText = "Sell stall"
		prompt.HoldDuration = 0
		prompt.MaxActivationDistance = 14
		prompt.RequiresLineOfSight = false
		prompt.Parent = counter
	end

	remote.OnServerEvent:Connect(function(player: Player, action: any, arg: any)
		if typeof(action) ~= "string" then
			return
		end
		if action == "PlaceHeld" or action == "PickUp" or action == "Place" or action == "Sell" or action == "SellAll" or action == "EquipBest" or action == "ExpandPen" or action == "Equip" or action == "Unequip" then
			onAction(player, action, arg)
		end
	end)

	-- pay income
	task.spawn(function()
		local tick = Config.Income.TickSeconds
		while true do
			task.wait(tick)
			for _, player in Players:GetPlayers() do
				local profile = Data.Get(player)
				if profile then
					local perSecond = incomeOf(player, profile)
					player:SetAttribute("Income", perSecond)
					player:SetAttribute("ZonesComplete", #GameMath.completedZones(Config, profile.Discovered)) -- S17: My Plants shows the bonus
					if perSecond > 0 then
						Data.AddMoney(player, perSecond * tick)
					end
				end
			end
		end
	end)
end

return CritterServer
