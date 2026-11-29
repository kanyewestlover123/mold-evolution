--!strict
-- Client-only planter geometry. Server slot positions remain authoritative.
local GardenModels = {}

function GardenModels.build(cfg: any, slot: number, owned: boolean): Model
	local A = cfg.GardenArt
	local m = Instance.new("Model")
	m.Name = "Planter" .. slot
	m:SetAttribute("Slot", slot)
	m:SetAttribute("Owned", owned)
	local function part(name: string, size: Vector3, at: Vector3, color: Color3): Part
		local p = Instance.new("Part")
		p.Name, p.Size, p.CFrame, p.Color = name, size, CFrame.new(at), color
		p.Anchored = true
		p.CanCollide, p.CanTouch, p.CanQuery = false, false, false
		p.Material = Enum.Material.SmoothPlastic
		p.TopSurface = Enum.SurfaceType.Studs
		p.Parent = m
		return p
	end
	local w, h, t = A.BoxWidth, A.BoxHeight, A.RimThickness
	local soil = part("Soil", Vector3.new(w - t, h * 0.6, w - t), Vector3.new(0, h * 0.3, 0), if owned then A.Soil else A.LockedSoil)
	m.PrimaryPart = soil
	for _, side in { -1, 1 } do
		part("FrontRail", Vector3.new(w, h, t), Vector3.new(0, h / 2, side * (w - t) / 2), if owned then A.Wood else A.LockedWood)
		part("SideRail", Vector3.new(t, h, w - t), Vector3.new(side * (w - t) / 2, h / 2, 0), if owned then A.Wood else A.LockedWood)
	end
	local plate = part("NumberPlate", Vector3.new(A.PlateWidth, A.PlateHeight, t), Vector3.new(0, h * 0.55, -w / 2 - t / 2), if owned then A.Plate else A.LockedWood)
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = A.PlateResolution
	gui.Parent = plate
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.TextColor3 = cfg.Colors.TextWhite
	label.Text = if owned then tostring(slot) else "+"
	label.Parent = gui
	-- Pivot at the floor, not the soil centre, matches GameMath.gardenSlotOffset.
	m.WorldPivot = CFrame.new()
	return m
end

function GardenModels.place(m: Model, floor: CFrame)
	-- Explicit delta keeps offline geometry checks independent of a physics solver.
	local old = m:GetAttribute("Floor")
	local delta = floor * (if typeof(old) == "CFrame" then old:Inverse() else CFrame.new())
	for _, p in m:GetChildren() do
		if p:IsA("BasePart") then p.CFrame = delta * p.CFrame end
	end
	m:SetAttribute("Floor", floor)
end

return GardenModels
