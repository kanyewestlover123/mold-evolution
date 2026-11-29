-- Plays ThrowAnimation on pretend R15 and R6 characters outside Studio and
-- checks it runs, spins a full turn, and lets go of the joints afterwards.
-- Usage (from "Projects/Siege Engine"):  lune run tools/throwanim_test.luau
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")
local Instance, CFrame, Vector3 = roblox.Instance, roblox.CFrame, roblox.Vector3

local clock = 0
local stepFn = nil
local RunService = {
	IsClient = function() return true end,
	PreSimulation = { Connect = function(_, fn) stepFn = fn end },
}
local game = { GetService = function(_, n) return RunService end }
local env = setmetatable({ game = game, os = { clock = function() return clock end }, CFrame = CFrame, Vector3 = Vector3,
	ColorSequence = roblox.ColorSequence, NumberSequence = roblox.NumberSequence, NumberSequenceKeypoint = roblox.NumberSequenceKeypoint,
	Color3 = roblox.Color3, Instance = Instance }, { __index = _G })
local cfg=luau.load(fs.readFile("src/ReplicatedStorage/Config.lua"),{environment=env})()
local TA = luau.load(fs.readFile("src/ReplicatedStorage/ThrowAnimation.lua"), { debugName = "ThrowAnimation", environment = env })()

local function rig(r6)
	local char = Instance.new("Model")
	local function part(name, size)
		local p = Instance.new("Part"); p.Name = name; p.Size = size or Vector3.new(1, 2, 1); p.Parent = char; return p
	end
	local function motor(parentPart, name, c0)
		local m = Instance.new("Motor6D"); m.Name = name; m.C0 = c0; m.Parent = parentPart; return m
	end
	part("HumanoidRootPart")
	if r6 then
		local torso = part("Torso")
		part("Right Arm")
		motor(char.HumanoidRootPart, "RootJoint", CFrame.new(0, 0, 0) * CFrame.Angles(-math.pi / 2, 0, math.pi))
		for _, n in { "Neck", "Right Shoulder", "Left Shoulder", "Right Hip", "Left Hip" } do
			motor(torso, n, CFrame.new(1, 0.5, 0) * CFrame.Angles(0, math.pi / 2, 0))
		end
	else
		local map = { LowerTorso = "Root", UpperTorso = "Waist", Head = "Neck", RightUpperArm = "RightShoulder", RightLowerArm = "RightElbow",
			LeftUpperArm = "LeftShoulder", LeftLowerArm = "LeftElbow", RightUpperLeg = "RightHip", RightLowerLeg = "RightKnee",
			LeftUpperLeg = "LeftHip", LeftLowerLeg = "LeftKnee" }
		part("RightHand")
		for p, m in map do
			motor(part(p), m, CFrame.new(0.5, -0.2, 0))
		end
	end
	char.Parent = Instance.new("Folder")
	return char
end

local failures = 0
local function check(ok, msg) print((if ok then "  ok   " else "  FAIL ") .. msg); if not ok then failures += 1 end end

