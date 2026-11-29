--!strict
-- AdminServer (2026-11-19, Selim): the admin panel's server side, the OWNER sign
-- above the owner's head, and gifting plants to players in the server.
--   * Admin = the game's owner, anyone in Config.Admin.UserIds, or (Studio only)
--     every test player (GameMath.isAdmin). Checked again on EVERY request.
--   * The owner gets a "👑 OWNER" sign above their head that everyone sees.
--   * Phones only ask. The server checks who's asking, the target, the plant and
--     every number against Config.Admin before anything is given.
--
-- Player attributes: IsAdmin (shows the ADMIN button), IsOwner.
-- Game remote, from phone: "Admin" { op = "Gift" | "Money" | "LuckyThrows" |
--   "ServerLuck" | "Weather" | "ResetFavorite", target = userId, ... }
-- To phone: "Notice" text (what happened).

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local AdminServer = {}

local Config: any
local GameMath: any
local Data: any
local remote: RemoteEvent
local services: any = {}
local lastPress: { [Player]: number } = {}

local function notice(player: Player, text: string)
	remote:FireClient(player, "Notice", text)
end

----------------------------------------------------------------------
-- Who is the owner / an admin
----------------------------------------------------------------------
local function ownerOf(player: Player): boolean
	local creatorType = if game.CreatorType == Enum.CreatorType.Group then "Group" else "User"
	local rank = 0
	if creatorType == "Group" and game.CreatorId > 0 then
		local ok, r = pcall(function()
			return player:GetRankInGroup(game.CreatorId)
		end)
		rank = if ok and typeof(r) == "number" then r else 0
	end
	return GameMath.isOwner(Config, player.UserId, creatorType, game.CreatorId, rank)
end

local function isAdmin(player: Player): boolean
	return player:GetAttribute("IsAdmin") == true
end

----------------------------------------------------------------------
-- The OWNER sign: a bright billboard above the head, drawn in the game's style
-- (yellow-orange plate, dark outline, chunky white outlined text). Not AlwaysOnTop,
-- so walls still hide it like any other thing in the world.
----------------------------------------------------------------------
local function addSign(char: Model)
	local A = Config.Admin
	local head = char:WaitForChild("Head", 10)
	if not (head and head:IsA("BasePart")) or head:FindFirstChild("OwnerSign") then
		return
	end
	local sign = Instance.new("BillboardGui")
	sign.Name = "OwnerSign"
	sign.Size = UDim2.fromScale(A.SignWidth, A.SignHeight)
	sign.StudsOffset = Vector3.new(0, A.SignAbove, 0)
	sign.MaxDistance = A.SignMaxDistance
	sign.LightInfluence = 0
	sign.AlwaysOnTop = false
	sign.ResetOnSpawn = false
	sign.Adornee = head

	local plate = Instance.new("Frame")
	plate.Name = "Plate"
	plate.Size = UDim2.fromScale(1, 1)
	plate.BackgroundColor3 = Color3.new(1, 1, 1)
	plate.Parent = sign
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.3, 0)
	corner.Parent = plate
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 4
	stroke.Color = A.SignInk
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Parent = plate
	local grad = Instance.new("UIGradient")
	grad.Color = ColorSequence.new(A.SignColors[1], A.SignColors[2])
	grad.Rotation = 90
	grad.Parent = plate

	local text = Instance.new("TextLabel")
	text.Name = "Text"
	text.BackgroundTransparency = 1
	text.AnchorPoint = Vector2.new(0.5, 0.5)
	text.Position = UDim2.fromScale(0.5, 0.5)
	text.Size = UDim2.fromScale(0.9, 0.78)
	text.FontFace = Font.fromEnum(Enum.Font[Config.UI.TextFont])
	text.TextScaled = true
	text.TextColor3 = Color3.new(1, 1, 1)
	text.Text = A.SignEmoji .. " " .. A.SignText
	text.Parent = plate
	local outline = Instance.new("UIStroke")
	outline.Thickness = 3
	outline.Color = A.SignInk
	outline.Parent = text

	sign.Parent = head
end

----------------------------------------------------------------------
-- Requests from the panel
----------------------------------------------------------------------
local function contains(list: { number }, n: any): boolean
	if typeof(n) ~= "number" then
		return false
	end
	for _, v in list do
		if v == n then
			return true
		end
	end
	return false
end

local function targetOf(arg: any): Player?
	local id = arg.target
	if typeof(id) ~= "number" then
		return nil
	end
	local p = Players:GetPlayerByUserId(id)
	return if p and Data.Get(p) then p else nil
end

