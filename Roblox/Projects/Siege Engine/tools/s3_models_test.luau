-- Build every catalog silhouette in all stages and mutation variants outside Studio.
local fs = require('@lune/fs')
local luau = require('@lune/luau')
local rb = require('./model_runtime')
local serde = require('@lune/serde')
local env = setmetatable({Instance=rb.Instance, Vector3=rb.Vector3, CFrame=rb.CFrame, Color3=rb.Color3, Enum=rb.Enum}, {__index=_G})
local function load(p) return luau.load(fs.readFile(p), {environment=env})() end
local cfg = load('src/ReplicatedStorage/Config.lua')
local pm = load('src/ReplicatedStorage/PlantModels.lua')
-- S20: the Blender plants of zones 7-20 (in Studio PlantModels finds this next to itself)
pm.ArtData = load('src/ReplicatedStorage/PlantArtData.lua')
env.game = {GetService=function() return {WaitForChild=function(_,name) return name end} end}
env.require = function(name)
    if name == 'PlantModels' then return pm end
    if name == 'Config' then return cfg end
    error('Unexpected model dependency '..tostring(name))
end
local cm = load('src/ReplicatedStorage/CritterModels.lua')
local roster = cfg.Critters
if roster[1].Shape ~= 'Plant' then
    -- Visual work can be verified before partner catalog integration.
    roster = {}
    local doc = fs.readFile('C:/Users/OPT/Desktop/Roblox/Design/S3 plant roster and interfaces.md')
    for zone, name, kind, crown in doc:gmatch('| ([^|\n]+) | ([^|\n]+) | ([^|\n]+) | ([^|\n]+) | [^|\n]+ |') do
        if cfg.PlantArt.Shapes[kind] then
            table.insert(roster, {Id=name:gsub(' ',''),Name=name,PlantKind=kind,Crown=crown,Shape='Plant',Size=1,Body=rb.Color3.fromRGB(100,200,100),Accent=rb.Color3.fromRGB(255,200,70)})
        end
    end
end
assert(#roster == #cfg.Critters and #roster == 256, 'all 256 species must be modeled (S17: 140; 2026-11-18: +116)')
local gallery = {}
local maximum = 0
local geometry = {}
for _, def in roster do
    assert(cfg.PlantArt.Shapes[def.PlantKind], def.Id..' missing silhouette')
    assert(cfg.PlantArt.Crowns[def.Crown], def.Id..' missing crown')
    local signature = def.PlantKind..'/'..def.Crown
    -- S20: zones 7-20 have their own Blender models (one each); zones 1-6 keep unique kind/crown pairs
    if pm.authored(cfg, def) then
        assert(def.Band >= 7, def.Id..' zone 1-6 plants keep their S3/S11 look')
        assert(not geometry['art:'..def.Id], 'duplicate model '..def.Id)
        geometry['art:'..def.Id] = true
    else
        assert(def.Band <= 6, def.Id..' (zone '..def.Band..') has no S20 Blender model')
        assert(not geometry[signature], 'duplicate geometry '..signature)
        geometry[signature] = true
    end
    local carried = cm.build(def, nil)
    assert(carried.Name == def.Id and carried:GetAttribute('Stage') == 3, 'carry/garden adapter must use the full plant')
    for _,p in carried:GetChildren() do
        -- S20: Snoozebud and the Slumberking sleep on purpose (Z bubbles)
        if p.Name=='EyeOpen' and not carried:GetAttribute('Sleepy') then assert(p.Transparency==0, 'carried plants must be awake') end
    end
    carried:Destroy()
    for _, mutation in {false, unpack(cfg.Mutations)} do
        for stage=1,3 do
            local m = pm.build(cfg, def, mutation or nil, stage)
            assert(m.PrimaryPart and m.PrimaryPart.Anchored)
            local count, maxY = 0, 0
            pm.setEyes(m, true)
            local parts = {}
            for _, p in m:GetChildren() do
                if p:IsA('BasePart') then
                    count += 1
                    assert(not p.CanCollide and not p.CanTouch and not p.CanQuery)
                    assert(p.Size.X > 0 and p.Size.Y > 0 and p.Size.Z > 0)
                    if p ~= m.PrimaryPart then assert(p:FindFirstChildWhichIsA('WeldConstraint'), 'unwelded plant part') end
                    if p.Transparency < 1 then
                        local vertices = {}
                        for _,x in {-1,1} do for _,y in {-1,1} do for _,z in {-1,1} do
                            local v = p.CFrame:PointToWorldSpace(rb.Vector3.new(x*p.Size.X/2,y*p.Size.Y/2,z*p.Size.Z/2))
                            maxY = math.max(maxY,v.Y)
                            table.insert(vertices, {v.X,v.Y,v.Z})
                        end end end
                        table.insert(parts,{vertices=vertices,color={p.Color.R,p.Color.G,p.Color.B}})
                    end
                end
            end
            maximum=math.max(maximum,count)
            assert(count <= cfg.PlantArt.MaxParts, def.Id..' exceeds phone part budget')
            assert(maxY <= m:GetAttribute('Height') + 0.01, def.Id..' exceeds camera height')
            if stage==3 and not mutation then table.insert(gallery,{name=def.Name,parts=parts}) end
            pm.setEyes(m,false)
            for _,p in m:GetChildren() do
                if p.Name=='EyeOpen' then assert(p.Transparency==1) end
                if p.Name=='EyeShut' then assert(p.Transparency==0) end
            end
            -- A reveal positions each stage BEFORE parenting it to Workspace.
            -- Every visible piece must travel with the invisible root, even
            -- without an active weld assembly (and on the first frame).
            local offsets = {}
            for _,p in m:GetChildren() do
                if p:IsA('BasePart') then offsets[p] = p.CFrame end
            end
            for _,target in {rb.CFrame.new(13,-50,2800), rb.CFrame.new(13,1,2800)*rb.CFrame.Angles(0,0.7,0)} do
                pm.place(m,target)
                for p,offset in offsets do
                    local actual = target:ToObjectSpace(p.CFrame)
                    assert((actual.Position-offset.Position).Magnitude < 0.002, def.Id..' visible piece left behind during reveal')
                    assert((actual.LookVector-offset.LookVector).Magnitude < 0.002, def.Id..' piece failed to turn with plant')
                end
            end
            m:Destroy()
        end
    end
end
fs.writeDir('build')
fs.writeFile('build/plant-gallery.json',serde.encode('json',gallery))
print('PASS: '..#roster..' species (zones 1-6 S3/S11 kinds, zones 7-20 own S20 Blender models), all three stages, all existing mutations, welded/collision-free, maximum '..maximum..' parts. Gallery exported from actual model geometry.')
