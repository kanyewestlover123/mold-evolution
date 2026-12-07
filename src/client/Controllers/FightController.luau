--!strict
-- FightController: draws YOUR units, your health bar and your aura.
--
-- Units exist only on this client (other players never see them). The server
-- moves them (Core/Chase) and sends a small snapshot every tick; this file
-- draws them interpDelay seconds in the past, blending the two snapshots around
-- that moment. The server judges hits against that same moment, so a unit
-- touches you when it looks like it does.
--
-- A unit about to lunge winds up: it glows, leans back, shakes, and a strip
-- on the ground shows where it will dash. The strip follows you, then turns
-- bright when the aim locks; step out of it then to dodge.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Assets = require(Shared.Assets)
local Net = require(Shared.Net)
local Aura = require(Shared.Core.Aura)
local Chase = require(Shared.Core.Chase)
local Worlds = require(Shared.Core.Worlds)

local Effects = require(script.Parent.Parent.MoldEffects)
local Ui = require(script.Parent.Parent.Ui)
local Theme = require(script.Parent.Parent.Theme)
local HudView = require(script.Parent.Parent.HudView)
local FightUi = require(script.Parent.Parent.FightUi)
local StudMotion = require(script.Parent.Parent.StudMotion)
local StudStyle = require(Shared.StudStyle)
local SignText = require(Shared.SignText)

local FightController = {}

local player = Players.LocalPlayer

type UnitView = {
	model: Model,
	fill: Frame,
	maxHealth: number,
	height: number,
	radius: number,
	windup: number,
	lungeDistance: number,
	infected: boolean,
	mode: Chase.Mode,
	modeAt: number, -- snapshot time the current mode was first seen
	facing: Vector3,
	last: Vector3?,
	highlight: Highlight,
	strip: BasePart,
	infection: Highlight, -- coats the unit in the mold's colour as it drains
	scale: number, -- model scale at spawn, for the infected shrink
}

type View = {
	info: any,
	units: { UnitView },
	folder: Folder,
	remaining: number,
	cashSign: BillboardGui?,
	cashSignOriginal: string?,
	snaps: { Chase.Snapshot }, -- oldest first
}

local MAX_SNAPS = 12
local WINDUP_COLOR = Color3.fromRGB(255, 70, 50)
local LOCKED_COLOR = Color3.fromRGB(255, 225, 120)

local current: View? = nil
local healthPanel: GuiObject
local healthFill: Frame
local healthPercent: TextLabel
local objectivePanel: Frame
local shownHealth: number? = nil -- last health drawn, to spot hits
local objective: TextLabel
local zoneTitle: TextLabel

-- By the zone's place in its own world, so World 2 runs early, mid and late too.
local function musicFor(zone: number?): string
	local step = zone and (Worlds.zoneInWorld(zone) or zone)
	if not step then
		return "music_hub"
	elseif step <= 7 then
		return "music_zone_early"
	elseif step <= 14 then
		return "music_zone_mid"
	end
	return "music_zone_late"
end

local function root(): BasePart?
	local c = player.Character
	local r = c and c:FindFirstChild("HumanoidRootPart")
	return if r and r:IsA("BasePart") then r else nil
end

local at, size = UDim2.new, UDim2.fromOffset
local color = Ui.colors

local function clear()
	objectivePanel.Visible = false
	Effects.auraContact = false

	if current then
		if current.cashSign and current.cashSignOriginal then
			SignText.setLine(current.cashSign, "Detail1", current.cashSignOriginal)
			SignText.setState(current.cashSign, false)
		end
		current.folder:Destroy()
		current = nil
	end
	healthPanel.Visible = false
	shownHealth = nil
end

-- Lime when full, gold at half, red when nearly disinfected.
local function healthVariant(fraction: number): string
	if fraction > 0.5 then
		return "Lime"
	elseif fraction > 0.25 then
		return "Gold"
	end
	return "Red"
end

