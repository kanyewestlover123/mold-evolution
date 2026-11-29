"""Apply the S14 presentation corrections observed in live Studio captures."""
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]

def edit(rel, old, new):
    path = ROOT / rel
    text = path.read_text(encoding='utf-8')
    assert old in text, (rel, old[:80])
    path.write_text(text.replace(old, new, 1), encoding='utf-8')

TA = 'src/ReplicatedStorage/ThrowAnimation.lua'
edit(TA, 'oy *= 0.3 -- R6 has no knees, so it can\'t crouch: sink only a little', '''-- Keep the gentle R6 crouch, but preserve the full upward cheer hop.
			if s.mode ~= "Emote" or oy < 0 then oy *= 0.3 end''')
edit(TA, '''			if t >= em.times[#em.times] then
				s.emote = nil''', '''			if t >= em.times[#em.times] then
				s.now = copy(if s.aimWanted then AIM_VALUES else ZERO)
				s.emote = nil''')
edit(TA, 's.mode = "Throw"\n\ts.throwStart', 's.mode = "Throw"\n\ts.emote = nil\n\ts.throwStart')
edit(TA, 'if not char or not keys then', 'if not char or not keys or (speed ~= nil and (speed <= 0 or speed ~= speed or math.abs(speed) == math.huge)) then')
edit(TA, 's.emote = { start = os.clock(), times = times, curves = curves }', 's.emote = { name = name, start = os.clock(), times = times, curves = curves }')
edit(TA, 'function ThrowAnimation.IsThrowing(char: Model?): boolean', '''-- Pose owners yield while an emote owns the arms. No replicated gameplay state.
function ThrowAnimation.IsEmoting(char: Model?): boolean
	local s = char and states[char]
	return s ~= nil and s.mode == "Emote"
end

function ThrowAnimation.IsThrowing(char: Model?): boolean''')
# Raised shoulders tip outward with the opposite Z sign to lowered shoulders.
edit(TA, 'RShoulder = { x = 170, z = 18 }', 'RShoulder = { x = 170, z = -18 }')
edit(TA, 'LShoulder = { x = 170, z = -18 }', 'LShoulder = { x = 170, z = 18 }')
edit(TA, 'RShoulder = { x = 160, z = 28 }', 'RShoulder = { x = 160, z = -28 }')
edit(TA, 'LShoulder = { x = 160, z = -28 }', 'LShoulder = { x = 160, z = 28 }')
edit(TA, 'RShoulder = { x = 150, z = 20 }, LShoulder = { x = 150, z = -20 }', 'RShoulder = { x = 150, z = -20 }, LShoulder = { x = 150, z = 20 }')

CARRY = 'src/StarterPlayerScripts/CarryPresentation.client.lua'
edit(CARRY, 'local Pose = require(RS:WaitForChild("InteractionPose"))', 'local Pose = require(RS:WaitForChild("InteractionPose"))\nlocal Animation = require(RS:WaitForChild("ThrowAnimation"))')
edit(CARRY, '''   local cf = root.CFrame * weld.C0
   for _, side''', '''   if Animation.IsEmoting(char) then
    -- Follow the animated palms instead of forcing them back to the carry pose.
    local right = char:FindFirstChild("RightHand") or char:FindFirstChild("Right Arm")
    local left = char:FindFirstChild("LeftHand") or char:FindFirstChild("Left Arm")
    if right and left and right:IsA("BasePart") and left:IsA("BasePart") then
     local r = right.CFrame:PointToWorldSpace(Vector3.new(0, -right.Size.Y / 2, 0))
     local l = left.CFrame:PointToWorldSpace(Vector3.new(0, -left.Size.Y / 2, 0))
     local at = (r + l) / 2 - Vector3.new(0, A.CarryHandY, 0)
     weld.C0 = CFrame.new(root.CFrame:PointToObjectSpace(at)) * CFrame.Angles(0, 0, rock)
    end
    continue
   end
   local cf = root.CFrame * weld.C0
   for _, side''')

TRAIN = 'src/StarterPlayerScripts/TrainingUi.client.lua'
edit(TRAIN, 'local Juice = require(ReplicatedStorage:WaitForChild("Juice"))', 'local Juice = require(ReplicatedStorage:WaitForChild("Juice"))\nlocal Animation = require(ReplicatedStorage:WaitForChild("ThrowAnimation"))')
edit(TRAIN, '''  local period=GameMath.repSeconds''', '''  if Animation.IsEmoting(char) then
   if not state.emotePaused then TrainerMotion.stop(state.motion); state.emotePaused=true end
   continue
  elseif state.emotePaused then
   state.emotePaused=false
   state.elapsed=0
  end
  local period=GameMath.repSeconds''')
edit(TRAIN, '''		Juice.confetti({ UI.Green, UI.Gold, Color3.new(1, 1, 1) }, MJ.LevelUpConfetti)''', '''		if char and Config.Emotes.TrainingCheerSpeed > 0 and not Animation.IsThrowing(char) then
			InteractionPose.stop(char)
			Animation.Emote(char, "Cheer", Config.Emotes.TrainingCheerSpeed)
		end
		Juice.confetti({ UI.Green, UI.Gold, Color3.new(1, 1, 1) }, MJ.LevelUpConfetti)''')

CFG = 'src/ReplicatedStorage/Config.lua'
edit(CFG, '\tRevealCheerSpeed = 1, -- jump with arms up when the plant is revealed', '\tRevealCheerSpeed = 1, -- celebrate when the reveal camera returns to the player\n\tTrainingCheerSpeed = 1, -- pause the cosmetic trainer toss for the level-up cheer\n\tPlantNearDistance = 14, -- only animate placement close to the local character')

UI = 'src/StarterPlayerScripts/CritterUi.client.lua'
edit(UI, '(root.Position - near).Magnitude > 14', '(root.Position - near).Magnitude > Config.Emotes.PlantNearDistance')
edit(UI, '''		if tookCamera then
			giveCameraBack()
		end''', '''		if tookCamera then
			giveCameraBack()
			local char = me.Character
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			if epoch == revealEpoch and hum and hum.Health > 0 then
				playEmote("Cheer", Config.Emotes.RevealCheerSpeed)
			end
		end''')
edit(UI, '\t\t\t\t\tplayEmote("Cheer", Config.Emotes.RevealCheerSpeed)\n', '')

SHOP = 'src/StarterPlayerScripts/ShopUi.client.lua'
edit(SHOP, '''			refreshButtons()
			Juice.confetti''', '''			refreshButtons()
			local char = me.Character
			if char and Config.Emotes.BuyPumpSpeed > 0 then
				require(ReplicatedStorage:WaitForChild("ThrowAnimation")).Emote(char, "Pump", Config.Emotes.BuyPumpSpeed)
			end
			Juice.confetti''')
print('Applied S14 presentation corrections')
