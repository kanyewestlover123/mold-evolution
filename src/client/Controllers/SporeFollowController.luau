--!strict
-- SporeFollowController: equipped spores trail behind every player.
--
-- The server decides what is equipped and writes it on the character as the
-- "Spores" attribute (asset IDs, comma separated). Each client builds those
-- models locally and moves them every frame with Core/Follow, so the motion
-- is smooth for everyone and costs no network or physics. Positions are
-- cosmetic only; nothing reads them back.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Assets = require(Shared.Assets)
local GameConfig = require(Shared.Config.GameConfig)
local Follow = require(Shared.Core.Follow)

local SporeFollowController = {}

local T = GameConfig.sporeFollow
local ATTRIBUTE = "Spores"

type Follower = {
	id: string,
	model: Model,
	halfHeight: number,
	x: number,
	y: number,
	z: number,
	vx: number,
	vy: number,
	vz: number,
	yaw: number,
	placed: boolean,
}

type Owner = {
	character: Model,
	folder: Folder,
	followers: { Follower },
	heading: number?,
	connections: { RBXScriptConnection },
}

local owners: { [Model]: Owner } = {}
local container: Folder

local function prepare(model: Model)
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = true
			d.CanCollide = false
			d.CanTouch = false
			d.CanQuery = false
			d.CastShadow = false
		end
	end
end

local function parseIds(value: unknown): { string }
	local ids: { string } = {}
	if typeof(value) == "string" and value ~= "" then
		for id in string.gmatch(value, "[^,]+") do
			if Assets.exists(id) then
				table.insert(ids, id)
			end
		end
	end
	return ids
end

-- Rebuild the follower list, keeping models whose ID is unchanged in the
-- same slot so equipping one spore does not reset the others' motion.
local function rebuild(owner: Owner)
	local ids = parseIds(owner.character:GetAttribute(ATTRIBUTE))
	local spare: { [string]: { Follower } } = {}
	for _, f in owner.followers do
		local same = spare[f.id] or {}
		table.insert(same, f)
		spare[f.id] = same
	end
	local list: { Follower } = {}
	for i, id in ids do
		local reuse = spare[id] and table.remove(spare[id], 1)
		if reuse then
			list[i] = reuse
		else
			local model = Assets.get(id)
			prepare(model)
			model.Name = `{id}_{i}`
			model.Parent = owner.folder
			list[i] = {
				id = id,
				model = model,
				halfHeight = model:GetExtentsSize().Y / 2,
				x = 0,
				y = 0,
				z = 0,
				vx = 0,
				vy = 0,
				vz = 0,
				yaw = 0,
				placed = false,
			}
		end
	end
	for _, unused in spare do
		for _, f in unused do
			f.model:Destroy()
		end
	end
	owner.followers = list
end

local function drop(character: Model)
	local owner = owners[character]
	if not owner then
		return
	end
	owners[character] = nil
	for _, c in owner.connections do
		c:Disconnect()
	end
	owner.folder:Destroy()
end

local function watch(player: Player, character: Model)
	drop(character)
	local folder = Instance.new("Folder")
	folder.Name = player.Name
	folder.Parent = container
	local owner: Owner = {
		character = character,
		folder = folder,
		followers = {},
		heading = nil,
		connections = {},
	}
	owners[character] = owner
	table.insert(
		owner.connections,
		character:GetAttributeChangedSignal(ATTRIBUTE):Connect(function()
			rebuild(owner)
		end)
	)
	table.insert(
		owner.connections,
		character.AncestryChanged:Connect(function(_, parent)
			if parent == nil then
				drop(character)
			end
		end)
	)
	rebuild(owner)
end

local function update(owner: Owner, t: number, dt: number)
	local character = owner.character
	local root = character:FindFirstChild("HumanoidRootPart")
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not root or not root:IsA("BasePart") or #owner.followers == 0 then
		for _, f in owner.followers do
			f.placed = false -- streamed out or respawning: snap when it is back
		end
		return
	end
	local pos = root.Position
	local look = root.CFrame.LookVector
	local target = Follow.heading(look.X, look.Z)
	local heading = owner.heading
	if heading == nil or not owner.followers[1].placed then
		heading = target
	else
		heading = Follow.turn(heading, target, dt, T)
	end
	owner.heading = heading
	local hip = if humanoid then humanoid.HipHeight else 2
	local groundY = pos.Y - root.Size.Y / 2 - hip
	local n = #owner.followers
	for i, f in owner.followers do
		local right, back = Follow.slot(i, n, T)
		local tx, tz = Follow.place(pos.X, pos.Z, heading, right, back)
		local speed = math.sqrt(f.vx * f.vx + f.vz * f.vz)
		local ty = groundY + f.halfHeight + T.hover + Follow.bob(t, i, speed)
		local far = (tx - f.x) ^ 2 + (tz - f.z) ^ 2 > T.snapDistance * T.snapDistance
		if not f.placed or far then
			f.x, f.y, f.z = tx, ty, tz
			f.vx, f.vy, f.vz = 0, 0, 0
			f.yaw = heading
			f.placed = true
		else
			local smooth = Follow.smoothFor(i, T)
			f.x, f.vx = Follow.damp(f.x, f.vx, tx, smooth, dt)
			f.z, f.vz = Follow.damp(f.z, f.vz, tz, smooth, dt)
			f.y, f.vy = Follow.damp(f.y, f.vy, ty, T.verticalSmooth, dt)
		end
		-- Face where it is going while moving, the owner's way at rest.
		local faceTarget = if speed > 1 then Follow.heading(f.vx, f.vz) else heading
		f.yaw += Follow.angleDelta(f.yaw, faceTarget) * math.min(1, dt * 10)
		-- Lean into the run a little.
		local lean = math.clamp(speed / 40, 0, 0.25)
		f.model:PivotTo(
			CFrame.new(f.x, f.y, f.z)
				* CFrame.Angles(0, f.yaw + math.pi, 0) -- models face -z
				* CFrame.Angles(-lean, 0, 0)
		)
	end
end

local function render(dt: number)
	local t = os.clock()
	dt = math.min(dt, 0.1)
	for _, owner in owners do
		update(owner, t, dt)
	end
end

function SporeFollowController.start()
	container = Instance.new("Folder")
	container.Name = "SporeFollowers"
	container.Parent = workspace

	local function track(player: Player)
		if player.Character then
			watch(player, player.Character)
		end
		player.CharacterAdded:Connect(function(character)
			watch(player, character)
		end)
		player.CharacterRemoving:Connect(drop)
	end
	Players.PlayerAdded:Connect(track)
	for _, p in Players:GetPlayers() do
		track(p)
	end

	RunService.RenderStepped:Connect(render)
end

return SporeFollowController
