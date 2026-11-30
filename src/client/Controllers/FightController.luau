--!strict
-- FightController: draws YOUR units, your health bar and your aura.
--
-- Units exist only on this client (other players never see them). The server
-- moves them (Core/Chase) and sends a small snapshot every tick; this file
-- draws them interpGap seconds in the past, blending the two snapshots around
-- that moment. The server judges hits against that same moment, so a unit
-- touches you when it looks like it does.
--
-- A unit about to lunge winds up: it glows, leans back, shakes, and a strip
-- on the ground shows where it will dash. The strip follows you, then turns
-- bright when the aim locks; step out of it then to dodge.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Assets = require(Shared.Assets)
local Net = require(Shared.Net)
local Chase = require(Shared.Core.Chase)

local Ui = require(script.Parent.Parent.Ui)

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
}

type View = {
	info: any,
	units: { UnitView },
	folder: Folder,
	aura: BasePart?,
	remaining: number,
	cashSign: TextLabel?,
	cashSignOriginal: string?,
	auraFx: Instance?, -- the real fx_infect_aura on the character, if delivered
	snaps: { Chase.Snapshot }, -- oldest first
}

local MAX_SNAPS = 12
local WINDUP_COLOR = Color3.fromRGB(255, 70, 50)
local LOCKED_COLOR = Color3.fromRGB(255, 225, 120)

local current: View? = nil
local healthPanel: GuiObject
local healthFill: Frame
local healthPercent: TextLabel
local objective: TextLabel

local function musicFor(zone: number?): string
	if not zone then
		return "music_hub"
	elseif zone <= 7 then
		return "music_zone_early"
	elseif zone <= 14 then
		return "music_zone_mid"
	end
	return "music_zone_late"
end

local function root(): BasePart?
	local c = player.Character
	local r = c and c:FindFirstChild("HumanoidRootPart")
	return if r and r:IsA("BasePart") then r else nil
end

local function clear()
	objective.Text = ""

	if current then
		if current.cashSign and current.cashSignOriginal then
			current.cashSign.Text = current.cashSignOriginal
		end
		current.folder:Destroy()
		-- The real aura effect lives on the character, not in the folder.
		if current.auraFx then
			current.auraFx:Destroy()
		end
		current = nil
	end
	healthPanel.Visible = false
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
	local frame = Ui.panel("ui_enemy_bar", UDim2.new(), UDim2.fromScale(1, 1), gui)
	local fill = Ui.bar(
		frame,
		"Bar",
		UDim2.fromOffset(1, 1),
		UDim2.new(1, -2, 1, -2),
		Color3.fromRGB(230, 70, 70)
	)
	gui.Parent = part or model
	return fill
end

-- Always show the gameplay footprint, even when cosmetic effects are equipped.
local function makeAura(radius: number, parent: Instance): (BasePart, Instance?)
	local r = root()
	local fx = if r and Assets.isReal("fx_infect_aura")
		then Assets.playEffect("fx_infect_aura", r, 1e9, true)
		else nil
	local disc = Instance.new("Part")
	disc.Name = "AuraRange"
	disc.Shape = Enum.PartType.Cylinder
	disc.Size = Vector3.new(0.2, radius * 2, radius * 2)
	disc.Anchored = true
	disc.CanCollide = false
	disc.CanTouch = false
	disc.CanQuery = false
	disc.Transparency = 0.75
	disc.Color = Color3.fromRGB(110, 220, 120)
	disc.Material = Enum.Material.Neon
	disc.Parent = parent
	return disc, fx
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
	local risk = if view.info.stake > 0
		then `  ·  {Ui.short(view.info.stake)} coins at risk`
		else ""
	local enemies = if view.remaining == 1 then "enemy" else "enemies"
	objective.Text = `{view.remaining} {enemies} left{risk}`
end

local function onStart(info: any)
	clear()
	local folder = Instance.new("Folder")
	folder.Name = "MyUnits"
	folder.Parent = workspace
	local view: View = {
		info = info,
		units = {},
		folder = folder,
		aura = nil,
		remaining = #info.units,
		auraFx = nil,
		snaps = {},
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
		model.Parent = folder
		model:PivotTo(CFrame.new(0, -500, 0)) -- out of sight until the first snapshot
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
		}
	end
	view.aura, view.auraFx = makeAura(info.auraRadius, folder)
	current = view
	showObjective(view)
	healthPanel.Visible = true
	healthFill.Size = UDim2.fromScale(1, 1)
	healthPercent.Text = "100%"
	Ui.text(
		healthPanel,
		"Value",
		string.upper(`Zone {info.zone}: {info.name}`),
		UDim2.fromOffset(4, 1),
		UDim2.new(1, -8, 0, 25),
		18
	)
	-- The zone's name across the screen as the player comes through the gate.
	Ui.announce(
		string.upper(`Zone {info.zone}: {info.name}`),
		if info.finalZone
			then "The final zone. Infect every enemy!"
			else "Infect every enemy to open the next gate",
		Ui.colors.yellow,
		2
	)
	Assets.playMusic(musicFor(info.zone))
end

local function onUpdate(health: number, unitHealth: { number })
	local v = current
	if not v then
		return
	end
	local fraction = math.clamp(health / v.info.maxHealth, 0, 1)
	healthFill.Size = UDim2.fromScale(fraction, 1)
	healthPercent.Text = `{math.round(fraction * 100)}%`
	for i, hp in unitHealth do
		local u = v.units[i]
		if u then
			u.fill.Size = UDim2.fromScale(math.clamp(hp / u.maxHealth, 0, 1), 1)
		end
	end
