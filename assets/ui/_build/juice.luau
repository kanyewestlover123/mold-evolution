--!strict
-- Juice: cosmetic motion for a Mold Evolution UI shell. Lives inside the shell, so it
-- runs only once the game clones the shell into the player's PlayerGui (LocalScripts
-- do not run in ReplicatedStorage or in world BillboardGuis, where the shell is just
-- static). Purely visual: it never touches the labels, bars or buttons the game adds.
-- Driven by attributes set on the shell's own decorations:
--   Pop (root)                 pop-in scale every time the shell becomes visible
--   SpinSpeed (deg/s)          spins a frame (sunburst rays, portal rings)
--   GradSpin (deg/s)           spins a UIGradient (rainbow strokes)
--   Shine (seconds)            sweeps a UIGradient highlight across, then rests
--   Pulse + PulseMin/PulseMax  breathes BackgroundTransparency (glows)
--   Breathe + Phase            scales a frame's size up and down (hearts, sparkles)
--   Bob (px) + Phase           floats a frame up and down (bubbles, crowns)

local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local root = script.Parent :: GuiObject

type Item = { inst: Instance, kind: string, a: number, b: number, c: number, base: any }
local items: { Item } = {}

for _, d in root:GetDescendants() do
	local spin = d:GetAttribute("SpinSpeed")
	if typeof(spin) == "number" and d:IsA("GuiObject") then
		table.insert(items, { inst = d, kind = "spin", a = spin, b = 0, c = 0, base = d.Rotation })
	end
	local gspin = d:GetAttribute("GradSpin")
	if typeof(gspin) == "number" and d:IsA("UIGradient") then
		table.insert(items, { inst = d, kind = "gspin", a = gspin, b = 0, c = 0, base = d.Rotation })
	end
	local shine = d:GetAttribute("Shine")
	if typeof(shine) == "number" and d:IsA("UIGradient") then
		table.insert(items, { inst = d, kind = "shine", a = shine, b = 0, c = 0, base = d.Offset })
	end
	local pulse = d:GetAttribute("Pulse")
	if typeof(pulse) == "number" and d:IsA("GuiObject") then
		local lo = d:GetAttribute("PulseMin")
		local hi = d:GetAttribute("PulseMax")
		table.insert(items, {
			inst = d,
			kind = "pulse",
			a = pulse,
			b = if typeof(lo) == "number" then lo else 0.4,
			c = if typeof(hi) == "number" then hi else 0.9,
			base = 0,
		})
	end
	local breathe = d:GetAttribute("Breathe")
	if typeof(breathe) == "number" and d:IsA("GuiObject") then
		local ph = d:GetAttribute("Phase")
		table.insert(items, {
			inst = d,
			kind = "breathe",
			a = breathe,
			b = if typeof(ph) == "number" then ph else 0,
			c = 0,
			base = d.Size,
		})
	end
	local bob = d:GetAttribute("Bob")
	if typeof(bob) == "number" and d:IsA("GuiObject") then
		local ph = d:GetAttribute("Phase")
		table.insert(items, {
			inst = d,
			kind = "bob",
			a = bob,
			b = if typeof(ph) == "number" then ph else 0,
			c = 0,
			base = d.Position,
		})
	end
end

-- Pop-in: a UIScale on the root, played whenever the shell is shown.
local pop: UIScale? = nil
if root:GetAttribute("Pop") == true then
	local s = Instance.new("UIScale")
	s.Name = "JuicePop"
	s.Parent = root
	pop = s
end

local function playPop()
	local s = pop
	if not s then
		return
	end
	s.Scale = 0.55
	TweenService:Create(s, TweenInfo.new(0.42, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 })
		:Play()
end

playPop()
local visConn = root:GetPropertyChangedSignal("Visible"):Connect(function()
	if root.Visible then
		playPop()
	end
end)

local t = 0
local conn: RBXScriptConnection
conn = RunService.RenderStepped:Connect(function(dt)
	if not root.Parent then
		conn:Disconnect()
		visConn:Disconnect()
		return
	end
	if not root.Visible then
		return
	end
	t += dt
	for _, it in items do
		local inst = it.inst
		if it.kind == "spin" then
			local target = inst :: GuiObject
			target.Rotation = (it.base :: number) + t * it.a
		elseif it.kind == "gspin" then
			local target = inst :: UIGradient
			target.Rotation = ((it.base :: number) + t * it.a) % 360
		elseif it.kind == "shine" then
			local period = math.max(it.a, 0.5)
			local k = (t % period) / period -- sweep during the first 40%, rest after
			local x = if k < 0.4 then -1.2 + (k / 0.4) * 2.4 else 1.2
			local target = inst :: UIGradient
			target.Offset = Vector2.new(x, 0)
		elseif it.kind == "pulse" then
			local w = 0.5 + 0.5 * math.sin(t * it.a * math.pi * 2)
			local target = inst :: GuiObject
			target.BackgroundTransparency = it.b + (it.c - it.b) * w
		elseif it.kind == "breathe" then
			local base = it.base :: UDim2
			local k = 1 + 0.12 * math.sin((t + it.b) * it.a * math.pi * 2)
			local target = inst :: GuiObject
			target.Size =
				UDim2.new(base.X.Scale * k, base.X.Offset * k, base.Y.Scale * k, base.Y.Offset * k)
		elseif it.kind == "bob" then
			local base = it.base :: UDim2
			local dy = math.sin((t + it.b) * 1.6) * it.a
			local target = inst :: GuiObject
			target.Position = UDim2.new(base.X.Scale, base.X.Offset, base.Y.Scale, base.Y.Offset + dy)
		end
	end
end)
