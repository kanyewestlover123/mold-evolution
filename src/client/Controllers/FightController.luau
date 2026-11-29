--!strict
-- FightController: draws YOUR units, your health bar and your aura.
--
-- Units exist only on this client (other players never see them). Their
-- positions come from Core/Patterns with the shared server clock, the same
-- maths the server uses for collisions, so nothing is streamed. The server
-- sends unit health and events; this file only displays them.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Assets = require(Shared.Assets)
local Net = require(Shared.Net)
local Patterns = require(Shared.Core.Patterns)

local Ui = require(script.Parent.Parent.Ui)

local FightController = {}

local player = Players.LocalPlayer

type UnitView = {
	model: Model,
	fill: Frame,
	maxHealth: number,
	speed: number,
	height: number,
	infected: boolean,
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
}

local current: View? = nil
local healthPanel: GuiObject
local healthFill: Frame
local healthPercent: TextLabel
local overlay: GuiObject? = nil
local objective: TextLabel
local leaveButton: TextButton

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

local function showOverlay(id: string, text: string, seconds: number)
	if overlay then
		overlay:Destroy()
	end
	local o = Ui.panel(id, UDim2.new(0.5, -235, 0.39, -44), UDim2.fromOffset(470, 100))
	o.ZIndex = 20
	local title, message = text:match("^(.-)!(.*)$")
	Ui.text(
		o,
		"Value",
		string.upper(title or text) .. "!",
		UDim2.fromOffset(12, 5),
		UDim2.new(1, -24, 0, 48),
		34
	)
	Ui.text(o, "Detail", message or "", UDim2.fromOffset(12, 52), UDim2.new(1, -24, 0, 33), 20)
	Ui.pop(o)
	overlay = o
	task.delay(seconds, function()
		if overlay == o then
			o:Destroy()
			overlay = nil
		end
	end)
end

local function clear()
	if overlay then
		overlay:Destroy()
		overlay = nil
	end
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
		then Assets.playEffect("fx_infect_aura", r, 1e9)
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

local function showObjective(view: View)
	local risk = if view.info.stake > 0
		then `  ·  {Ui.short(view.info.stake)} coins at risk`
		else ""
	objective.Text = `Aura attacks automatically  ·  {view.remaining} enemies left{risk}`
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
		if model.PrimaryPart then
			Assets.playEffect(info.attackFxId, model.PrimaryPart, 1e9)
		end
		view.units[i] = {
			model = model,
			fill = enemyBar(model),
			maxHealth = u.maxHealth,
			speed = u.speed,
			height = model:GetExtentsSize().Y,
			infected = false,
		}
	end
	view.aura, view.auraFx = makeAura(info.auraRadius, folder)
	current = view
	leaveButton.Text = "Exit run"
	showObjective(view)
	healthPanel.Visible = true
	healthFill.Size = UDim2.fromScale(1, 1)
	healthPercent.Text = "100%"
	Ui.text(
		healthPanel,
		"Value",
		string.upper(`{info.zone} · {info.name}`),
		UDim2.fromOffset(4, 1),
		UDim2.new(1, -8, 0, 25),
		18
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
	elseif kind == "disinfected" and arg == 0 then
		showOverlay("ui_disinfected", "Disinfected! Back to the entrance.", 2)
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
			then `Step onto Cash Out to bank {payout} coins.`
			else `Bank {payout} coins on the gold pad or risk them in the next zone.`
		showOverlay(
			"ui_zone_cleared",
			`Zone {v.info.zone} cleared! {payout} coins ready to bank.`,
			2.5
		)
	end
end

local lastTick = 0

local function render()
	local v = current
	if not v then
		return
	end
	local info = v.info
	local t = workspace:GetServerTimeNow() - info.start
	local n = #v.units
	local center: Vector3 = info.center
	local r = root()
	local draining = false
	for i, u in v.units do
		if not u.infected then
			local x, z = Patterns.position(info.pattern, i, n, t, u.speed)
			local pos = Vector3.new(
				center.X + x * info.half,
				center.Y + u.height / 2,
				center.Z + z * info.half
			)
			u.model:PivotTo(CFrame.new(pos))
			if r then
				local dx, dz = r.Position.X - pos.X, r.Position.Z - pos.Z
				if dx * dx + dz * dz <= info.auraRadius * info.auraRadius then
					draining = true
				end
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
		UDim2.new(0.5, -256, 0, 80),
		UDim2.fromOffset(512, 32),
		20
	)
	healthPanel = Ui.panel("ui_health_bar", UDim2.new(0.5, -133, 1, -65), UDim2.fromOffset(266, 50))
	healthFill =
		Ui.bar(healthPanel, "Bar", UDim2.fromOffset(8, 26), UDim2.new(1, -16, 0, 18), Ui.colors.red)
	healthPercent =
		Ui.text(healthPanel, "Percent", "", UDim2.fromOffset(8, 24), UDim2.new(1, -16, 0, 21), 15)
	healthPanel.Visible = false

	leaveButton = Ui.button(
		healthPanel,
		"Leave",
		"Exit run",
		UDim2.new(1, 13, 0, 5),
		UDim2.fromOffset(92, 52),
		function()
			Net.send("LeaveZone")
		end
	)

	local s = Net.client("FightStart")
	if s then
		s.OnClientEvent:Connect(onStart)
	end
	local u = Net.client("FightUpdate")
	if u then
		u.OnClientEvent:Connect(onUpdate)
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
