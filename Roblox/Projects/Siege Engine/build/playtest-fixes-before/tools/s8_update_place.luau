-- Verify the current normal-place sources, then update scripts while retaining its map.
local fs = require('@lune/fs')
local rb = require('@lune/roblox')
local args = require('@lune/process').args
local canonical = assert(args[1], 'canonical game folder required')
local output = args[2] or 'build/s8-normal.rbxl'
local world = rb.deserializePlace(fs.readFile(canonical .. '/SiegeEngine.rbxl'))
local function normalize(s) return s:gsub('\r\n', '\n') end
local geometry = {}
for _, p in world:GetService('Workspace'):GetDescendants() do
 if p:IsA('BasePart') and not p:GetFullName():find('Map.Leaderboards.',1,true) then table.insert(geometry, { p:GetFullName(), p.CFrame, p.Size, p.Color }) end
end
local count, added = 0, 0
local function update(folder, path)
 for _, name in fs.readDir(path) do
  local file = path .. '/' .. name
  if fs.isDir(file) then
   local child = assert(folder:FindFirstChild(name), 'missing folder ' .. file)
   update(child, file)
  elseif name:match('%.lua$') then
   local class = if name:match('%.client%.lua$') then 'LocalScript' elseif name:match('%.server%.lua$') then 'Script' else 'ModuleScript'
   local stem = name:gsub('%.client%.lua$', ''):gsub('%.server%.lua$', ''):gsub('%.lua$', '')
   local obj = folder:FindFirstChild(stem)
   if obj then
    assert(obj.ClassName == class, 'class mismatch ' .. file)
    assert(normalize(obj.Source) == normalize(fs.readFile(canonical .. '/' .. file)), 'saved source differs: ' .. file)
   else
    assert(not fs.isFile(canonical .. '/' .. file), 'missing existing saved script ' .. file)
    obj = rb.Instance.new(class); obj.Name = stem; obj.Parent = folder
    added += 1
   end
   obj.Source = fs.readFile(file)
   count += 1
  end
 end
end
update(world:GetService('ReplicatedStorage'), 'src/ReplicatedStorage')
update(world:GetService('ServerScriptService'), 'src/ServerScriptService')
update(world:GetService('StarterPlayer'):FindFirstChild('StarterPlayerScripts'), 'src/StarterPlayerScripts')
-- Only the three board models change: correct order, titles and name typography.
local baked = rb.deserializePlace(fs.readFile('build/s8-baked.rbxl'))
local oldBoards = assert(world:GetService('Workspace').Map:FindFirstChild('Leaderboards'))
local oldCount=0
for _,p in oldBoards:GetDescendants() do if p:IsA('BasePart') then oldCount+=1 end end
local boards=baked:GetService('Workspace').Map.Leaderboards:Clone()
local newCount=0
for _,p in boards:GetDescendants() do if p:IsA('BasePart') then newCount+=1 end end
assert(oldCount==newCount and oldCount==6, 'unexpected leaderboard geometry change')
oldBoards:Destroy();boards.Parent=world:GetService('Workspace').Map
fs.writeFile(output, rb.serializePlace(world))
local saved = rb.deserializePlace(fs.readFile(output))
local i = 0
for _, p in saved:GetService('Workspace'):GetDescendants() do
 if p:IsA('BasePart') and not p:GetFullName():find('Map.Leaderboards.',1,true) then
  i += 1
  local old = assert(geometry[i], 'extra map geometry')
  assert(p:GetFullName() == old[1] and p.CFrame == old[2] and p.Size == old[3] and p.Color == old[4], 'map geometry changed')
 end
end
assert(i == #geometry, 'map geometry lost')
local cfgEnv={Vector3=rb.Vector3,Color3=rb.Color3}
local cfg=require('@lune/luau').load(fs.readFile('src/ReplicatedStorage/Config.lua'),{environment=cfgEnv})()
local boardsSaved=saved:GetService('Workspace').Map.Leaderboards
for i,def in cfg.Leaderboards do
 local board=assert(boardsSaved:FindFirstChild('Leaderboard_'..def.Id))
 assert(board.Screen.BoardGui.Header.Title.Text==def.Title,'board title')
 assert(math.abs(board.Screen.CFrame.Position.X-(i-2)*cfg.Map.LeaderboardSpacing)<0.001,'board order')
 for row=1,cfg.LeaderboardRows do
  local labels=board.Screen.BoardGui.Rows:FindFirstChild('Row'..row)
  assert(labels:FindFirstChild('Name') and labels:FindFirstChild('Value'),'server label contract')
  assert(labels:FindFirstChild('Name').TextTruncate==rb.Enum.TextTruncate.AtEnd,'long names truncate')
 end
end
local verified = 0
local function verify(folder, path)
 for _, obj in folder:GetChildren() do
  if obj:IsA('LuaSourceContainer') then
   local suffix = if obj:IsA('LocalScript') then '.client.lua' elseif obj:IsA('Script') then '.server.lua' else '.lua'
   assert(normalize(obj.Source) == normalize(fs.readFile(path .. '/' .. obj.Name .. suffix)), 'source roundtrip mismatch')
   verified += 1
  elseif obj:IsA('Folder') then verify(obj, path .. '/' .. obj.Name) end
 end
end
verify(saved:GetService('ReplicatedStorage'), 'src/ReplicatedStorage')
verify(saved:GetService('ServerScriptService'), 'src/ServerScriptService')
verify(saved:GetService('StarterPlayer'):FindFirstChild('StarterPlayerScripts'), 'src/StarterPlayerScripts')
assert(verified == count)
print(`PASS: {verified} saved sources match, {added} scripts added, all {i} map parts retain name/transform/size/color; {output}`)