for _, r6 in { false, true } do
	local label = if r6 then "R6" else "R15"
	local char = rig(r6)
	local root = if r6 then char.HumanoidRootPart.RootJoint else char.LowerTorso.Root
	local base = root.C0
	root.Transform = CFrame.Angles(0.2, 0.1, 0)
	TA.SetAiming(char, true)
	for _ = 1, 30 do clock += 1 / 60; stepFn(1 / 60) end
	check(root.Transform ~= CFrame.identity, label .. ": the ready pose moves the body")
	check(root.C0 == base, label .. ": bind frames stay unchanged")
	local posed = root.Transform
	root.Transform = CFrame.Angles(0.8, 0.7, 0.6)
	clock += 1/60; stepFn(1/60)
	check((root.Transform.Position-posed.Position).Magnitude < 0.001 and (root.Transform.LookVector-posed.LookVector).Magnitude < 0.01, label .. ": procedural pose replaces the default Animator pose")
	TA.Throw(char, 1.1, 0.5, cfg.Launch.Slash)
	check(TA.IsThrowing(char), label .. ": throwing after Throw()")
	-- the still beat: the body braces (a small twist; R6 puts the waist twist on the whole body) but does not spin
	local braceTurn = 0
	for _ = 1, 30 do
		clock += 1 / 60; stepFn(1 / 60)
		local look = (base * root.Transform * base:Inverse()).LookVector
		braceTurn = math.max(braceTurn, math.abs(math.deg(math.atan2(-look.X, -look.Z))))
	end
	check(braceTurn < 25, label .. ": only braces (a small twist, no spinning) during the pause after the tap")
	-- track the body's facing through the throw to measure the spin
	local total, lastYaw = 0, nil
	local maxStep = 0
	for i = 1, 120 do
		clock += 1 / 60; stepFn(1 / 60)
		local look = (base * root.Transform * base:Inverse()).LookVector
		local yaw = math.atan2(-look.X, -look.Z)
		if lastYaw then
			local d = (yaw - lastYaw + math.pi) % (2 * math.pi) - math.pi
			total += d
			maxStep = math.max(maxStep, math.abs(d))
		end
		lastYaw = yaw
	end
	local deg = math.deg(total)
	print(string.format("    %s spin, start to finish: %.0f degrees (biggest turn in one frame %.0f)", label, deg, math.deg(maxStep)))
	check(math.abs(math.abs(deg) - 360) < 40, label .. ": one full spin, ending facing the valley again")
	check(math.deg(maxStep) < 40, label .. ": the spin is smooth (no jumps between frames)")
	check(not TA.IsThrowing(char), label .. ": the throw finishes")
	local hum = Instance.new('Humanoid'); hum.MoveDirection=Vector3.new(1,0,0); hum.Parent=char
	local walking=CFrame.new(0,0.1,0)*CFrame.Angles(0.05,0.1,0)
	root.Transform=walking
	walking=root.Transform -- Lune stores instance CFrames at engine precision
	clock+=1/60; stepFn(1/60)
	check(root.Transform==walking, label .. ": walking on the pad keeps the Animator locomotion pose")
	TA.SetAiming(char, false)
	for _ = 1, 120 do clock += 1 / 60; stepFn(1 / 60) end
	check(root.C0 == base and root.Transform == CFrame.identity, label .. ": joints go back to normal after stepping off")
	hum.MoveDirection = Vector3.zero
	for _, name in { "Cheer", "Plant", "Pump" } do
		check(not TA.Emote(char, name, 0), label .. ": zero speed disables " .. name)
		check(TA.Emote(char, name, 1) and TA.IsEmoting(char), label .. ": " .. name .. " starts")
		TA.SetAiming(char, false)
		local peak = 0
		for _ = 1, 120 do
			clock += 1 / 60; stepFn(1 / 60)
			peak = math.max(peak, (base * root.Transform * base:Inverse()).Position.Y)
		end
		check(not TA.IsEmoting(char), label .. ": " .. name .. " finishes")
		local restored = true
		for _, j in char:GetDescendants() do
			if j:IsA("Motor6D") and j.Transform ~= CFrame.identity then restored = false end
		end
		check(restored, label .. ": " .. name .. " releases every joint")
		if name == "Cheer" then check(peak > 1.2, label .. ": cheer preserves the full upward hop") end
	end
	check(not TA.Emote(char, "Missing", 1), label .. ": unknown emotes are ignored")
	TA.SetAiming(char, true)
	TA.Emote(char, "Cheer", 2)
	TA.SetAiming(char, true)
	check(TA.IsEmoting(char), label .. ": aiming updates do not cancel a cheer")
	for _ = 1, 50 do clock += 1/60; stepFn(1/60) end
	check(not TA.IsEmoting(char) and root.Transform ~= CFrame.identity, label .. ": cheer returns to Aim")
	TA.Emote(char, "Plant", 1)
	TA.Throw(char, 1.1, 0.5, cfg.Launch.Slash)
	check(TA.IsThrowing(char) and not TA.IsEmoting(char), label .. ": throwing takes priority over an emote")
	check(not TA.Emote(char, "Cheer", 1) and TA.IsThrowing(char), label .. ": an emote cannot interrupt a throw")
	TA.Stop(char)
	check(not TA.IsThrowing(char) and not TA.IsEmoting(char) and root.Transform == CFrame.identity, label .. ": Stop clears all pose ownership")
