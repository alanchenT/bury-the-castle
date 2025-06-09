local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")

local IS_CLIENT = RunService:IsClient()
local IS_SERVER = RunService:IsServer()

local NetworkEvent = require("./NetworkEvent")
local p = require("./Protocol")

local NetworkReliableEvent = ReplicatedStorage:WaitForChild("NetworkReliableEvent") :: RemoteEvent
local NetworkUnreliableEvent = ReplicatedStorage:WaitForChild("NetworkUnreliableEvent") :: UnreliableRemoteEvent

type NetworkEvent = NetworkEvent.NetworkEvent
type NetworkEventDefinition = NetworkEvent.NetworkEventDefinition

local DEFINITIONS = {
	Effect = {
		Protocol = p.build(p.table({
			Name = p.keys({
				Explosion = 0,
				EntityWorldModelEffect = 1,
			}),
			EffectData = p.partial({
				CFrame = p.cframe,
				Variant = p.u8,
				Scale = p.f16,
				Position = p.vector3,
				EntityId = p.u16,
				Delay = p.f32,
				Team = p.u8,
			}),
		})),
		Reliability = "UNRELIABLE",
	},

	LocalEntity = {
		Protocol = p.build(p.table({
			Buffer = p.buffer,
		})),
		Reliability = "RELIABLE",
	},

	EntityConstraint = {
		Protocol = p.build(p.table({
			Entity0 = p.u16,
			Entity1 = p.u16,
			Type = p.keys({
				Rope = 1,
			}),
		})),
	},
}

local localPlayer = Players.LocalPlayer

local networkEvents: { [string]: NetworkEvent } = {}
local networkEventOrder: { string } = {}

for eventName in DEFINITIONS do
	table.insert(networkEventOrder, eventName)
end
table.sort(networkEventOrder)

for i, eventName in networkEventOrder do
	networkEvents[eventName] = NetworkEvent.new(DEFINITIONS[eventName])
end

-- Don't need to separate this into another file
local function receive(sentBuffer: buffer, player: Player)
	local b = {
		Buffer = sentBuffer,
		Cursor = 0,
	}
	local length = buffer.len(sentBuffer)

	while b.Cursor < length do
		local eventId = buffer.readu8(sentBuffer, b.Cursor)
		b.Cursor += 1

		local networkEventName = networkEventOrder[eventId]
		local networkEvent = networkEvents[networkEventName]

		networkEvent:Receive(b, player)
	end
end

local Network = {}

function Network.Event(eventName: keyof<typeof(DEFINITIONS)>): NetworkEvent
	return networkEvents[eventName]
end

if IS_CLIENT then
	NetworkReliableEvent.OnClientEvent:Connect(function(b: buffer)
		receive(b, localPlayer)
	end)

	NetworkUnreliableEvent.OnClientEvent:Connect(function(b: buffer)
		receive(b, localPlayer)
	end)
end

if IS_SERVER then
	NetworkReliableEvent.OnServerEvent:Connect(function(player: Player, b: buffer)
		receive(b, player)
	end)

	NetworkUnreliableEvent.OnServerEvent:Connect(function(player: Player, b: buffer)
		receive(b, player)
	end)
end

return Network
