--!strict
local TweenService = game:GetService("TweenService")
local Ui = require(script.Parent.Ui)

local FightUi = {}
local overlay: Frame?

function FightUi.onFightEnd()
	if overlay and overlay.Name ~= "ui_disinfected" then
		FightUi.dismiss()
	end
end

local at, size = UDim2.new, UDim2.fromOffset
local color = Ui.colors

function FightUi.dismiss()
	if overlay then
		overlay:Destroy()
		overlay = nil
	end
end

local function resultStage(id: string, duration: number): Frame
	FightUi.dismiss()
	local stage = Ui.layer(Ui.root(), id, UDim2.new(), UDim2.fromScale(1, 1))
	stage.ZIndex = 20
	overlay = stage
	task.delay(duration, function()
		if overlay == stage then
			FightUi.dismiss()
		end
	end)
	return stage
end

function FightUi.disinfected(stake: number, infected: number?, total: number?)
	local stage = resultStage("ui_disinfected", 1.65)
	local banner = Ui.panel("ui_disinfected", at(0.5, -243, 0.37, -44), size(486, 88), stage)
	Ui.text(banner, "Title", "DISINFECTED!", size(12, 3), size(462, 68), 47)
	for _, top in { true, false } do
		local rail = Ui.layer(
			stage,
			"Hazard",
			at(0, 0, if top then 0 else 1, if top then 0 else -10),
			at(1, 0, 0, 10)
		)
		rail.ClipsDescendants = true
		rail.BackgroundTransparency = 0.1
		rail.BackgroundColor3 = color.ink
		for i = 0, 31 do
			local stripe = Ui.layer(rail, "Stripe", at(i / 31, -9, 0, -5), size(14, 20))
			stripe.Rotation = 35
			stripe.BackgroundTransparency = 0
			stripe.BackgroundColor3 = color.yellow
		end
	end
	local detail = if stake > 0
		then `{Ui.short(stake)} UNBANKED COINS LOST`
		elseif infected and total then `BACK TO THE ENTRANCE  ·  {infected}/{total} STAY INFECTED`
		else "BACK TO THE ENTRANCE"
	Ui.text(stage, "Detail", detail, at(0.5, -285, 0.37, 53), size(570, 31), 22)
	banner.Rotation = -3
	TweenService:Create(banner, TweenInfo.new(0.23, Enum.EasingStyle.Quart), { Rotation = 0 })
		:Play()
	Ui.pop(banner)
end

return FightUi
