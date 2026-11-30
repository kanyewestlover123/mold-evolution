--!strict
-- Net: every remote in the game, declared in one place.
--
-- Plain RemoteEvents in ReplicatedStorage/MoldEvolutionNet, created by the
-- server, awaited by the client. A name not on this list is a bug.
--
-- Client -> server remotes carry INTENT only (CLAUDE.md rule 4). The server
-- validates every argument; Net.onServer adds a per-player rate limit and
-- isolates handler errors so one bad packet cannot break the service.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local FOLDER_NAME = "MoldEvolutionNet"
local CLIENT_WAIT_TIMEOUT = 15

export type EventName =
	-- client -> server (intent)
	"EquipMold" -- (moldId: string)
	| "BuyMold" -- (moldId: string)
	| "Hatch" -- (eggIndex: number, count: number) 1, or 3 with the pass
	| "SetAutoHatch" -- (eggIndex: number | nil) auto-hatch pass only
	| "EquipSpore" -- (sporeId: string, variant: string)
	| "EquipBest" -- ()
	| "UnequipSpore" -- (sporeId: string, variant: string)
	| "FuseSpore" -- (sporeId: string, variant: string)
	| "Rebirth" -- ()
	| "TrainingTap" -- () bonus rep on the current pad
	| "EnterZone" -- (zone: number)
	| "LeaveZone" -- ()
	| "TeleportZone" -- (zone: number) pay coins to start a run at that zone
	| "BuyProduct" -- (kind: string) "vip" | "hatch3x" | "autoHatch" | "slotFill" | "trainingBoost" | "coinBoost"
	-- server -> client
	| "State" -- (snapshot) everything the HUD shows
	| "PortalOffer" -- (zone: number, atRisk: number, gate: Vector3)
	| "FightStart" -- (info) zone, server start time, units
	| "FightUpdate" -- (health, unitHealth[]) owner only
	| "FightUnits" -- (snapshot: buffer) owner only, unreliable, every tick (Core/Chase.encode)
	| "FightEvent" -- (kind, data) infected / hit / disinfected / cleared
	| "FightEnd" -- ()
	| "Hatched" -- (results[], eggIndex)
	| "AutoHatch" -- (eggIndex: number | nil) auto-hatch is running on that egg, or stopped
	| "Notify" -- (text) short message for the player
	| "Sfx" -- (soundId) a sound only this player hears (purchase, rebirth)
	| "TrainingGain" -- (strength gained: number, bonus: boolean) display only

local ALL: { EventName } = {
	"EquipMold",
	"BuyMold",
	"Hatch",
	"SetAutoHatch",
	"EquipSpore",
	"EquipBest",
	"UnequipSpore",
	"FuseSpore",
	"Rebirth",
	"TrainingTap",
	"EnterZone",
	"LeaveZone",
	"TeleportZone",
	"BuyProduct",
	"State",
	"PortalOffer",
	"FightStart",
	"FightUpdate",
	"FightUnits",
	"FightEvent",
	"FightEnd",
	"Hatched",
	"AutoHatch",
	"Notify",
	"Sfx",
	"TrainingGain",
}

-- Sent every tick and only the newest matters: a lost one is replaced by the
-- next, so these are UnreliableRemoteEvents (server -> client only).
local UNRELIABLE: { [string]: boolean } = {
	FightUnits = true,
}

local Net = {}

local function serverFolder(): Folder
	assert(RunService:IsServer(), "Net.server is server-only")
	local folder = ReplicatedStorage:FindFirstChild(FOLDER_NAME)
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = FOLDER_NAME
		folder.Parent = ReplicatedStorage
	end
	return folder :: Folder
end

--- Server: get (or create) a remote.
function Net.server(name: EventName): RemoteEvent
	assert(not UNRELIABLE[name], `{name} is unreliable: use Net.serverUnreliable`)
	local folder = serverFolder()
	local existing = folder:FindFirstChild(name)
	if existing and existing:IsA("RemoteEvent") then
		return existing
	end
	local remote = Instance.new("RemoteEvent")
	remote.Name = name
	remote.Parent = folder
	return remote
end

--- Server: get (or create) an unreliable remote (names in UNRELIABLE only).
function Net.serverUnreliable(name: EventName): UnreliableRemoteEvent
	assert(UNRELIABLE[name], `{name} is not an unreliable remote`)
	local folder = serverFolder()
	local existing = folder:FindFirstChild(name)
	if existing and existing:IsA("UnreliableRemoteEvent") then
		return existing
	end
	local remote = Instance.new("UnreliableRemoteEvent")
	remote.Name = name
	remote.Parent = folder
	return remote
end

--- Server: create every remote up front so clients never wait on a missing one.
function Net.createAll()
	for _, name in ALL do
		if UNRELIABLE[name] then
			Net.serverUnreliable(name)
		else
			Net.server(name)
		end
	end
end

local lastCall: { [Player]: { [string]: number } } = {}

--- Server: listen with a minimum interval per player and error isolation.
--- The handler receives untrusted arguments typed `unknown`; validate them.
function Net.onServer(name: EventName, minInterval: number, handler: (Player, ...unknown) -> ())
	Net.server(name).OnServerEvent:Connect(function(player: Player, ...: unknown)
		local now = os.clock()
		local mine = lastCall[player]
		if not mine then
			mine = {}
			lastCall[player] = mine
		end
		local last = mine[name]
		if last and now - last < minInterval then
			return
		end
		mine[name] = now
		local ok, err = pcall(handler, player, ...)
		if not ok then
			warn(`[Net] {name} from {player.Name} failed: {err}`)
		end
	end)
end

function Net.forget(player: Player)
	lastCall[player] = nil
end

--- Client: wait for a remote. Returns nil on timeout so one missing remote
--- degrades one feature instead of erroring the whole client.
function Net.client(name: EventName): RemoteEvent?
	local folder = ReplicatedStorage:WaitForChild(FOLDER_NAME, CLIENT_WAIT_TIMEOUT)
	if not folder then
		warn(`[Net] no {FOLDER_NAME} after {CLIENT_WAIT_TIMEOUT}s`)
		return nil
	end
	local remote = folder:WaitForChild(name, CLIENT_WAIT_TIMEOUT)
	if not remote or not remote:IsA("RemoteEvent") then
		warn(`[Net] remote {name} never arrived`)
		return nil
	end
	return remote
end

--- Client: wait for an unreliable remote (server -> client only).
function Net.clientUnreliable(name: EventName): UnreliableRemoteEvent?
	local folder = ReplicatedStorage:WaitForChild(FOLDER_NAME, CLIENT_WAIT_TIMEOUT)
	local remote = folder and folder:WaitForChild(name, CLIENT_WAIT_TIMEOUT)
	if not remote or not remote:IsA("UnreliableRemoteEvent") then
		warn(`[Net] unreliable remote {name} never arrived`)
		return nil
	end
	return remote
end

--- Client: fire intent to the server, silently skipped if the remote is missing.
function Net.send(name: EventName, ...: any)
	local r = Net.client(name)
	if r then
		r:FireServer(...)
	end
end

return Net
