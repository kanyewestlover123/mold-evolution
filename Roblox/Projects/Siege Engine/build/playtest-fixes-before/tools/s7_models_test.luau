-- Actual shared models with every base/weather combination at each growth stage.
local fs=require('@lune/fs')
local luau=require('@lune/luau')
local rb=require('./model_runtime')
local env={Instance=rb.Instance,Vector3=rb.Vector3,CFrame=rb.CFrame,Color3=rb.Color3,Enum=rb.Enum,ColorSequence=rb.ColorSequence,NumberSequence=rb.NumberSequence,NumberRange=rb.NumberRange,Vector2=rb.Vector2}
local function load(path)return luau.load(fs.readFile(path),{environment=env})()end
local cfg=load('src/ReplicatedStorage/Config.lua')
local pm=load('src/ReplicatedStorage/PlantModels.lua')
local gm=load('src/ReplicatedStorage/GameMath.lua')
env.game={GetService=function()return {WaitForChild=function(_,name)return name end}end}
env.require=function(name)return if name=='Config' then cfg else pm end
local cm=load('src/ReplicatedStorage/CritterModels.lua')
local count,maxParts=0,0
for _,def in cfg.Critters do
 for _,base in {false,'Giant','Golden','Rainbow'} do
  for _,weather in {'Wet','Shocked','Starry'} do
   for stage=1,3 do
    local m=pm.build(cfg,def,gm.mutation(cfg,base or ''),stage,gm.mutation(cfg,weather))
    assert(m:GetAttribute('WeatherLook')==weather)
    local e=assert(m:FindFirstChild('WeatherParticles',true))
    assert(e.Rate==cfg.MutationArt.Rate and e.LightEmission==0,'sparse unlit particles')
    local n=#m:GetDescendants();pm.applyWeather(cfg,m,gm.mutation(cfg,weather));assert(#m:GetDescendants()==n,'no duplicate effects')
    local parts=0
    for _,p in m:GetChildren()do if p:IsA('BasePart')then
     parts+=1;assert(not p.CanCollide and not p.CanTouch and not p.CanQuery)
     if p.Name=='Bit' and base=='Rainbow'then assert(p:GetAttribute('Paint'))end
     if p.Name=='Bit' and base=='Golden' and weather~='Wet'then assert(p.Color.R>p.Color.B,'gold preserved')end
    end end
    maxParts=math.max(parts,maxParts)
    assert(parts<=cfg.PlantArt.MaxParts,'phone part budget')
    local cf=rb.CFrame.new(250,15,-300)
    pm.place(m,cf);assert((m.PrimaryPart.CFrame.Position-cf.Position).Magnitude<0.01)
    m:Destroy();count+=1
   end
   local carry=cm.build(def,gm.mutation(cfg,base or ''),gm.mutation(cfg,weather))
   assert(carry:GetAttribute('WeatherLook')==weather,'carry/garden adapter forwards weather')
   carry:Destroy()
  end
 end
end
print(`PASS S7: {count} stacked model/stage builds plus shared carry adapters; idempotent, movable, collision-free; maximum {maxParts} parts`)
