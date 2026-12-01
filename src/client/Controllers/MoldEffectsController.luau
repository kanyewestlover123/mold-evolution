--!strict
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Aura = require(Shared.Core.Aura)
local Balance = require(Shared.Config.Balance)
local GameConfig = require(Shared.Config.GameConfig)
local Effects = require(script.Parent.Parent.MoldEffects)

local MoldEffectsController = {}
local OUTLINE_SEGMENTS = 40
local STRAND_COUNT = 5
local STRAND_LINKS = 6
local MOTE_COUNT = 12
local WHITE = Color3.fromHex("FFF6E1")
local FLOOR = GameConfig.world.groundY

function MoldEffectsController.start()
	local player = Players.LocalPlayer
	local folder = Instance.new("Folder")
	folder.Name = "MoldEffects"
	folder.Parent = workspace

	-- Pool the pieces once. The outer edge shows range, the growth stays inside it.
	local aura = Instance.new("Folder")
	aura.Name = "InfectionAura"
	aura.Parent = folder
	local function pieces(name: string, count: number): { Part }
		local list = table.create(count)
		for i = 1, count do
			local part = Effects.part(name, Effects.color(1), aura)
			part.Transparency = 1
			list[i] = part
		end
		return list
	end
	local rim = pieces("RangeEdge", OUTLINE_SEGMENTS)
	local strands = pieces("Mycelium", STRAND_COUNT * STRAND_LINKS)
	local motes = pieces("FloatingSpore", MOTE_COUNT)
	local lightAnchor = Effects.part("LightAnchor", WHITE, aura)
	lightAnchor.Size = Vector3.one * 0.05
	lightAnchor.Transparency = 1
	local crestLight = Instance.new("PointLight")
	crestLight.Name = "SporeLight"
	crestLight.Shadows = false
	crestLight.Parent = lightAnchor
	local rimDirections: { Vector3 } = {}
	for i = 1, OUTLINE_SEGMENTS do
		local angle = i * math.pi * 2 / OUTLINE_SEGMENTS
		rimDirections[i] = Vector3.new(math.cos(angle), 0, math.sin(angle))
	end

	local tier = 0
	local contact = 0
	local lastCharacter: Model? = nil
	local motionByPlayer: { [Player]: { stride: number, speed: number } } = {}
	Players.PlayerRemoving:Connect(function(leaving)
		motionByPlayer[leaving] = nil
	end)

	local function poseMold(
		visiblePlayer: Player,
		root: BasePart,
		joint: Motor6D,
		dt: number,
		now: number
	)
		local motion = motionByPlayer[visiblePlayer]
		if not motion then
			motion = { stride = 0, speed = 0 }
			motionByPlayer[visiblePlayer] = motion
		end
		local velocity = root.AssemblyLinearVelocity
		local speed = Vector3.new(velocity.X, 0, velocity.Z).Magnitude
		motion.speed += (math.clamp(speed / GameConfig.player.walkSpeed, 0, 1) - motion.speed) * (1 - math.exp(
			-11 * dt
		))
		motion.stride += dt * (2.6 + motion.speed * 9.8)
		local elapsed = math.max(0, now - (visiblePlayer:GetAttribute("TrainingPulse") or 0))
		local compression = if elapsed < 0.17
			then math.sin(elapsed / 0.17 * math.pi / 2)
			elseif elapsed < 0.32 then 1 - (elapsed - 0.17) / 0.15
			else 0
		local launch = if elapsed >= 0.17 and elapsed < 0.57
			then math.sin((elapsed - 0.17) / 0.4 * math.pi) * math.exp(-(elapsed - 0.17) * 3)
			else 0
		local cycle = math.sin(motion.stride)
		local hop = math.abs(cycle) * motion.speed * 0.33
		joint.Transform = CFrame.new(0, hop - compression * 0.29 + launch * 0.81, 0)
			* CFrame.Angles(
				-0.11 * motion.speed + compression * 0.2 - launch * 0.24,
				0,
				cycle * motion.speed * 0.13
			)
	end

	RunService.PreSimulation:Connect(function(dt)
		local localRoot = player.Character and player.Character.PrimaryPart
		if not localRoot then
			return
		end
		local now = workspace:GetServerTimeNow()
		for _, visiblePlayer in Players:GetPlayers() do
			local character = visiblePlayer.Character
			local root = character and character.PrimaryPart
			if
				not character
				or not root
				or (root.Position - localRoot.Position).Magnitude > 110
			then
				continue
			end
			local body = character:FindFirstChild("MoldBody")
			local joint = body and body:FindFirstChild("MoldBodyJoint", true)
			if joint and joint:IsA("Motor6D") then
				poseMold(visiblePlayer, root, joint, dt, now)
			end
		end
	end)

	player:GetAttributeChangedSignal("TrainingPulse"):Connect(function()
		local character = player.Character
		if not character or not character.PrimaryPart then
			return
		end
		local tint = Effects.color(character:GetAttribute("MoldTier") or 1)
		local firstRoot = character.PrimaryPart
		local gather = Vector3.new(firstRoot.Position.X, FLOOR + 0.16, firstRoot.Position.Z)
		Effects.wave(gather, tint, 3.1, folder, true)
		task.delay(0.17, function()
			local root = character.PrimaryPart
			if player.Character ~= character or not root then
				return
			end
			local center = Vector3.new(root.Position.X, FLOOR + 0.22, root.Position.Z)
			for _, side in { -1, 1 } do
				local outward = root.CFrame.RightVector * side
				Effects.burst(
					center + outward * 0.8 + Vector3.yAxis * 0.55,
					tint,
					8,
					5,
					folder,
					outward
				)
			end
			Effects.wave(center, tint, 5.6, folder)
		end)
	end)

	local function strandPoint(
		center: Vector3,
		radius: number,
		angle: number,
		reach: number,
		tip: number,
		energy: number
	): Vector3
		local curl = angle + tip * 1.08
		local distance = radius * (0.22 + tip * reach)
		local lift = math.sin(tip * math.pi) ^ 2
		return center
			+ Vector3.new(
				math.cos(curl) * distance,
				lift * energy + tip * 0.05,
				math.sin(curl) * distance
			)
	end

	RunService.RenderStepped:Connect(function(dt)
		local character = player.Character
		local root = character and character.PrimaryPart
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if not root or not humanoid or humanoid.Health <= 0 then
			-- Unparent the pool while dead so there is no lingering aura or light.
			aura.Parent = nil
			contact = 0
			return
		end
		if aura.Parent == nil then
			aura.Parent = folder
		end
		local nextTier = character:GetAttribute("MoldTier") or 1
		local tint = Effects.color(nextTier)
		local luminous = tint:Lerp(WHITE, 0.58)
		local radius = Aura.radius(nextTier)
		local now = os.clock()
		local center = Vector3.new(root.Position.X, FLOOR + 0.21, root.Position.Z)
		if nextTier ~= tier or lastCharacter ~= character then
			if lastCharacter == character then
				Effects.wave(center, tint, radius, folder)
				Effects.burst(center + Vector3.yAxis, luminous, 16, 4 + radius * 0.35, folder)
			end
			tier, lastCharacter = nextTier, character
		end

		local inCombat = player:GetAttribute("ActiveZone") ~= nil
			and not player:GetAttribute("ZoneExitOpen")
		local target = if inCombat and Effects.auraContact then 1 else 0
		contact += (target - contact) * (1 - math.exp(-8 * dt))
		local rank = (tier - 1) / math.max(1, #Balance.molds - 1)
		local spin = now * (0.52 + rank * 0.37)
		local chord = 2 * radius * math.tan(math.pi / OUTLINE_SEGMENTS)
		for i, tile in rim do
			local radial = rimDirections[i]
			local phase = (i / OUTLINE_SEGMENTS * STRAND_COUNT - spin) % 1
			local crest = (1 - phase) ^ 3
			local width = 0.12 + 0.12 * contact
			tile.CFrame = CFrame.lookAlong(
				center + radial * (radius - width / 2),
				radial:Cross(Vector3.yAxis)
			)
			tile.Size = Vector3.new(width, 0.075, chord * (if i % 5 == 0 then 0.70 else 0.93))
			tile.Color = if i % 5 == 0 then luminous else tint
			tile.Transparency = (if inCombat then 0.45 else 0.76) - crest * (0.24 + contact * 0.16)
		end

		-- Raised curls fan out like fungal growth and surge on enemy contact.
		local visibleStrands = 2 + math.floor(rank * 3)
		for i = 1, STRAND_COUNT do
			local angle = i * math.pi * 2 / visibleStrands + spin
			local phase = 0.5 + 0.5 * math.sin(now * 2.3 - i * 1.8)
			local reach = 0.35 + rank * 0.17 + phase * 0.12 + contact * 0.10
			local lift = 0.10 + rank * 0.94 + phase * 0.26 + contact * 0.6
			local previous = strandPoint(center, radius, angle, reach, 0, lift)
			for j = 1, STRAND_LINKS do
				local link = strands[(i - 1) * STRAND_LINKS + j]
				if i > visibleStrands then
					link.Transparency = 1
					continue
				end
				local progress = j / STRAND_LINKS
				local point = strandPoint(center, radius, angle, reach, progress, lift)
				local width = (0.32 - progress * 0.19) * (1 + rank + contact * 0.3)
				link.Size = Vector3.new(width, width * 0.56, (point - previous).Magnitude + 0.06)
				link.CFrame = CFrame.lookAt((previous + point) / 2, point)
				link.Color = if tier == #Balance.molds
					then Color3.fromHSV((i / STRAND_COUNT + spin * 0.04) % 1, 0.52, 1)
					elseif j % 3 == 0 then luminous
					else tint
				link.Transparency = 0.22 + progress * 0.37 - contact * 0.15
				previous = point
			end
		end

		crestLight.Enabled = inCombat or rank > 0.35
		lightAnchor.Position = center + Vector3.yAxis * 1.1
		crestLight.Color = tint
		crestLight.Brightness = 0.3 + rank * 0.7 + contact * 0.65
		crestLight.Range = 5 + rank * 7
		for i, mote in motes do
			if i > 4 + math.floor(rank * 8) then
				mote.Transparency = 1
				continue
			end
			local life = (now * (0.41 + rank * 0.16) + i * 0.618) % 1
			local angle = i * 2.39996 - spin + life * 1.1
			local orbit = radius * (0.19 + life * (0.54 + contact * 0.12))
			local rise = life * (1.65 + rank * 3.1 + contact * 1.35)
			mote.CFrame = CFrame.new(
				center + Vector3.new(math.cos(angle) * orbit, rise, math.sin(angle) * orbit)
			) * CFrame.Angles(spin + i, angle, now)
			local scale = (0.17 + rank * 0.17) * (1 - life * 0.58)
			mote.Size = Vector3.new(scale, scale * 1.52, scale)
			mote.Color = if i % 3 == 0 then tint else luminous
			mote.Transparency = 1 - math.sin(life * math.pi) * (0.68 + contact * 0.24)
		end
	end)
end

return MoldEffectsController
