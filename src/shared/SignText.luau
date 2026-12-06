--!strict
-- SignText: floating world signs with no plate (Lord, 4 December 2026).
--
-- A sign is a BillboardGui of stacked text lines with a black outline and no
-- box. Line 1 ("Name") is the name and is always white. Later lines
-- ("Detail1", "Detail2", ...) are details: the server writes them white, and the
-- client recolours them per player, green when the thing is available to that
-- player and red when it is not (SignText.setState).
local SignText = {}

SignText.white = Color3.new(1, 1, 1)
SignText.green = Color3.fromHex("63FF4F")
SignText.red = Color3.fromHex("FF4B4B")

local BLACK = Color3.new(0, 0, 0)
local FONT = Font.new("rbxasset://fonts/families/FredokaOne.json", Enum.FontWeight.Bold)
local NAME_WEIGHT = 1.25
local DETAIL_WEIGHT = 1
local OUTLINE = 2.5

--- Build a sign (unparented). `width` and `lineStuds` are in studs: the sign is
--- sized by scale, so it shrinks with distance like the thing it labels.
function SignText.build(text: string, width: number, lineStuds: number): BillboardGui
	local lines = text:split("\n")
	local total = 0
	for i in lines do
		total += if i == 1 then NAME_WEIGHT else DETAIL_WEIGHT
	end
	local gui = Instance.new("BillboardGui")
	gui.Name = "InfoSign"
	gui.Size = UDim2.fromScale(width, total * lineStuds)
	-- Not always on top: overlapping signs then sort by depth, nearest in front.
	gui.AlwaysOnTop = false
	gui.LightInfluence = 0
	local y = 0
	for i, line in lines do
		local weight = if i == 1 then NAME_WEIGHT else DETAIL_WEIGHT
		local label = Instance.new("TextLabel")
		label.Name = if i == 1 then "Name" else `Detail{i - 1}`
		label.BackgroundTransparency = 1
		label.Position = UDim2.fromScale(0, y / total)
		label.Size = UDim2.fromScale(1, weight / total)
		label.FontFace = FONT
		label.TextScaled = true
		label.TextColor3 = SignText.white
		label.Text = string.upper(line)
		local stroke = Instance.new("UIStroke")
		stroke.Name = "TextOutline"
		stroke.Color = BLACK
		stroke.Thickness = OUTLINE
		stroke.LineJoinMode = Enum.LineJoinMode.Round
		stroke.Parent = label
		label.Parent = gui
		y += weight
	end
	return gui
end

--- The sign under `holder` (a stand model or part), if any.
function SignText.find(holder: Instance?): BillboardGui?
	local gui = holder and holder:FindFirstChild("InfoSign", true)
	return if gui and gui:IsA("BillboardGui") then gui else nil
end

--- Set one line's text (upper-cased). Nothing happens if the line is missing.
function SignText.setLine(gui: BillboardGui, line: string, text: string)
	local label = gui:FindFirstChild(line)
	if label and label:IsA("TextLabel") then
		label.Text = string.upper(text)
	end
end

--- Colour every detail line green (available) or red (not). The name stays white.
function SignText.setState(gui: BillboardGui, available: boolean)
	for _, label in gui:GetChildren() do
		if label:IsA("TextLabel") and label.Name ~= "Name" then
			label.TextColor3 = if available then SignText.green else SignText.red
		end
	end
end

return SignText