local function drawHealth(health: number, maxHealth: number)
	local fraction = math.clamp(health / maxHealth, 0, 1)
	healthFill.Size = UDim2.fromScale(fraction, 1)
	StudStyle.setBarVariant(healthFill, healthVariant(fraction))
	healthPercent.Text = `{math.ceil(health)} / {maxHealth} HP`
	local previous = shownHealth
	shownHealth = health
	if previous and health < previous - 0.01 then
		-- A hit: the panel flashes red, shakes, and "-N" pops off the bar.
		healthPanel.BackgroundColor3 = color.red
		TweenService:Create(healthPanel, TweenInfo.new(0.45), {
			BackgroundColor3 = Color3.fromHex("2B2B2B"),
		}):Play()
		StudMotion.shake(healthPanel)
		StudMotion.floatText(
			healthPanel,
			`-{math.ceil(previous - health)}`,
			at(fraction, 0, 0, -6),
			size(80, 26),
			color.red,
			function(label)
				Theme.type(label, 24)
			end
		).Name =
			"DamagePop"
	end
end

local function enemyBar(model: Model): Frame
	local part = model.PrimaryPart
	local gui = Instance.new("BillboardGui")
	gui.Name = "EnemyBar"
	-- Sized in studs (scale), so the bar matches the unit at any distance.
	-- Not AlwaysOnTop: in playtest captures AlwaysOnTop bars did not render.
	local width = if part then part.Size.X * 1.2 else 4
	gui.Size = UDim2.fromScale(width, 0.5)
	gui.StudsOffset = Vector3.new(0, (if part then part.Size.Y / 2 else 2) + 0.6, 0)
	gui.AlwaysOnTop = false
	gui.LightInfluence = 0
	local fill = Ui.bar(gui, "Bar", UDim2.new(), UDim2.fromScale(1, 1), color.red)
	gui.Parent = part or model
	return fill
end

-- The ground strip that shows where a winding-up unit will dash.
local function makeStrip(parent: Instance): BasePart
	local strip = Instance.new("Part")
	strip.Name = "LungeTelegraph"
	strip.Anchored = true
	strip.CanCollide = false
	strip.CanTouch = false
	strip.CanQuery = false
	strip.CastShadow = false
	strip.Material = Enum.Material.Neon
	strip.Color = WINDUP_COLOR
	strip.Transparency = 1
	strip.Size = Vector3.new(1, 0.12, 1)
	strip.Parent = parent
	return strip
end

local function makeHighlight(model: Model): Highlight
	local h = Instance.new("Highlight")
	h.Name = "WindupGlow"
	h.Adornee = model
	h.FillColor = WINDUP_COLOR
	h.OutlineColor = Color3.new(1, 1, 1)
	h.DepthMode = Enum.HighlightDepthMode.Occluded
	h.Enabled = false
	h.Parent = model
	return h
end

local function showObjective(view: View)
	local risk = if view.info.stake > 0 then `\n{Ui.short(view.info.stake)} COINS AT RISK` else ""
	local target = if view.remaining == 1 then "ENEMY" else "ENEMIES"
	objective.Text = `{view.remaining} {target} LEFT{risk}`
	objective.TextColor3 = color.text
end

local function onStart(info: any)
	FightUi.dismiss()
	clear()
	local folder = Instance.new("Folder")
	folder.Name = "MyUnits"
	folder.Parent = workspace
	local initial = Chase.decode(info.initialSnapshot)
	local view: View = {
		info = info,
		units = {},
		folder = folder,
		remaining = #info.units,
		snaps = if initial then { initial } else {},
	}
	for i, u in info.units do
		local model = Assets.get(u.id)
		for _, item in model:GetDescendants() do
			if item:IsA("BillboardGui") and item.Name == "PlaceholderLabel" then
				item.Enabled = false
			end
		end
		model.Name = `{u.id}_{i}`
		for _, p in model:GetDescendants() do
			if p:IsA("BasePart") then
				p.Anchored = true
				p.CanCollide = false
				p.CanTouch = false
			end
		end
		if model.PrimaryPart then
			-- Lives with the unit; the fight folder takes it away.
			Assets.playEffect(info.attackFxId, model.PrimaryPart, math.huge)
		end
		local infection = Instance.new("Highlight")
		infection.Name = "InfectionCoating"
		infection.DepthMode = Enum.HighlightDepthMode.Occluded
		infection.FillTransparency = 1
		infection.OutlineTransparency = 1
		infection.Parent = model
		view.units[i] = {
			model = model,
			fill = enemyBar(model),
			maxHealth = u.maxHealth,
			height = model:GetExtentsSize().Y,
			radius = u.radius,
			windup = u.windup,
			lungeDistance = u.lungeDistance,
			infected = false,
			mode = "patrol",
			modeAt = 0,
			facing = Vector3.new(0, 0, 1),
			last = nil,
			highlight = makeHighlight(model),
			strip = makeStrip(folder),
			infection = infection,
			scale = model:GetScale(),
		}
		local spawn = initial and initial.units[i]
		if spawn then
			model:PivotTo(
				CFrame.new(info.center + Vector3.new(spawn.x, view.units[i].height / 2, spawn.z))
			)
		end
		model.Parent = folder
	end
	current = view
	showObjective(view)
	objectivePanel.Visible = true
	healthPanel.Visible = true
	drawHealth(info.maxHealth, info.maxHealth)
	zoneTitle.Text = `ZONE {info.zone} - {string.upper(info.name)}`
	Assets.playMusic(musicFor(info.zone))
