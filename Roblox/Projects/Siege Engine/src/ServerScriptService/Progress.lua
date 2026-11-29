--!strict
-- Progress (S8): a tiny message board between server scripts.
-- The throw, plant, shop and training scripts post what a player just did, and
-- the quest script listens. Nothing here is sent to phones.
--
--   Progress.Note(player, event, data?)   event: "Throw", "Grow", "Plant", "Sell",
--                                         "Bought", "Trained", "Expanded"
--                                         data for "Grow": { rarity = "Epic" }
--   Progress.Listen(fn)                   fn(player, event, data)

local Progress = {}

local listeners: { (Player, string, any) -> () } = {}

function Progress.Note(player: Player, event: string, data: any?)
	for _, fn in listeners do
		local ok, err = pcall(fn, player, event, data)
		if not ok then
			warn("[Progress] " .. tostring(err))
		end
	end
end

function Progress.Listen(fn: (Player, string, any) -> ())
	table.insert(listeners, fn)
end

return Progress
