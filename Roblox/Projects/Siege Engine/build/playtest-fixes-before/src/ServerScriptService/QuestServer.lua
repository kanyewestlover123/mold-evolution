--!strict
-- QuestServer (S8): one quest at a time for each player (Config.Quests).
-- The server decides when a quest is done and pays its reward. Phones only show it.
--
-- Saved in the profile: Quest (step number, 1 = the first quest) and
-- QuestCount (how many done so far, for quests that count things).
--
-- Each player's current quest is on their Player as attributes (late joiners see it too):
--   QuestStep (number), QuestText ("Throw a seed into Berry Forest"),
--   QuestProgress (number, never above QuestGoal), QuestGoal (number),
--   QuestReward (money it pays), QuestTarget ("ThrowSpot", "Garden", "Trainer",
--   "SeedStands", "SellStall" or ""), QuestTargetIndex (the seed number for
--   SeedStands, the zone number for Zone quests, else 0), ShowGuide (true while
--   the yellow ground arrows should show: quests 1 to Config.Quests.GuideUntil).
-- Messages on the Game remote, to the owner:
--   "QuestDone" { step, text, reward, nextText }
-- S23: also QuestKind (the quest's Kind) so phones know when "3/7" means something.
-- profile.PerfectStreak = Perfect throws in a row (Perfect quests); profile.QuestVersion
-- = Config.Quests.Version the save's step number belongs to.
--
-- Old saves (from before S8) skip the quests they've already done, without rewards.

local Players = game:GetService("Players")

local QuestServer = {}

local Config: any
local GameMath: any
local Data: any
local remote: RemoteEvent

local function incomeOf(player: Player): number
	local v = player:GetAttribute("Income")
	return if typeof(v) == "number" then v else 0
end

local function progressOf(player: Player, profile: any, q: any): number
	if GameMath.questCounts(q.Kind) then
		return profile.QuestCount or 0
	end
	return GameMath.questValue(Config, q, profile, incomeOf(player))
end

local function publish(player: Player, profile: any)
	local q = GameMath.questAt(Config, profile.Quest)
	player:SetAttribute("QuestStep", q.Step)
	player:SetAttribute("QuestKind", q.Kind) -- S23
	player:SetAttribute("QuestText", GameMath.questText(Config, q))
	player:SetAttribute("QuestGoal", q.Goal)
	player:SetAttribute("QuestProgress", math.min(q.Goal, progressOf(player, profile, q)))
	player:SetAttribute("QuestReward", GameMath.questReward(Config, q, incomeOf(player)))
	player:SetAttribute("QuestTarget", q.Target)
	player:SetAttribute("QuestTargetIndex", if q.Kind == "Seed" or q.Kind == "Zone" then q.Goal else 0)
	player:SetAttribute("ShowGuide", q.Step <= Config.Quests.GuideUntil and q.Target ~= "")
end

local function advance(profile: any)
	profile.Quest += 1
	profile.QuestCount = 0
end

-- Finish every quest that's done (a few at most per call), paying rewards.
local function check(player: Player)
	local profile = Data.Get(player)
	if not profile or typeof(profile.Quest) ~= "number" then
		return
	end
	for _ = 1, 3 do
		local q = GameMath.questAt(Config, profile.Quest)
		if progressOf(player, profile, q) < q.Goal then
			break
		end
		local reward = GameMath.questReward(Config, q, incomeOf(player))
		local text = GameMath.questText(Config, q)
		advance(profile)
		Data.AddMoney(player, reward)
		remote:FireClient(player, "QuestDone", {
			step = q.Step,
			text = text,
			reward = reward,
			nextText = GameMath.questText(Config, GameMath.questAt(Config, profile.Quest)),
		})
	end
	publish(player, profile)
end

-- Skip quests that are already true, without rewards (old saves, a longer list).
local function skipDone(player: Player, profile: any, steps: number)
	for _ = 1, steps do
		local q = GameMath.questAt(Config, profile.Quest)
		if GameMath.questCounts(q.Kind) or q.Kind == "Perfect" or progressOf(player, profile, q) < q.Goal then
			break
		end
		advance(profile)
	end
end

local function onReady(player: Player, profile: any, isNew: boolean)
	-- S23: the list grew past Config.Quests.OldLength. A save that was already on the
	-- repeat quests after the old list starts the new part, skipping what's done.
	local Q = Config.Quests
	if Q.Version and profile.QuestVersion ~= Q.Version then
		if typeof(profile.Quest) == "number" and Q.OldLength and profile.Quest > Q.OldLength then
			profile.Quest = Q.OldLength + 1
			profile.QuestCount = 0
			skipDone(player, profile, #Q.List)
		end
		profile.QuestVersion = Q.Version
	end
	if typeof(profile.Quest) ~= "number" or profile.Quest < 1 then
		profile.Quest = 1
		profile.QuestCount = 0
		if not isNew then
			-- an old save: skip what's already done, no rewards
			for _ = 1, #Config.Quests.List do
				local q = GameMath.questAt(Config, profile.Quest)
				if GameMath.questCounts(q.Kind) then
					-- count quests a veteran clearly did already (Throw/Grow/Plant at the start)
					if not ((profile.Shots or 0) > 0 and q.Step <= 4) then
						break
					end
				elseif progressOf(player, profile, q) < q.Goal then
					break
				end
				advance(profile)
			end
		end
	end
	if typeof(profile.QuestCount) ~= "number" then
		profile.QuestCount = 0
	end
	publish(player, profile)
	check(player)
end

-- A player did something (Progress.Note)
local function onProgress(player: Player, event: string, data: any)
	local profile = Data.Get(player)
	if not profile or typeof(profile.Quest) ~= "number" then
		return
	end
	if event == "Throw" then -- S23: Perfects in a row (any throw that isn't Perfect starts again)
		profile.PerfectStreak = if typeof(data) == "table" and data.perfect == true then (profile.PerfectStreak or 0) + 1 else 0
	end
	local q = GameMath.questAt(Config, profile.Quest)
	if GameMath.questCounts(q.Kind) then
		profile.QuestCount = (profile.QuestCount or 0) + GameMath.questStep(Config, q, event, data)
	end
	check(player)
end

function QuestServer.Start(config: any, gameMath: any, gameRemote: RemoteEvent, playerData: any, progress: any)
	Config = config
	GameMath = gameMath
	Data = playerData
	remote = gameRemote
	Data.OnReady(onReady)
	progress.Listen(onProgress)
	-- "already true" quests (income, Throw Power from a level-up elsewhere) are checked now and then
	task.spawn(function()
		while true do
			task.wait(Config.Quests.CheckSeconds)
			for _, player in Players:GetPlayers() do
				check(player)
			end
		end
	end)
end

-- For tests
QuestServer._check = check

return QuestServer