end

-- Roblox's newer avatar joints (Workspace > AvatarJointUpgrade): AnimationConstraints
-- instead of Motor6Ds. The throw uses Transform and leaves attachments alone.
do
	local char = Instance.new("Model")
	local map = { LowerTorso = "Root", UpperTorso = "Waist", Head = "Neck", RightUpperArm = "RightShoulder", RightLowerArm = "RightElbow",
		LeftUpperArm = "LeftShoulder", LeftLowerArm = "LeftElbow", RightUpperLeg = "RightHip", RightLowerLeg = "RightKnee",
		LeftUpperLeg = "LeftHip", LeftLowerLeg = "LeftKnee" }
	local hrp = Instance.new("Part"); hrp.Name = "HumanoidRootPart"; hrp.Parent = char
	local hand = Instance.new("Part"); hand.Name = "RightHand"; hand.Parent = char
	local rootAtt, rootConstraint
	for p, m in map do
		local part = Instance.new("Part"); part.Name = p; part.Parent = char
		local a0 = Instance.new("Attachment"); a0.Name = m .. "RigAttachment"; a0.CFrame = CFrame.new(0.5, -0.2, 0); a0.Parent = hrp
		local a1 = Instance.new("Attachment"); a1.Name = m .. "RigAttachment"; a1.Parent = part
		local c = Instance.new("AnimationConstraint"); c.Name = m; c.Attachment0 = a0; c.Attachment1 = a1; c.Parent = part
		if m == "Root" then rootAtt = a0; rootConstraint=c end
	end
	char.Parent = Instance.new("Folder")
	local base = rootAtt.CFrame
	rootConstraint.Transform=CFrame.Angles(0.7,0.5,0.2)
	TA.SetAiming(char, true)
	for _ = 1, 30 do clock += 1 / 60; stepFn(1 / 60) end
	check(rootAtt.CFrame == base, "New joints: rig attachments stay unchanged")
	check(rootConstraint.Transform ~= CFrame.identity, "New joints: ready pose uses Transform")
	local posed=rootConstraint.Transform
	rootConstraint.Transform=CFrame.Angles(0.8,0.7,0.6)
	clock+=1/60; stepFn(1/60)
	check((rootConstraint.Transform.Position-posed.Position).Magnitude < 0.001 and (rootConstraint.Transform.LookVector-posed.LookVector).Magnitude < 0.01, "New joints: procedural pose replaces the default Animator pose")
	TA.Throw(char, 1.1, 0.5,cfg.Launch.Slash)
	for _ = 1, 120 do clock += 1 / 60; stepFn(1 / 60) end
	check(not TA.IsThrowing(char), "New joints: the throw plays and finishes")
	TA.SetAiming(char, false)
	for _ = 1, 120 do clock += 1 / 60; stepFn(1 / 60) end
	check(rootAtt.CFrame == base, "New joints: joints go back to normal after stepping off")
	check(TA.Emote(char, "Cheer", 1), "New joints: cheer starts")
	check(char:GetAttribute("VisualEmoteToken") ~= nil, "New joints: local pose ownership is visible to other client contexts")
	clock += 0.32; stepFn(0.32)
	check(rootConstraint.Transform ~= CFrame.identity and rootAtt.CFrame == base, "New joints: cheer uses Transform without changing attachments")
	for _ = 1, 120 do clock += 1/60; stepFn(1/60) end
	check(not TA.IsEmoting(char) and rootConstraint.Transform == CFrame.identity, "New joints: cheer releases the rig")
	check(char:GetAttribute("VisualEmoteToken") == nil, "New joints: emote ownership clears on completion")
end

print(failures == 0 and "All throw animation checks passed." or (failures .. " FAILED"))
assert(failures==0,"Throw animation regression")
