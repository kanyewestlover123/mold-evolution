-- Lune has no physics assembly solver or native Model:PivotTo. Supply the
-- engine method for offline tests; moving a lone root intentionally does not
-- propagate through welds, so tests catch reliance on active physics welds.
local rb = require('@lune/roblox')
rb.implementMethod('Model', 'PivotTo', function(model, target)
    local delta = target * model.PrimaryPart.CFrame:Inverse()
    local frames = {}
    for _, part in model:GetDescendants() do
        if part:IsA('BasePart') then frames[part] = delta * part.CFrame end
    end
    for part, cf in frames do part.CFrame = cf end
end)
return rb
