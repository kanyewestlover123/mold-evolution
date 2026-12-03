--!strict
local Debris = game:GetService("Debris")
local TweenService = game:GetService("TweenService")

local MoldThemes = require(script.Parent.MoldThemes)

local MoldEffects = {}
MoldEffects.auraContact = false
local colors = {
	"F5CB79",
	"58B6FF",
	"77EC55",
	"FF655D",
	"EE91FF",
	"FAA146",
	"3FFED2",
	"B394FF",
	"FFDB52",
	"59E7F5",
	"FF86AA",
	"76F977",
	"F570CF",
	"80A7FF",
	"E8FC62",
	"FF943E",
	"69FFDB",
	"B071FF",
	"FBDA82",
	"75EFFC",
}

function MoldEffects.color(tier: number): Color3
	return Color3.fromHex(colors[math.clamp(tier, 1, #colors)])
end

--- The worn mold's theme (MoldThemes), read from the MoldBody the server mounts.
function MoldEffects.theme(character: Model?): MoldThemes.Theme
	local body = character and character:FindFirstChild("MoldBody")
	local id = body and body:GetAttribute("MoldId")
	return MoldThemes.get(if typeof(id) == "string" then id else nil)
end

--- The colour that fits the worn mold (aura fill, infection coating, bursts).
function MoldEffects.tint(character: Model?): Color3
	return MoldEffects.theme(character).main
end

function MoldEffects.part(name: string, color: Color3, parent: Instance): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = false
	part.Material = Enum.Material.Neon
	part.Color = color
	part.Parent = parent
	return part
end

function MoldEffects.tween(part: Instance, duration: number, goals: { [string]: any })
	TweenService:Create(part, TweenInfo.new(duration, Enum.EasingStyle.Quart), goals):Play()
end

function MoldEffects.wave(
	origin: Vector3,
	tint: Color3,
	radius: number,
	parent: Instance,
	inward: boolean?
)
	local segments = if inward then 10 else 16
	for i = 1, segments do
		local angle = i * math.pi * 2 / segments
		local direction = Vector3.new(math.cos(angle), 0, math.sin(angle))
		local inside = origin + direction * radius * 0.24
		local outside = origin + direction * radius
		local start = if inward then outside else inside
		local finish = if inward then inside else outside
		local arc = MoldEffects.part("Shockwave", tint, parent)
		arc.Size = Vector3.new(0.24, 0.14, radius * 0.1)
		arc.CFrame = CFrame.lookAlong(start, direction:Cross(Vector3.yAxis))
		local duration = if inward then 0.17 else 0.48
		MoldEffects.tween(arc, duration, {
			CFrame = CFrame.lookAlong(finish, direction:Cross(Vector3.yAxis)),
			Size = Vector3.new(0.08, 0.08, radius * (if inward then 0.06 else 0.28)),
			Transparency = 1,
		})
		Debris:AddItem(arc, duration + 0.05)
	end
end

local random = Random.new()

function MoldEffects.burst(
	origin: Vector3,
	tint: Color3,
	count: number,
	reach: number,
	parent: Instance,
	forward: Vector3?
)
	for i = 1, count do
		local direction = Vector3.new(
			random:NextNumber(-1, 1),
			random:NextNumber(0.15, 1),
			random:NextNumber(-1, 1)
		).Unit
		if forward then
			direction = (direction * 0.65 + forward).Unit
		end
		local chip = MoldEffects.part(
			"SporeSpark",
			if i % 3 == 0 then tint:Lerp(Color3.new(1, 1, 1), 0.65) else tint,
			parent
		)
		local width = random:NextNumber(0.13, 0.38)
		chip.Size = Vector3.new(width, width, width * 1.25)
		if i % 3 ~= 0 then
			chip.Material = Enum.Material.SmoothPlastic
		end
		chip.CFrame = CFrame.lookAlong(origin, direction)
		local finish = origin + direction * reach * random:NextNumber(0.55, 1)
		local time = random:NextNumber(0.28, 0.58)
		MoldEffects.tween(chip, time, {
			CFrame = CFrame.lookAlong(finish, direction) * CFrame.Angles(i, 0, i),
			Size = Vector3.one * 0.05,
			Transparency = 1,
		})
		Debris:AddItem(chip, time + 0.05)
	end
end

return MoldEffects