local function plantName(def: any, m: any, w: any): string
	local parts = {}
	if m then
		table.insert(parts, m.Name or m.Id)
	end
	if w then
		table.insert(parts, w.Name or w.Id)
	end
	table.insert(parts, def.Name)
	return table.concat(parts, " ")
end

local function onAdmin(player: Player, arg: any)
	if not isAdmin(player) or typeof(arg) ~= "table" then
		return
	end
	local A = Config.Admin
	local t = os.clock()
	if t - (lastPress[player] or 0) < A.Cooldown then
		return
	end
	lastPress[player] = t
	local op = arg.op
	if op == "ServerLuck" then
		services.Monetization.AdminServerLuck(player)
		notice(player, "Server Luck Boost started!")
		return
	elseif op == "Weather" then
		local id = arg.event
		if typeof(id) ~= "string" or not GameMath.weatherEvent(Config, id) then
			return
		end
		local result = services.Weather.Summon(id, player.DisplayName)
		local e = GameMath.weatherEvent(Config, id)
		notice(player, if result == "Queued" then e.Name .. " starts after this weather" else e.Name .. " started!")
		return
	end

	local target = targetOf(arg)
	if not target then
		notice(player, "That player isn't here any more")
		return
	end
	if op == "Gift" then
		local n, why =
			services.Critters.Gift(target, arg.species, arg.mutation, arg.weather, arg.count, player.DisplayName)
		if n <= 0 then
			notice(player, "Couldn't gift: " .. tostring(why))
			return
		end
		local def, m, w = GameMath.giftPlant(Config, arg.species, arg.mutation, arg.weather)
		notice(player, ("Gave %d x %s to %s"):format(n, plantName(def, m, w), target.DisplayName))
	elseif op == "Money" then
		if not contains(A.MoneyAmounts, arg.amount) then
			return
		end
		Data.AddMoney(target, arg.amount)
		notice(player, "Gave money to " .. target.DisplayName)
		if target ~= player then
			notice(target, player.DisplayName .. " gave you money!")
		end
	elseif op == "ResetFavorite" then
		if services.Monetization.ResetFavorite(target) then
			notice(player, "Favorite reward reset for " .. target.DisplayName)
		end
	elseif op == "LuckyThrows" then
		if not contains(A.LuckyThrowAmounts, arg.count) then
			return
		end
		if services.Monetization.GiveLuckyThrows(target, arg.count) then
			notice(player, ("Gave %d Lucky Throws to %s"):format(arg.count, target.DisplayName))
			if target ~= player then
				notice(target, player.DisplayName .. " gave you Lucky Throws!")
			end
		end
	end
end

----------------------------------------------------------------------
-- Setup
----------------------------------------------------------------------
-- s = { Critters = CritterServer, Monetization = MonetizationServer, Weather = WeatherServer }
function AdminServer.Start(config: any, gameMath: any, gameRemote: RemoteEvent, playerData: any, s: any)
	Config = config
	GameMath = gameMath
	Data = playerData
	remote = gameRemote
	services = s
	if not (Config.Admin and Config.Admin.Enabled) then
		return
	end
	local studio = RunService:IsStudio()

	local function setup(player: Player)
		local owner = ownerOf(player)
		player:SetAttribute("IsOwner", owner)
		player:SetAttribute("IsAdmin", GameMath.isAdmin(Config, player.UserId, owner, studio))
		local signed = Config.Admin.OwnerSign and (owner or (studio and Config.Admin.StudioSign))
		player:SetAttribute("OwnerSigned", signed == true) -- the loop below keeps the sign on
	end
	-- the OWNER sign: checked once a second, so it comes back after every respawn
	-- (a CharacterAdded hook here never fired in Studio tests, so this doesn't rely on it)
	task.spawn(function()
		while true do
			for _, p in Players:GetPlayers() do
				local char = p.Character
				local head = char and char:FindFirstChild("Head")
				if p:GetAttribute("OwnerSigned") == true and head and not head:FindFirstChild("OwnerSign") then
					local ok, err = pcall(addSign, char :: Model)
					if not ok then
						warn("[Launch a Seed] Owner sign: " .. tostring(err))
					end
				end
			end
			task.wait(1)
		end
	end)
	Players.PlayerAdded:Connect(setup)
	for _, p in Players:GetPlayers() do
		task.spawn(setup, p)
	end
	Players.PlayerRemoving:Connect(function(p)
		lastPress[p] = nil
	end)
	remote.OnServerEvent:Connect(function(player: Player, action: any, arg: any)
		if action == "Admin" then
			local ok, err = pcall(onAdmin, player, arg)
			if not ok then
				warn("[Launch a Seed] Admin: " .. tostring(err))
			end
		end
	end)
end

return AdminServer
