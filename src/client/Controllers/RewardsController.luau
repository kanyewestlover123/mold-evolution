--!strict
-- RewardsController: the playtime gifts menu (HUD REWARDS tile). Twelve gift boxes,
-- each with its own live countdown, what is inside and a CLAIM button once ready.
-- The tile shows the time to the next gift, or how many are ready.
-- Display only: the server counts the play time and opens the gifts (ClaimReward).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared.Config.Balance)
local Monetization = require(Shared.Config.Monetization)
local Rewards = require(Shared.Core.Rewards)
local Format = require(Shared.Format)
local Net = require(Shared.Net)
local Ui = require(script.Parent.Parent.Ui)
local Theme = require(script.Parent.Parent.Theme)
local StudMotion = require(script.Parent.Parent.StudMotion)
local ClientState = require(script.Parent.Parent.ClientState)
local HudController = require(script.Parent.HudController)

local RewardsController = {}
local color = Ui.colors
local at, size = UDim2.new, UDim2.fromOffset
local gold = Color3.fromHex("FFD23A")

local gifts = Balance.rewards :: { Rewards.Gift }

-- Box art and plate colour by gift, better as the list goes on (assets/ui/gifts).
local looks = {
	{ upTo = 3, icon = "gift1", variant = "Lime" },
	{ upTo = 6, icon = "gift2", variant = "Blue" },
	{ upTo = 9, icon = "gift3", variant = "Purple" },
	{ upTo = 11, icon = "gift4", variant = "Gold" },
	{ upTo = math.huge, icon = "gift5", variant = "Rainbow" },
}

local COLUMNS = 6
local CARD_W, CARD_H, GAP = 102, 120, 10
local LEFT, TOP = 14, 108

type Info = {
	playStart: number,
	resetAt: number,
	claimed: { [string]: boolean },
	boosts: HudController.Boosts,
}
type Card = {
	frame: Frame,
	art: GuiObject,
	prize: TextLabel,
	timer: TextLabel,
	claim: TextButton,
	variant: string,
	status: string?,
}

local player = Players.LocalPlayer
local info: Info?
local panel: Frame
local headline: TextLabel
local cards: { Card } = {}

local function prizeText(gift: Rewards.Gift): string
	if gift.kind == "egg" then
		return `{gift.amount}x EGG {gift.egg}`
	elseif gift.kind == "spore" then
		local rarity = string.upper(gift.rarity :: string)
		return if gift.variant == "normal"
			then `{rarity}\nSPORE`
			else `{string.upper(gift.variant :: string)}\n{rarity}`
	end
	if gift.kind == "boost" then
		return `{gift.amount}x {string.upper(gift.boost :: string)}\n{gift.boostMinutes} MIN`
	end
	local state = ClientState.data
	if not state then
		return "COINS"
	end
	local coins = Rewards.coins(
		gift,
		state.zonesCleared,
		Balance.zones,
		state.coinBoost,
		if state.vip then Monetization.vip.coinMultiplier else 1
	)
	return `{Ui.short(coins)}\nCOINS`
end