end

local function onUpdate(health: number, unitHealth: { number })
	local v = current
	if not v then
		return
	end
	drawHealth(health, v.info.maxHealth)
	local tint = Effects.tint(player.Character)
	for i, hp in unitHealth do
		local u = v.units[i]
		if u and not u.infected then
			local unitFraction = math.clamp(hp / u.maxHealth, 0, 1)
			u.fill.Size = UDim2.fromScale(unitFraction, 1)
			u.infection.FillColor = tint
			u.infection.OutlineColor = tint
			u.infection.FillTransparency = 0.99 - (1 - unitFraction) * 0.58
			u.infection.OutlineTransparency = if unitFraction == 1
				then 1
				else 0.24 + unitFraction * 0.55
		end
	end
end

local function onEvent(kind: string, arg: any)
	local v = current
	if kind == "infected" and v then
		local u = v.units[arg]
		if u and not u.infected then
			u.infected = true
			u.strip:Destroy()
			u.highlight.Enabled = false
			v.remaining -= 1
			showObjective(v)
			local origin = u.model:GetPivot().Position
			local tint = Effects.tint(player.Character)
			u.infection.FillColor = tint
			u.infection.OutlineColor = tint
			u.infection.FillTransparency = 0.08
			u.infection.OutlineTransparency = 0
			if u.fill.Parent and u.fill.Parent:IsA("GuiObject") then
				u.fill.Parent.Visible = false
			end
			Effects.burst(origin, tint, 19, math.max(5, u.height * 1.25), v.folder)
			Effects.wave(
				Vector3.new(origin.X, v.info.center.Y + 0.2, origin.Z),
				tint,
				math.max(4, u.height),
				v.folder
			)
			task.spawn(function()
				local start = os.clock()
				local pivot = u.model:GetPivot()
				while u.model.Parent do
					local time = (os.clock() - start) / 0.42
					if time >= 1 then
						u.model:Destroy()
						break
					end
					local scale = if time < 0.25
						then 1 + time * 0.9
						else 1.225 * (1 - ((time - 0.25) / 0.75) ^ 1.6)
					u.model:ScaleTo(math.max(0.03, scale * u.scale))
					u.model:PivotTo(
						pivot
							* CFrame.new(0, time * 2, 0)
							* CFrame.Angles(time * 0.45, time * 0.8, -time * 0.7)
					)
					RunService.RenderStepped:Wait()
				end
			end)
		end
	elseif kind == "hit" then
		local r = root()
		if r then
			Assets.playEffect("fx_collision_hit", r)
			Assets.playSound("sfx_hit", r)
		end
	elseif kind == "disinfected" then
		FightUi.disinfected(arg)
	elseif kind == "cleared" and v then
		Assets.playSound("sfx_zone_clear")
		local payout = Ui.short(arg)
		local world = workspace:FindFirstChild("World")
		local arena = world and world:FindFirstChild(string.format("Zone%02d", v.info.zone))
		local sign = arena and arena:FindFirstChild("CashOutSign")
		local board = SignText.find(sign)
		local detail = board and board:FindFirstChild("Detail1")
		if board and detail and detail:IsA("TextLabel") then
			v.cashSign = board
			v.cashSignOriginal = detail.Text
			SignText.setLine(board, "Detail1", `{payout} COINS`)
			SignText.setState(board, true)
		end
		objective.Text = if v.info.finalZone
			then `CASH OUT TO BANK {payout} COINS`
			else `CASH OUT {payout} COINS\nOR ENTER THE NEXT ZONE`
		objective.TextColor3 = color.yellow
	end
