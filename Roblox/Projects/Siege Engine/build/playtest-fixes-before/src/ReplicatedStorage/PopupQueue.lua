--!strict
-- Presentation scheduling only. Never grants, rolls or acknowledges a reward.
local Queue = {}
function Queue.new(config: any)
 local self: any = { pending = {}, current = nil, remaining = 0, clock = 0, sequence = 0 }
 function self:Push(item: any)
  local key = item.key or ((item.title or "") .. "|" .. (item.sub or ""))
  if (item.priority or config.NormalPriority) < config.RewardPriority then
   if self.current and self.current.key == key then return end
   for i, old in self.pending do
    if old.key == key then table.remove(self.pending, i); break end
   end
  end
  self.sequence += 1
  local entry = table.clone(item)
  entry.key, entry.order, entry.at = key, self.sequence, self.clock
  entry.priority = item.priority or config.NormalPriority
  table.insert(self.pending, entry)
  table.sort(self.pending, function(a, b) return a.priority > b.priority or (a.priority == b.priority and a.order < b.order) end)
  while #self.pending > config.MaxPending do table.remove(self.pending) end
 end
 function self:Step(dt: number, blocked: boolean, training: boolean)
  self.clock += dt
  -- Entering training parks a world toast so a level-up can use the same lane.
  if training and self.current and not self.current.training then
   self.current.seconds = self.remaining
   table.insert(self.pending,self.current)
   table.sort(self.pending,function(a,b) return a.priority > b.priority or (a.priority == b.priority and a.order < b.order) end)
   self.current, self.remaining = nil, 0
  end
  if self.current and not blocked and (not training or self.current.training) then
   self.remaining = math.max(0, self.remaining - dt)
   if self.remaining == 0 then self.current = nil end
  end
  if not self.current and not blocked then
   for i = #self.pending, 1, -1 do
    local item = self.pending[i]
    if item.priority < config.RewardPriority and self.clock - item.at > config.HintLifetime then table.remove(self.pending, i) end
   end
   for i, item in self.pending do
    if not training or item.training then
     self.current = table.remove(self.pending, i)
     self.remaining = item.seconds or config.Seconds
     break
    end
   end
  end
  return if not blocked and self.current and (not training or self.current.training) then self.current else nil
 end
 return self
end
return Queue
