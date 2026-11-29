local fs=require('@lune/fs')
local rb=require('@lune/roblox')
local root='C:/Users/Selim/Desktop/Roblox/Projects/Siege Engine'
local world=rb.deserializePlace(fs.readFile(root..'/SiegeEngine.rbxl'))
local count=0
local function scan(folder,path)
 for _,o in folder:GetChildren() do
  if o:IsA('LuaSourceContainer') then
   local suffix=if o:IsA('LocalScript') then '.client.lua' elseif o:IsA('Script') then '.server.lua' else '.lua'
   local file=path..'/'..o.Name..suffix
   assert(string.gsub(o.Source,'\r\n','\n')==string.gsub(fs.readFile(root..'/'..file),'\r\n','\n'),'stale source '..file)
   count+=1
  elseif o:IsA('Folder') then scan(o,path..'/'..o.Name) end
 end
end
scan(world:GetService('ReplicatedStorage'),'src/ReplicatedStorage')
scan(world:GetService('ServerScriptService'),'src/ServerScriptService')
scan(world:GetService('StarterPlayer'):FindFirstChild('StarterPlayerScripts'),'src/StarterPlayerScripts')
assert(count==27)
local old=rb.deserializePlace(fs.readFile('build/s4-backup/SiegeEngine.before-s4.rbxl'))
local function geometry(w)
 local a={}
 for _,p in w:GetService('Workspace'):GetDescendants() do
  if p:IsA('BasePart') then table.insert(a,p.Name..tostring(p.CFrame)..tostring(p.Size)..tostring(p.Color)) end
 end
 table.sort(a)
 return table.concat(a,'\n'),#a
end
local a,n=geometry(old)
local b,m=geometry(world)
assert(a==b and n==m,'map geometry changed')
print(`PASS: all {count} saved scripts match canonical source; all {n} existing map parts retain name, position, size and color.`)
