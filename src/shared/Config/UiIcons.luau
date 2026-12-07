--!strict
-- HUD and store icons (2026-12-02), drawn in the style of the Shop UI tutorial
-- references: chunky glossy objects with a thick dark outline.
-- Source: design/figcraft/Mold Evolution UI remake.figcraft, page "Icons (reference style)".
-- SVGs: design/figcraft/icons/svg/ (made by design/figcraft/icons/make_icons.py).
-- PNGs (256 px): design/figcraft/icons/png/, uploaded to Roblox as these images.
--
-- Keys are the names the code passes to Ui.icon(). A designer ImageLabel named
-- ui_icon_<name> in ReplicatedStorage/Assets/ui still wins over this table, so
-- new art can land without code changes.

local UiIcons: { [string]: string } = {
	store = "rbxassetid://111023123831833", -- red basket (from the reference basket)
	spores = "rbxassetid://99307311068031", -- fluffy spore critter
	rebirth = "rbxassetid://87014244529216", -- orb with a sprout and gold cycle arrows
	teleport = "rbxassetid://114468352912725", -- swirl portal in a purple arch
	coin = "rbxassetid://73125385593650", -- thick gold coin with the diamond stamp
	infection = "rbxassetid://122494026687397", -- slime mold (strength)
	trainingBoost = "rbxassetid://84196673857252", -- lightning bolt
	coinBoost = "rbxassetid://129584268912841", -- coin stack with an up arrow
	vip = "rbxassetid://135386068230980", -- jewelled crown
	slotFill = "rbxassetid://124582524884868", -- gold padlock with a plus (from the reference padlock)
	hatch3x = "rbxassetid://75084770447054", -- three eggs
	autoHatch = "rbxassetid://77327550978019", -- egg with cycle arrows
	gift1 = "rbxassetid://112494948107177", -- playtime gift boxes, plain to best (assets/ui/gifts/)
	gift2 = "rbxassetid://129267639717838",
	gift3 = "rbxassetid://85778819390245",
	gift4 = "rbxassetid://89158814415785",
	gift5 = "rbxassetid://82785019288396",
}

return UiIcons
