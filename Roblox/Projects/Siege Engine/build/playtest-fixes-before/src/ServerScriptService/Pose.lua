--!strict
-- Pose: puts a character's arms straight forward (carrying a critter;
-- the slingshot that also used it is gone since S1). Several things can ask at once; the arms go back
-- down only when nobody wants them up any more.
--   Pose.Set(player, "Sling", true)   Pose.Set(player, "Carry", false)
-- Works for R15 and R6 characters. Changes replicate to everyone.

local Pose = {}

local ARM_JOINTS = {
	{ part = "RightUpperArm", joint = "RightShoulder", angle = CFrame.Angles(math.rad(80), 0, 0) },
	{ part = "LeftUpperArm", joint = "LeftShoulder", angle = CFrame.Angles(math.rad(80), 0, 0) },
	{ part = "Torso", joint = "Right Shoulder", angle = CFrame.Angles(0, 0, math.rad(80)) },
	{ part = "Torso", joint = "Left Shoulder", angle = CFrame.Angles(0, 0, math.rad(-80)) },
}

type Entry = { char: Model?, reasons: { [string]: boolean }, base: { [Motor6D]: CFrame } }
local entries: { [Player]: Entry } = {}

local function apply(player: Player, e: Entry)
	local char = player.Character
	if e.char ~= char then
		-- new character: the old saved joints belong to the old body
		e.char = char
		table.clear(e.base)
	end
	local up = next(e.reasons) ~= nil
	if up and char then
		for _, j in ARM_JOINTS do
			local part = char:FindFirstChild(j.part)
			local motor = part and part:FindFirstChild(j.joint)
			if motor and motor:IsA("Motor6D") and not e.base[motor] then
				e.base[motor] = motor.C0
				motor.C0 = motor.C0 * j.angle
			end
		end
	elseif not up then
		for motor, c0 in e.base do
			if motor.Parent then
				motor.C0 = c0
			end
		end
		table.clear(e.base)
	end
end

function Pose.Set(player: Player, reason: string, on: boolean)
	local e = entries[player]
	if not e then
		e = { char = player.Character, reasons = {}, base = {} }
		entries[player] = e
	end
	e.reasons[reason] = if on then true else nil
	apply(player, e)
end

-- A new character arrived: forget the old body's joints, re-apply what's wanted.
function Pose.Refresh(player: Player)
	local e = entries[player]
	if e then
		apply(player, e)
	end
end

function Pose.Forget(player: Player)
	entries[player] = nil
end

return Pose