end

local function onEvent(kind: string, arg: any)
	local v = current
	if kind == "infected" and v then
		local u = v.units[arg]
		if u and not u.infected then
			u.infected = true
			v.remaining -= 1
			showObjective(v)
			if u.model.PrimaryPart then
				Assets.playEffect("fx_unit_infected", u.model.PrimaryPart)
			end
			u.strip.Transparency = 1
			u.highlight.Enabled = false
			task.delay(0.2, function()
				u.model:Destroy()
			end)
		end
	elseif kind == "hit" then
		local r = root()
		if r then
			Assets.playEffect("fx_collision_hit", r)
			Assets.playSound("sfx_hit", r)
		end
	elseif kind == "banked" then
		Ui.announce(`+{Ui.short(arg)} COINS`, "BANKED", Ui.colors.yellow)
	elseif kind == "disinfected" and arg == 0 then
		Ui.announce("DISINFECTED!", "Back to the start of the zone", Ui.colors.red)
	elseif kind == "cleared" and v then
		if v.aura then
			v.aura:Destroy()
			v.aura = nil
		end
		if v.auraFx then
			v.auraFx:Destroy()
			v.auraFx = nil
		end
		Assets.playSound("sfx_zone_clear")
		local payout = Ui.short(arg)
		local world = workspace:FindFirstChild("World")
		local arena = world and world:FindFirstChild(string.format("Zone%02d", v.info.zone))
		local sign = arena and arena:FindFirstChild("CashOutSign")
		local label = sign and sign:FindFirstChildWhichIsA("TextLabel", true)
		if label then
			v.cashSign = label
			v.cashSignOriginal = label.Text
			label.Text = `CASH OUT\n{payout} COINS`
		end
		objective.Text = if v.info.finalZone
			then `Step onto the gold pad to cash out {payout} coins.`
			else `Cash out {payout} coins on the gold pad, or risk them in the next zone.`
		Ui.brickBurst(
			Ui.root(),
			UDim2.fromScale(0.5, 0.46),
			{ Ui.colors.green, Ui.colors.lime },
			10
		)
		Ui.announce(
			`ZONE {v.info.zone} CLEARED!`,
			`+{payout} COINS READY TO CASH OUT`,
			Ui.colors.green,
			2.2
		)
	end
end

local function onUnits(buf: unknown)
	local v = current
	if not v or typeof(buf) ~= "buffer" then
		return
	end
	local snap = Chase.decode(buf)
	if not snap or snap.t < v.info.start then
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
		Vector3.new(mid.X, groundY + 0.08, mid.Z),
		Vector3.new(mid.X, groundY + 0.08, mid.Z) + aim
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
	local aura2 = info.auraRadius * info.auraRadius
	for i, u in v.units do
		local ua, ub = a.units[i], b.units[i]
		if u.infected or not ua or not ub then
			continue
		end
		-- The mode as of the older snapshot; remember when it began.
		local changed = ua.mode ~= u.mode
		if changed then
			u.mode = ua.mode
			u.modeAt = a.t
			if ua.mode == "windup" then
				local primary = u.model.PrimaryPart
				if primary then
					Assets.playEffect("fx_unit_windup", primary, u.windup)
					Assets.playSound("sfx_unit_windup", primary)
				end
			end
		end
		local x = ua.x + (ub.x - ua.x) * f
		local z = ua.z + (ub.z - ua.z) * f
		local pos = Vector3.new(center.X + x, center.Y + u.height / 2, center.Z + z)
		local aim = Vector3.new(ub.aimX, 0, ub.aimZ)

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
		if changed and u.mode == "lunge" and u.model.PrimaryPart then
			Assets.playEffect(info.attackFxId, u.model.PrimaryPart, 0.85, true)
		end

		if r then
			local dx, dz = r.Position.X - pos.X, r.Position.Z - pos.Z
			if dx * dx + dz * dz <= aura2 then
				draining = true
			end
		end
	end
	if v.aura and r then
		v.aura.Transparency = if draining then 0.59 else 0.78
		v.aura.CFrame = CFrame.new(r.Position.X, center.Y + 0.15, r.Position.Z)
			* CFrame.Angles(0, 0, math.pi / 2)
	end
	if draining and os.clock() - lastTick > 0.5 then
		lastTick = os.clock()
		Assets.playSound("sfx_infect_tick")
	end
end

function FightController.start()
	objective = Ui.text(
		Ui.root(),
		"FightObjective",
		"",
		UDim2.new(0.5, -256, 0, 121),
		UDim2.fromOffset(512, 28),
		19
	)
	-- HUD health track, bottom centre as in HTML screen 01.
	healthPanel = Ui.panel("ui_health_bar", UDim2.new(0.5, -133, 1, -71), UDim2.fromOffset(266, 50))
	healthFill =
		Ui.bar(healthPanel, "Bar", UDim2.fromOffset(8, 26), UDim2.new(1, -16, 0, 18), Ui.colors.red)
	healthPercent =
		Ui.text(healthPanel, "Percent", "", UDim2.fromOffset(8, 24), UDim2.new(1, -16, 0, 21), 15)
	healthPanel.Visible = false

	Ui.button(
		healthPanel,
		"Leave",
		"Exit run",
		UDim2.new(1, 13, 0, 5),
		UDim2.fromOffset(92, 52),
		function()
			Net.send("LeaveZone")
		end,
		Ui.colors.red
	)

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
			clear()
			Assets.playMusic(musicFor(nil))
		end)
	end

	Assets.playMusic(musicFor(nil))
	RunService.RenderStepped:Connect(render)
end

return FightController
