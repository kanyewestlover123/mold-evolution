--!strict
-- Read-only presentation helpers shared by the quest guide and Index.
local View = {}

function View.columns(cfg: any, width: number): number
 local a = cfg.ProgressArt
 return math.max(2, math.floor((width + a.CellGap) / (a.CellMinWidth + a.CellGap)))
end

function View.groups(cfg: any, gm: any): {any}
 local groups, byBand = {}, {}
 for _, def in gm.indexList(cfg) do
  local group = byBand[def.Band]
  if not group then
   group = {band=def.Band, name=(if cfg.Bands[def.Band].Emoji then cfg.Bands[def.Band].Emoji .. " " else "") .. cfg.Bands[def.Band].Name, plants={}} -- S21: emoji
   byBand[def.Band] = group
   table.insert(groups, group)
  end
  table.insert(group.plants, def)
 end
 table.sort(groups, function(a,b) return a.band < b.band end)
 for _, group in groups do
  table.sort(group.plants, function(a,b)
   local ar, br = gm.rarityIndex(cfg,a.Rarity), gm.rarityIndex(cfg,b.Rarity)
   return if ar == br then a.Id < b.Id else ar < br
  end)
 end
 return groups
end

function View.target(map: Instance, player: Player): Instance?
 local kind = player:GetAttribute("QuestTarget")
 local launch = map:FindFirstChild("Launch")
 if kind == "Garden" or kind == "Trainer" then
  local plots = map:FindFirstChild("Plots")
  local plot = plots and plots:FindFirstChild("Plot" .. tostring(player:GetAttribute("PlotId")))
  return plot and plot:FindFirstChild(if kind == "Garden" then "Pen" else "CrankStation")
 end
 if not launch then return nil end
 if kind == "ThrowSpot" then return launch:FindFirstChild("LaunchPad") end
 if kind == "SellStall" then return launch:FindFirstChild("SellStall") end
 if kind == "SeedStands" then
  local stands = launch:FindFirstChild("SeedStands")
  if stands then
   for _, stand in stands:GetChildren() do
    if stand:GetAttribute("BallIndex") == player:GetAttribute("QuestTargetIndex")
     or stand:GetAttribute("SeedIndex") == player:GetAttribute("QuestTargetIndex") then return stand end
   end
  end
  -- Hub stands were removed in the accepted pre-S6 cleanup. Guide to the
  -- existing plot shop without changing the server's quest contract.
  local plots = map:FindFirstChild("Plots")
  local plot = plots and plots:FindFirstChild("Plot" .. tostring(player:GetAttribute("PlotId")))
  return plot and plot:FindFirstChild("BallShop")
 end
 return nil
end

function View.position(target: Instance?): Vector3?
 if not target then return nil end
 if target:IsA("BasePart") then return target.Position end
 if target:IsA("Model") then return target:GetPivot().Position end
 return nil
end

function View.guideVisible(player: Player): boolean
 return player:GetAttribute("ShowGuide") == true and player:GetAttribute("CameraBusy") ~= true
  and player:GetAttribute("ThrowPresentationBusy") ~= true and player:GetAttribute("Training") ~= true and player:GetAttribute("UiBusy") ~= true

end

return View
