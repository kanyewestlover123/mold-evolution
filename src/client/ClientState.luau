--!strict
-- ClientState: the latest server snapshot (display only, never trusted back).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Net = require(ReplicatedStorage:WaitForChild("Shared").Net)

local ClientState = {}

ClientState.data = nil :: { [string]: any }?
local listeners: { (any) -> () } = {}

function ClientState.onChange(cb: (any) -> ())
	table.insert(listeners, cb)
	if ClientState.data then
		task.spawn(cb, ClientState.data)
	end
end

function ClientState.start()
	local remote = Net.client("State")
	if not remote then
		return
	end
	remote.OnClientEvent:Connect(function(snap)
		ClientState.data = snap
		for _, cb in listeners do
			task.spawn(cb, snap)
		end
	end)
end

return ClientState