local function buildCard(gift: Rewards.Gift): Card
	local look = looks[#looks]
	for _, candidate in looks do
		if gift.index <= candidate.upTo then
			look = candidate
			break
		end
	end
	local column = (gift.index - 1) % COLUMNS
	local row = (gift.index - 1) // COLUMNS
	local frame = Ui.layer(
		panel,
		`Gift{gift.index}`,
		size(LEFT + column * (CARD_W + GAP), TOP + row * (CARD_H + GAP)),
		size(CARD_W, CARD_H)
	)
	Theme.plate(frame, look.variant, true, 10)
	if gift.index == #gifts then
		local clip = Ui.layer(frame, "RaysClip", size(3, 3), at(1, -6, 1, -9))
		clip.ClipsDescendants = true
		StudMotion.rays(clip, size(48, 28), 150, Color3.new(1, 1, 1), 0.5, 1)
	end
	local art = Ui.icon(frame, look.icon, "?", size(23, 0), size(56, 56))
	art.ZIndex = 3
	local prize = Ui.text(frame, "Prize", "", size(3, 57), size(CARD_W - 6, 24), 11)
	prize.ZIndex = 4
	local timer = Ui.text(frame, "Timer", "", size(4, 90), size(CARD_W - 8, 20), 14)
	timer.ZIndex = 4
	local claim = Ui.button(frame, "Claim", "CLAIM", size(7, 87), size(88, 26), function()
		Net.send("ClaimReward", gift.index)
		-- Spores get the hatch animation, so clear the way for it.
		if gift.kind == "egg" or gift.kind == "spore" then
			panel.Visible = false
		end
	end, color.green, 14)
	claim.ZIndex = 5
	return {
		frame = frame,
		art = art,
		prize = prize,
		timer = timer,
		claim = claim,
		variant = look.variant,
	}
end

-- What changes only when a gift opens or becomes ready.
local function setStatus(card: Card, status: Rewards.Status)
	if card.status == status then
		return
	end
	if status == "ready" and card.status == "waiting" then
		StudMotion.pop(card.frame, 0.85)
	end
	card.status = status
	local claimed = status == "claimed"
	Theme.setVariant(card.frame, if claimed then "Disabled" else card.variant)
	if card.art:IsA("ImageLabel") then
		card.art.ImageTransparency = if claimed then 0.55 else 0
	end
	card.claim.Visible = status == "ready"
	card.timer.Visible = status ~= "ready"
	card.timer.TextColor3 = if claimed then Color3.fromHex("D0D0D0") else color.text
end

local function render()
	local now = workspace:GetServerTimeNow()
	local current = info
	if not current then
		return
	end
	local played = now - current.playStart
	local ready = #Rewards.ready(gifts, played, current.claimed)
	local nextGift = Rewards.next(gifts, played)
	local wait = if nextGift
		then Rewards.remaining(nextGift, played)
		else math.max(0, current.resetAt - now)
	HudController.setRewards(ready, Format.clock(wait))
	HudController.setBoosts(current.boosts, now)
	if not panel.Visible then
		return
	end

	local fighting = player:GetAttribute("ActiveZone") ~= nil
	headline.Text = if fighting and ready > 0
		then "OPEN YOUR GIFTS IN THE HUB"
		elseif nextGift then `NEXT GIFT IN {Format.clock(wait)}`
		else `NEW GIFTS IN {Format.clock(wait)}`
	for i, card in cards do
		local gift = gifts[i]
		local status = Rewards.status(gift, played, current.claimed)
		setStatus(card, status)
		card.prize.Text = prizeText(gift)
		card.timer.Text = if status == "claimed"
			then "CLAIMED"
			else Format.clock(Rewards.remaining(gift, played))
		card.claim.Interactable = not fighting
	end
end

function RewardsController.start()
	local width = LEFT * 2 + COLUMNS * CARD_W + (COLUMNS - 1) * GAP
	local rows = math.ceil(#gifts / COLUMNS)
	local height = TOP + rows * CARD_H + (rows - 1) * GAP + 14
	panel = Ui.screen("ui_rewards", at(0.5, -width / 2, 0.5, -height / 2 + 4), size(width, height))
	Ui.heading(panel, "FREE GIFTS", function()
		panel.Visible = false
	end)
	local badge = Ui.icon(panel, "gift5", "", size(-40, -40), size(96, 96))
	badge.ZIndex = 4
	StudMotion.wiggle(badge, 8)
	headline = Ui.text(panel, "Headline", "", size(16, 78), size(350, 18), 18)
	headline.TextXAlignment = Enum.TextXAlignment.Left
	headline.TextColor3 = gold
	local hint = Ui.text(
		panel,
		"Hint",
		"KEEP PLAYING FOR BETTER GIFTS",
		at(1, -316, 0, 80),
		size(300, 14),
		12
	)
	hint.TextXAlignment = Enum.TextXAlignment.Right
	for i, gift in gifts do
		cards[i] = buildCard(gift)
	end

	HudController.registerScreen("rewards", function()
		panel.Visible = true
		render()
		Ui.pop(panel)
	end, panel)
	player:GetAttributeChangedSignal("ActiveZone"):Connect(render)
	ClientState.onChange(function()
		if panel.Visible then
			render()
		end
	end)

	task.spawn(function()
		local remote = Net.client("Rewards")
		if remote then
			remote.OnClientEvent:Connect(function(latest: Info)
				info = latest
				render()
			end)
		end
		while true do
			render()
			task.wait(0.25)
		end
	end)
end

return RewardsController