end

local function onUnits(buf: unknown)
	local v = current
	if not v or typeof(buf) ~= "buffer" then
		return
	end
	local snap = Chase.decode(buf)
	if not snap or snap.t < v.info.start or #snap.units ~= #v.units then
		return -- malformed, or left over from an earlier fight
	end
	local snaps = v.snaps
	local newest = snaps[#snaps]
	if newest and snap.t <= newest.t then
		return -- unreliable: late or duplicate
	end
	table.insert(snaps, snap)
	if #snaps > MAX_SNAPS then
		table.remove(snaps, 1)
	end
end

-- The two snapshots around time t and the blend between them.
local function bracket(
	snaps: { Chase.Snapshot },
	t: number
): (Chase.Snapshot?, Chase.Snapshot?, number)
	local n = #snaps
	if n == 0 then
		return nil, nil, 0
	end
	if t >= snaps[n].t then
		return snaps[n], snaps[n], 0 -- no newer data yet: hold the newest
	end
	for k = n - 1, 1, -1 do
		local a, b = snaps[k], snaps[k + 1]
		if a.t <= t then
			return a, b, math.clamp((t - a.t) / (b.t - a.t), 0, 1)
		end
	end
	return snaps[1], snaps[1], 0
end

local function hideTelegraph(u: UnitView)
	u.highlight.Enabled = false
	u.strip.Transparency = 1
end

local function drawWindup(
	u: UnitView,
	info: any,
	pos: Vector3,
	aim: Vector3,
	t: number,
	groundY: number
): Vector3
	local elapsed = math.max(0, t - u.modeAt)
	local f = math.clamp(elapsed / math.max(u.windup, 0.05), 0, 1)
	local locked = elapsed >= u.windup - info.aimLock
	-- Glow that pulses faster as the lunge gets close.
	u.highlight.Enabled = true
	local pulse = 0.5 + 0.5 * math.sin(elapsed * (10 + 22 * f))
	u.highlight.FillTransparency = 0.75 - 0.4 * f - 0.15 * pulse
	u.highlight.OutlineTransparency = if locked then 0 else 0.5
	u.highlight.FillColor = if locked then LOCKED_COLOR else WINDUP_COLOR
	-- Strip from the unit's edge along the aim, as long as the dash.
	local length = u.lungeDistance + u.radius
	local mid = pos + aim * (length / 2)
	u.strip.Size = Vector3.new(u.radius * 2, 0.12, length)
	u.strip.CFrame = CFrame.lookAt(
		Vector3.new(mid.X, groundY + 0.16, mid.Z),
		Vector3.new(mid.X, groundY + 0.16, mid.Z) + aim
	)
	u.strip.Color = if locked then LOCKED_COLOR else WINDUP_COLOR
	u.strip.Transparency = if locked then 0.35 else 0.85 - 0.35 * f
	-- Lean back and shake: anticipation before the dash.
	local shake = 0.12 + 0.35 * f
	local jitter = Vector3.new(math.sin(elapsed * 61) * shake, 0, math.cos(elapsed * 47) * shake)
	return pos - aim * (0.9 * f) + jitter
end

local lastTick = 0

local function render()
	local v = current
	if not v then
		return
	end
	local info = v.info
	local t = workspace:GetServerTimeNow() - info.interpDelay
	local a, b, f = bracket(v.snaps, t)
	if not a or not b then
		return
	end
	local center: Vector3 = info.center
	local r = root()
	local draining = false
	local radius = Aura.radius(player.Character and player.Character:GetAttribute("MoldTier") or 1)
	for i, u in v.units do
		local ua, ub = a.units[i], b.units[i]
		if u.infected or not ua or not ub then
			continue
		end
		-- The mode as of the older snapshot; remember when it began.
		if ua.mode ~= u.mode then
			u.mode = ua.mode
			u.modeAt = a.t
		end
		local x = ua.x + (ub.x - ua.x) * f
		local z = ua.z + (ub.z - ua.z) * f
		local pos = Vector3.new(center.X + x, center.Y + u.height / 2, center.Z + z)
		local aim = Vector3.new(ua.aimX, 0, ua.aimZ)

		-- Face the aim while attacking, otherwise the way it is moving.
		if u.mode ~= "patrol" then
			u.facing = aim
		elseif u.last then
			local step = Vector3.new(pos.X - u.last.X, 0, pos.Z - u.last.Z)
			if step.Magnitude > 0.02 then
				u.facing = u.facing:Lerp(step.Unit, 0.25)
			end
		end
		u.last = pos

		local drawAt = pos
		if u.mode == "windup" then
			drawAt = drawWindup(u, info, pos, aim, t, center.Y)
		elseif u.mode == "lunge" then
			u.highlight.Enabled = true
			u.highlight.FillTransparency = 0.3
			u.strip.Transparency = math.min(1, u.strip.Transparency + 0.12)
		else
			hideTelegraph(u)
		end
		local look = if u.facing.Magnitude > 0.01 then u.facing.Unit else Vector3.new(0, 0, 1)
		u.model:PivotTo(CFrame.lookAt(drawAt, drawAt + look))

		if r then
			local dx, dz = r.Position.X - pos.X, r.Position.Z - pos.Z
			if Aura.overlaps(dx, dz, radius, u.radius) then
				draining = true
			end
		end
	end
	Effects.auraContact = draining
	if draining and os.clock() - lastTick > 0.5 then
		lastTick = os.clock()
		Assets.playSound("sfx_infect_tick")
	end
end

function FightController.start()
	local rootGui = Ui.root()
	local left = Enum.TextXAlignment.Left
	-- Left column, in the boosts' slot (the boosts hide during a run), so the
	-- middle of the arena stays clear.
	objectivePanel =
		HudView.plate(rootGui, "FightObjective", "Purple", size(12, 140), size(224, 70))
	objectivePanel.Visible = false
	zoneTitle = HudView.label(
		objectivePanel,
		"Zone",
		"",
		size(12, 6),
		size(200, 12),
		13,
		color.yellow,
		left
	)
	objective =
		HudView.label(objectivePanel, "Goal", "", size(12, 20), size(200, 44), 19, nil, left)
	objective.TextWrapped = true

	-- YOUR health only: green when full, yellow at half, red when nearly
	-- disinfected, so it never reads like the red enemy bars over the units.
	healthPanel = HudView.panel(rootGui, "ui_health_bar", at(0.5, -190, 1, -76), size(380, 66))
	healthPanel.Visible = false
	HudView.label(healthPanel, "Health", "YOUR HEALTH", size(14, 6), size(150, 14), 14, nil, left)
	healthFill = HudView.bar(healthPanel, "Bar", size(14, 26), size(250, 30), color.green)
	healthPercent =
		HudView.label(healthPanel, "Percent", "", size(14, 30), size(250, 22), 21, color.text)
	healthPercent.ZIndex = 5
	local _, leaveLabel = HudView.button(
		healthPanel,
		"Leave",
		"LEAVE",
		size(276, 8),
		size(92, 50),
		function()
			Net.send("LeaveZone")
		end,
		color.red
	)
	Theme.type(leaveLabel, 25)

	local s = Net.client("FightStart")
	if s then
		s.OnClientEvent:Connect(onStart)
	end
	local u = Net.client("FightUpdate")
	if u then
		u.OnClientEvent:Connect(onUpdate)
	end
	local units = Net.clientUnreliable("FightUnits")
	if units then
		units.OnClientEvent:Connect(onUnits)
	end
	local e = Net.client("FightEvent")
	if e then
		e.OnClientEvent:Connect(onEvent)
	end
	local f = Net.client("FightEnd")
	if f then
		f.OnClientEvent:Connect(function()
			FightUi.onFightEnd()
			clear()
			Assets.playMusic(musicFor(nil))
		end)
	end

	Assets.playMusic(musicFor(nil))
	RunService.RenderStepped:Connect(render)
end

return FightController
