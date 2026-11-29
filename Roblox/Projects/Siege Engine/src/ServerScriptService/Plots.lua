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

-- S10 fix: players appear in their own garden (on join and every respawn), so
-- they always know which garden is theirs. With no free garden they keep the
-- shared spawn.
local function sendHome(player: Player, char: Model)
	local plot = owned[player]
	local spot = plot and plot:FindFirstChild("GardenSpawn")
	if not (spot and spot:IsA("BasePart")) then
		return
	end
	-- the character can exist a moment before it is put in the world
	local waited = 0
	while not char:IsDescendantOf(workspace) and waited < 10 do
		waited += task.wait(0.05)
	end
	local root = char:WaitForChild("HumanoidRootPart", 10)
	if not root or not char:IsDescendantOf(workspace) or owned[player] ~= plot then
		return
	end
	-- let Roblox finish placing the character at the default spawn first, then
	-- move it; check once more in case the first move landed before the spawn did
	for _ = 1, 2 do
		task.wait(0.15)
		if not char:IsDescendantOf(workspace) or owned[player] ~= plot then
			return
		end
		if (char:GetPivot().Position - spot.Position).Magnitude > 8 then
			char:PivotTo(spot.CFrame)
			-- tells the player's camera to swing round behind them (Hud.client)
			player:SetAttribute("HomeArrival", ((player:GetAttribute("HomeArrival") :: number?) or 0) + 1)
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
			setSign(plot, player.DisplayName .. "'s Garden")
			player.CharacterAdded:Connect(function(char)
				sendHome(player, char)
			end)
			if player.Character then
				task.spawn(sendHome, player, player.Character)
			end
			return
		end
	end
	warn("[Throw Seeds] No free plot for " .. player.Name)
end

local function release(player: Player)
	local plot = owned[player]
	if plot then
		plot:SetAttribute("OwnerUserId", 0)
		setSign(plot, "Empty Garden")
		owned[player] = nil
	end
end

-- S22 (Selim): after a throw the player is moved back to their garden gate,
-- carrying the new plant. Returns true if they were moved.
function Plots.SendHome(player: Player, furtherIn: number?): boolean
	local plot = owned[player]
	local spot = plot and plot:FindFirstChild("GardenSpawn")
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not (spot and spot:IsA("BasePart") and char and hum and hum.Health > 0) then
		return false
	end
	if (char:GetPivot().Position - spot.Position).Magnitude <= 8 then
		return false -- already home
	end
	-- GardenSpawn faces out of the gate; turn round so they face into the garden to plant
	char:PivotTo(spot.CFrame * CFrame.Angles(0, math.pi, 0) * CFrame.new(0, 0, -(furtherIn or 0)))
	local root = char:FindFirstChild("HumanoidRootPart")
	if root and root:IsA("BasePart") then
		root.AssemblyLinearVelocity = Vector3.zero
	end
	-- the phone swings the camera round behind them and plays the arrival puff (Hud.client)
	player:SetAttribute("HomeArrival", ((player:GetAttribute("HomeArrival") :: number?) or 0) + 1)
	return true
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
