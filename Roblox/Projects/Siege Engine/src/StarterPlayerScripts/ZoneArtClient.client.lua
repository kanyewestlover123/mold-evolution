--!strict
-- ZoneArtClient (S19): builds the art for zones 7-20 on this phone, only near the camera.
--   * landmarks, skyline pieces and channel strips: built once, shown while the camera is
--     within Config.ZoneArt.LandmarkRange
--   * props (edge, ledge, top, scatter, floating): built per 120-stud chunk in a window around
--     the camera, never more than PartsPerFrame parts in one frame; chunks the camera left are
--     kept (hidden) for a while so throwing there again is instant
--   * windmills, gears, balloons and the sleeping creature move only within AnimRange
-- Every number is in Config.ZoneArt. Nothing here changes a result: it is all looks.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local ZoneArt = require(ReplicatedStorage:WaitForChild("ZoneArt"))
local Data = require(ReplicatedStorage:WaitForChild("ZoneArtData"))
local Juice = require(ReplicatedStorage:WaitForChild("Juice"))

local A = Config.ZoneArt
if not A or A.On == false then
	return
end

local root = Instance.new("Folder")
root.Name = "ZoneArt"
root.Parent = Workspace
local fixedFolder = Instance.new("Folder")
fixedFolder.Name = "Landmarks"
fixedFolder.Parent = root
local propFolder = Instance.new("Folder")
propFolder.Name = "Props"
propFolder.Parent = root

local function bulk(parts: { BasePart }, cfs: { CFrame })
	Workspace:BulkMoveTo(parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
end

local function cameraPos(): Vector3
	local cam = Workspace.CurrentCamera
	return if cam then cam.CFrame.Position else Vector3.zero
end

----------------------------------------------------------------------
-- Landmarks, skyline pieces, strips
----------------------------------------------------------------------
type Fixed = { item: any, model: Model?, anim: any?, zap: any?, nextZap: number, shown: boolean }
local fixed: { Fixed } = {}
for _, item in ZoneArt.fixedItems(Config, Data) do
	table.insert(fixed, { item = item, model = nil, anim = nil, zap = ZoneArt.zapOf(Data, item), nextZap = 0, shown = false })
end

----------------------------------------------------------------------
-- Props, by chunk
----------------------------------------------------------------------
type Chunk = {
	index: number,
	items: { any },
	built: number, -- how many items are built so far
	folder: Folder,
	anims: { any },
	lastWanted: number,
}
local chunks: { [number]: Chunk } = {} -- every chunk that exists (shown or cached)
local active: { [number]: boolean } = {}

local function getChunk(index: number): Chunk
	local c = chunks[index]
	if not c then
		local f = Instance.new("Folder")
		f.Name = "Chunk" .. index
		c = { index = index, items = ZoneArt.chunkItems(Config, Data, index), built = 0, folder = f, anims = {}, lastWanted = 0 }
		chunks[index] = c
	end
	return c :: Chunk
end

local function dropOldChunks(now: number)
	local cached: { Chunk } = {}
	for i, c in chunks do
		if not active[i] then
			table.insert(cached, c)
		end
	end
	if #cached <= A.CacheChunks then
		return
	end
	table.sort(cached, function(a, b)
		return a.lastWanted < b.lastWanted
	end)
	for k = 1, #cached - A.CacheChunks do
		local c = cached[k]
		c.folder:Destroy()
		chunks[c.index] = nil
	end
end

----------------------------------------------------------------------
-- The loop: decide what should show, build a little each frame, animate what's close
----------------------------------------------------------------------
local lastWindow = { -1e9, -1e9 }
local clock = 0
local lastCamZ = 0

RunService.Heartbeat:Connect(function(dt: number)
	clock += dt
	local cam = cameraPos()
	local camZ = cam.Z
	local budget = A.PartsPerFrame

	-- 0. a big camera jump (flyover, zone rush, respawn): Studio checks showed a far landmark
	-- could keep drawing at its old on-screen size after the jump. Re-adding it redraws it cleanly.
	if math.abs(camZ - lastCamZ) > A.JumpRefresh then
		for _, f in fixed do
			if f.model and f.shown then
				f.model.Parent = nil
				f.model.Parent = fixedFolder
			end
		end
	end
	lastCamZ = camZ

	-- 1. landmarks: show within LandmarkRange, hide a little past it (no flicker at the edge)
	for _, f in fixed do
		local d = math.abs(f.item.pos.Z - camZ)
		local want = if f.shown then d < A.LandmarkRange * 1.05 else d < A.LandmarkRange
		if want and not f.model and budget > 0 then
			local m, anim = ZoneArt.build(Config, Data, f.item, fixedFolder)
			f.model, f.anim = m, anim
			budget -= ZoneArt.itemParts(Data, f.item)
		end
		if f.model then
			f.model.Parent = if want then fixedFolder else nil
		end
		f.shown = want and f.model ~= nil
	end

	-- 2. which chunks the camera wants (a chunk of margin before one is put away)
	local c0 = math.floor((camZ - A.Behind) / A.Chunk)
	local c1 = math.floor((camZ + A.Ahead) / A.Chunk)
	if c0 ~= lastWindow[1] or c1 ~= lastWindow[2] then
		lastWindow = { c0, c1 }
		for i in active do
			if i < c0 - 1 or i > c1 + 1 then
				active[i] = nil
				local c = chunks[i]
				if c then
					c.folder.Parent = nil
				end
			end
		end
		for i = c0, c1 do
			if i >= 0 and i * A.Chunk < Config.Map.ValleyLength then
				local c = getChunk(i)
				if #c.items > 0 then
					active[i] = true
					c.folder.Parent = propFolder
				end
			end
		end
		dropOldChunks(clock)
	end

	-- 3. build what's missing, nearest chunk first, a few parts a frame
	if budget > 0 then
		local order: { Chunk } = {}
		for i in active do
			local c = chunks[i]
			c.lastWanted = clock
			if c.built < #c.items then
				table.insert(order, c)
			end
		end
		table.sort(order, function(a, b)
			return math.abs((a.index + 0.5) * A.Chunk - camZ) < math.abs((b.index + 0.5) * A.Chunk - camZ)
		end)
		for _, c in order do
			while c.built < #c.items and budget > 0 do
				c.built += 1
				local item = c.items[c.built]
				local _, anim = ZoneArt.build(Config, Data, item, c.folder)
				if anim then
					table.insert(c.anims, anim)
				end
				budget -= ZoneArt.itemParts(Data, item)
			end
			if budget <= 0 then
				break
			end
		end
	end

	-- 4. move what's close enough to see moving
	for _, f in fixed do
		if f.shown and f.anim and math.abs(f.item.pos.Z - camZ) < A.AnimRange then
			ZoneArt.animate(f.anim, clock, bulk)
		end
		if f.shown and f.zap and math.abs(f.item.pos.Z - camZ) < A.AnimRange and clock >= f.nextZap then
			f.nextZap = clock + f.zap.every
			local Z = A.Zap
			Juice.lightning(f.zap.top, Z.Color, Z.Height, Z.Width)
		end
	end
	for i in active do
		local c = chunks[i]
		for _, anim in c.anims do
			if math.abs(anim.root.Position.Z - camZ) < A.AnimRange then
				ZoneArt.animate(anim, clock, bulk)
			end
		end
	end
end)
