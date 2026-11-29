--!strict
-- Plots: gives each player who joins a free plot, and frees it when they leave.
-- The plot's OwnerUserId attribute is set and the gate sign shows the owner's name.

local Players = game:GetService("Players")

local Plots = {}

local plotsFolder: Instance
local owned: { [Player]: Model } = {}

local function setSign(plot: Model, text: string)
	local pen = plot:FindFirstChild("Pen")
	local sign = pen and pen:FindFirstChild("OwnerSign")
	if not sign then
		return
	end
	for _, gui in sign:GetChildren() do
		local label = gui:FindFirstChild("Text")
		if label and label:IsA("TextLabel") then
			label.Text = text
		end
	end
end

local function claim(player: Player)
	for i = 1, #plotsFolder:GetChildren() do
		local plot = plotsFolder:FindFirstChild("Plot" .. i)
		if plot and plot:IsA("Model") and plot:GetAttribute("OwnerUserId") == 0 then
			plot:SetAttribute("OwnerUserId", player.UserId)
			owned[player] = plot
			player:SetAttribute("PlotId", i)
			setSign(plot, player.DisplayName .. "'s Plot")
			return
		end
	end
	warn("[Siege Engine] No free plot for " .. player.Name)
end

local function release(player: Player)
	local plot = owned[player]
	if plot then
		plot:SetAttribute("OwnerUserId", 0)
		setSign(plot, "Empty Plot")
		owned[player] = nil
	end
end

function Plots.Get(player: Player): Model?
	return owned[player]
end

function Plots.Start(map: Instance)
	plotsFolder = map:WaitForChild("Plots")
	Players.PlayerAdded:Connect(claim)
	Players.PlayerRemoving:Connect(release)
	for _, p in Players:GetPlayers() do
		if not owned[p] then
			claim(p)
		end
	end
end

return Plots
