--!strict
local ContentProvider = game:GetService("ContentProvider")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared.Config.Balance)
local Assets = require(Shared.Assets)
local HatchStage = require(script.Parent.HatchStage)
local Ui = require(script.Parent.Ui)
local Theme = require(script.Parent.Theme)
local StudMotion = require(script.Parent.StudMotion)

local HatchAnimation = {}
local at, size = UDim2.new, UDim2.fromOffset
local color = Ui.colors

export type Result = {
	id: string,
	name: string,
	rarity: string,
	reveal: boolean,
	power: number,
}
-- gift: these are guaranteed spores from that playtime gift, so no odds are shown.
type Batch = { egg: number, results: { Result }, stopAuto: (() -> ())?, gift: number? }
local queue: { Batch } = {}
local running = false
local closePresentation: (() -> ())?
local rarityIndex: { [string]: number } = {}
for index, rarity in Balance.rarities do
	rarityIndex[rarity.name] = index
end

local function tween(object: Instance, duration: number, properties: { [string]: any })
	local animation =
		TweenService:Create(object, TweenInfo.new(duration, Enum.EasingStyle.Quart), properties)
	animation:Play()
end

local function flood(parent: Frame, tint: Color3, secret: boolean)
	local field = Ui.layer(parent, "StudFlood", at(0.5, -420, 0.5, -195), size(840, 390))
	field.ClipsDescendants = true
	field.ZIndex = 0
	for row = 0, 10 do
		for column = 0, 23 do
			local distance = Vector2.new(column - 11.5, row - 5).Magnitude
			if distance < 2.8 then
				continue
			end
			local shade = if secret
				then Ui.rainbow[1 + math.floor(distance) % #Ui.rainbow]
				else tint
			local brick = Ui.layer(field, "Brick", size(column * 36, row * 36), size(33, 33))
			brick.BackgroundColor3 = shade:Lerp(color.ink, 0.3 + ((column + row) % 3) * 0.1)
			brick.BackgroundTransparency = 0.83
			Ui.block(brick, brick.BackgroundColor3, false, 6)
			brick.Visible = false
			task.delay(distance * 0.031, function()
				if brick.Parent then
					brick.Visible = true
				end
			end)
		end
	end
end

-- Reveal letters hop in a wave (FigCraft "06 Reveals": letters jump).
local function hop(letter: TextLabel, delay: number)
	local home = letter.Position
	task.delay(delay, function()
		while letter.Parent do
			tween(letter, 0.16, { Position = home + UDim2.fromOffset(0, -14) })
			task.wait(0.16)
			tween(letter, 0.22, { Position = home })
			task.wait(1.4)
		end
	end)
end

local function crackRays(stage: Frame, x: number, tint: Color3, rare: boolean)
	local count = if rare then 28 else 17
	local rings = if rare then 3 else 1
	for i = 1, rings do
		local ring = Ui.layer(stage, "ShockRing", at(0.5, x, 0.43, 0), size(82, 82))
		ring.AnchorPoint = Vector2.new(0.5, 0.5)
		ring.ZIndex = 2
		local curve = Instance.new("UICorner")
		curve.CornerRadius = UDim.new(1, 0)
		curve.Parent = ring
		local stroke = Instance.new("UIStroke")
		stroke.Color = tint:Lerp(color.text, 0.36)
		stroke.Thickness = 7 - i
		stroke.Transparency = 0.12 + i * 0.09
		stroke.Parent = ring
		local diameter = 280 + (rings - i) * 68
		tween(ring, 0.7 + i * 0.11, { Size = size(diameter, diameter) })
		tween(stroke, 0.7 + i * 0.11, { Transparency = 1, Thickness = 1 })
	end
	for i = 1, count do
		local angle = i * 2.39996
		local dirX, dirY = math.cos(angle), math.sin(angle)
		local radius = (if rare then 170 else 122) + (i % 5) * 15
		local shard = Ui.layer(
			stage,
			"ShellShard",
			at(0.5, x + dirX * 58, 0.43, dirY * 58),
			size(12 + i % 4 * 5, 6 + i % 3 * 3)
		)
		shard.AnchorPoint = Vector2.new(0.5, 0.5)
		shard.Rotation = math.deg(angle)
		shard.BackgroundColor3 = if i % 3 == 0 then tint:Lerp(color.text, 0.64) else tint
		shard.BackgroundTransparency = 0.06
		shard.ZIndex = if i % 2 == 0 then 2 else 4
		tween(shard, 0.62 + (i % 4) * 0.08, {
			Position = at(0.5, x + dirX * radius, 0.43, dirY * radius + 24),
			Size = size(3, 3),
			Rotation = shard.Rotation + (if i % 2 == 0 then 155 else -155),
			BackgroundTransparency = 1,
		})
	end
end

local function play(batch: Batch)
	local egg = Balance.eggs[batch.egg]
	local best = batch.results[1]
	for _, result in batch.results do
		if (rarityIndex[result.rarity] or 0) > (rarityIndex[best.rarity] or 0) then
			best = result
		end
	end
	local rare = best.reveal
	local secret = best.rarity == "Secret"
	local tint = Ui.rarity(best.rarity)
	local fast = batch.stopAuto ~= nil or #queue > 0
	local lead = if rare then 1.48 elseif fast then 0.58 else 0.92
	local hold = if rare then 3.1 elseif fast then 0.62 else 1.38
	local stage = Ui.layer(
		Ui.menuRoot(),
		if secret then "ui_reveal_secret" elseif rare then "ui_reveal_legendary" else "HatchSequence",
		UDim2.new(),
		UDim2.fromScale(1, 1)
	)
	stage.BackgroundColor3 = color.ink
	stage.BackgroundTransparency = 1
	local presentation = HatchStage.open(stage, color.ink:Lerp(tint, if rare then 0.13 else 0.08))
	closePresentation = presentation.close
	stage.ZIndex = 35
	stage.Active = true
	local tap = Instance.new("TextButton")
	tap.Name = "ContinueInput"
	tap.BackgroundTransparency = 1
	tap.Size = UDim2.fromScale(1, 1)
	tap.Text = ""
	tap.ZIndex = 12
	tap.Parent = stage

	local stopAuto = batch.stopAuto
	if stopAuto then
		local stop: TextButton
		stop = Ui.button(
			stage,
			"StopAuto",
			"STOP AUTO",
			at(1, -144, 1, -60),
			size(123, 48),
			function()
				stop.Interactable = false
				stopAuto()
			end,
			color.orange,
			17
		)
		stop.ZIndex = 13
	end

	local header = Ui.text(
		stage,
		"Rarity",
		if batch.gift then `OPENING GIFT {batch.gift}` else `HATCHING EGG {batch.egg}`,
		at(0.5, -300, 0, 26),
		size(600, 58),
		34
	)
	header.ZIndex = 5
	local hint = Ui.text(stage, "Hint", "TAP TO SKIP", at(0.5, -170, 1, -37), size(340, 27), 17)
	hint.ZIndex = 5

	local eggs: { HatchStage.Actor } = {}
	local orbits: { { Frame } } = {}
	local rewards: { HatchStage.Actor } = {}
	local count = #batch.results
	local eggSize = if count == 1 then 260 else 205
	local rewardSize = if count == 1 then 270 else 212
	local spacing = 230
	local cracks: { { Frame } } = {}
	for i = 1, count do
		eggs[i] = presentation.addEgg(batch.egg)
		rewards[i] = presentation.add(batch.results[i].id)
		local bolts = {}
		for n = 1, 5 do
			local bolt = Ui.layer(stage, "ShellCrack", UDim2.new(), size(25 - n * 2, 3))
			bolt.AnchorPoint = Vector2.new(0.5, 0.5)
			bolt.BackgroundColor3 = tint:Lerp(color.text, 0.62)
			bolt.BackgroundTransparency = 1
			bolt.ZIndex = 4
			bolts[n] = bolt
		end
		cracks[i] = bolts
		local motes = {}
		for n = 1, (if rare then 11 else 6) do
			local mote =
				Ui.layer(stage, "OrbitalSpore", UDim2.new(), size(8 + n % 3 * 3, 8 + n % 3 * 3))
			mote.BackgroundTransparency = 0.05
			mote.ZIndex = if n % 2 == 0 then 2 else 4
			Ui.block(mote, if secret then Ui.rainbow[n % #Ui.rainbow + 1] else tint, false, 3)
			table.insert(motes, mote)
		end
		orbits[i] = motes
	end
	task.spawn(function()
		local previews: { Instance } = {}
		for i, model in eggs do
			table.insert(previews, model.model)
			table.insert(previews, rewards[i].model)
		end
		pcall(function()
			ContentProvider:PreloadAsync(previews)
		end)
	end)
	local advance = 0
	tap.Activated:Connect(function()
		advance += 1
	end)
	local start = os.clock()
	while advance == 0 do
		local elapsed = os.clock() - start
		if elapsed >= lead then
			break
		end
		local progress = elapsed / lead
		for i, model in eggs do
			local x = (i - (count + 1) / 2) * spacing
			local phase = math.clamp(progress * 1.14 - (i - 1) * 0.045, 0, 1)
			local drop = math.min(phase / 0.29, 1)
			local settle = math.clamp((phase - 0.29) / 0.23, 0, 1)
			local windup = math.clamp((phase - 0.48) / 0.52, 0, 1)
			local impact = math.exp(-settle * 5) * math.sin(settle * math.pi * 2)
			local y = -210 * (1 - drop ^ 2) - 29 * impact - 24 * windup ^ 4
			local squeeze = 0.12 * windup ^ 2 - impact * 0.13
			local roll = 13 * (1 - drop) * (if i % 2 == 0 then 1 else -1)
				+ math.sin(elapsed * (18 + 16 * windup) - i * 0.8) * windup ^ 2 * 20
			presentation.pose(
				model,
				x,
				y,
				eggSize * (1 + squeeze),
				-0.18 + elapsed * 0.55,
				math.rad(roll)
			)
			for n, bolt in cracks[i] do
				local offset = Vector2.new(n * 12 - 37, (n % 2) * 6 - 4)
				local angle = math.rad(-roll)
				local scaled = Vector2.new(
					offset.X * math.cos(angle) - offset.Y * math.sin(angle),
					offset.X * math.sin(angle) + offset.Y * math.cos(angle)
				)
				bolt.Position = at(0.5, x + scaled.X, 0.43, y + scaled.Y)
				bolt.Rotation = -roll + (if n % 2 == 0 then 28 else -23)
				bolt.BackgroundTransparency = if windup > 0.21 + n * 0.12 then 0.08 else 1
			end
			for n, mote in orbits[i] do
				local angle = elapsed * (4 + 6 * progress) + n * 6.283 / #orbits[i]
				local radius = eggSize * (0.5 - progress * 0.14)
				mote.Position =
					at(0.5, x + math.cos(angle) * radius, 0.43, math.sin(angle) * radius * 0.49 + y)
				mote.Rotation = math.deg(angle)
			end
		end
		RunService.RenderStepped:Wait()
	end
	local lastTap = advance
	if rare then
		flood(stage, tint, secret)
		Assets.playSound("sfx_reveal_rare")
	end
	local flash = Ui.layer(stage, "CrackLight", UDim2.new(), UDim2.fromScale(1, 1))
	flash.BackgroundColor3 = tint:Lerp(color.text, 0.55)
	flash.BackgroundTransparency = if rare then 0.46 else 0.73
	flash.ZIndex = 8
	tween(flash, 0.26, { BackgroundTransparency = 1 })

	header.Text = if rare then string.upper(best.rarity) .. "!" else "HATCHED!"
	header.TextColor3 = if rare then tint else color.text
	header.Size = size(600, 64)
	if rare then
		-- Rarity banner plate with spinning rays behind it, then the word letter by letter.
		local word = string.upper(best.rarity) .. "!"
		local letters = utf8.len(word) or #word
		local width = letters * 39 + 48
		StudMotion.rays(stage, at(0.5, 0, 0, 56), 520, tint:Lerp(color.text, 0.5), 0.45, 3)
		local banner = Ui.layer(stage, "RarityBanner", at(0.5, -width / 2, 0, 16), size(width, 80))
		banner.ZIndex = 4
		banner.Rotation = -3
		Ui.plate(banner, if secret then "Rainbow" else Theme.rarityVariant(best.rarity), true, 14)
		StudMotion.pop(banner, 0.4)
		header.Text = ""
		for i, codepoint in utf8.codes(word) do
			local letter = Ui.text(
				stage,
				"RevealLetter" .. i,
				utf8.char(codepoint),
				at(0.5, (i - 1) * 39 - (letters * 39) / 2, 0, 22),
				size(39, 69),
				59
			)
			letter.ZIndex = 5
			letter.TextColor3 = if secret then Ui.rainbow[(i - 1) % #Ui.rainbow + 1] else color.text
			letter.Visible = false
			task.delay((i - 1) * 0.04, function()
				if letter.Parent then
					letter.Visible = true
					Ui.pop(letter)
					hop(letter, 0.3 + i * 0.05)
				end
			end)
		end
	else
		Ui.pop(header)
	end

	for i, result in batch.results do
		if i > 1 and advance == lastTap then
			task.wait(if fast then 0.12 else 0.17)
		end
		local x = (i - (count + 1) / 2) * spacing
		eggs[i].model:Destroy()
		for _, bolt in cracks[i] do
			bolt:Destroy()
		end
		local resultTint = Ui.rarity(result.rarity)
		crackRays(stage, x, resultTint, result.reveal)
		presentation.burst(x, resultTint, result.reveal)
		presentation.pose(rewards[i], x, 16, rewardSize * 0.58, -0.3, 0)
		local plaque = Ui.layer(
			stage,
			"Result",
			-- 3x plaques use most of the 230 spacing so long names fit on one line.
			at(0.5, x - (if count == 1 then 150 else 107), 0.73, 5),
			size(if count == 1 then 300 else 214, 68)
		)
		plaque.BackgroundTransparency = 0
		plaque.ZIndex = 6
		Ui.plate(
			plaque,
			if result.rarity == "Secret" then "Rainbow" else Theme.rarityVariant(result.rarity),
			true,
			12
		)
		Ui.text(plaque, "Name", string.upper(result.name), size(6, 5), UDim2.new(1, -12, 0, 27), 22)
		Ui.text(
			plaque,
			"Details",
			`{string.upper(result.rarity)} - +{Ui.short(result.power)} POWER`,
			size(6, 33),
			UDim2.new(1, -12, 0, 22),
			17
		)
		Ui.pop(plaque)
		for n, mote in orbits[i] do
			local angle = n * 6.283 / #orbits[i]
			tween(mote, 0.6, {
				Position = at(0.5, x + math.cos(angle) * 170, 0.43, math.sin(angle) * 101),
				BackgroundTransparency = 1,
				Rotation = mote.Rotation + 135,
			})
		end
	end
	if rare and not batch.gift then
		local chance = (egg.odds :: { [string]: number })[best.rarity]
		if chance and chance > 0 then
			local odds = Ui.text(
				stage,
				"Odds",
				`{Ui.short(chance * 100)}% RARITY CHANCE`,
				at(0.5, -185, 0, 89),
				size(370, 24),
				16
			)
			odds.ZIndex = 5
		end
	end
	hint.Text = "TAP TO CONTINUE"
	StudMotion.blink(hint)
	start = os.clock()
	while advance == lastTap and os.clock() - start < hold do
		local elapsed = os.clock() - start
		for i, actor in rewards do
			local x = (i - (count + 1) / 2) * spacing
			local entry = math.exp(-elapsed * 9)
			local scale = 1 - 0.42 * entry + math.sin(elapsed * 19) * entry * 0.21
			local y = 28 * entry - math.sin(elapsed * 12) * entry * 31 + math.sin(elapsed * 4) * 6
			presentation.pose(
				actor,
				x,
				y,
				rewardSize * scale,
				elapsed * 1.12 - 0.3,
				math.sin(elapsed * 3) * 0.065
			)
		end
		RunService.RenderStepped:Wait()
	end
	presentation.close()
	closePresentation = nil
	stage:Destroy()
end

function HatchAnimation.enqueue(
	egg: number,
	results: { Result },
	stopAuto: (() -> ())?,
	gift: number?
)
	if #results == 0 or not Balance.eggs[egg] then
		return
	end
	if not results[1].reveal and #queue >= 2 then
		local containsRare = false
		for _, result in results do
			containsRare = containsRare or result.reveal
		end
		if not containsRare then
			return
		end
	end
	table.insert(queue, { egg = egg, results = results, stopAuto = stopAuto, gift = gift })
	if running then
		return
	end
	running = true
	task.spawn(function()
		Ui.setCinematic(true)
		while #queue > 0 do
			local batch = assert(table.remove(queue, 1))
			local ok, problem = pcall(play, batch)
			if not ok then
				if closePresentation then
					closePresentation()
					closePresentation = nil
				end
				warn("[HatchAnimation]", problem)
				for _, name in { "HatchSequence", "ui_reveal_legendary", "ui_reveal_secret" } do
					local stale = Ui.menuRoot():FindFirstChild(name)
					if stale then
						stale:Destroy()
					end
				end
			end
		end
		Ui.setCinematic(false)
		running = false
	end)
end

return HatchAnimation
