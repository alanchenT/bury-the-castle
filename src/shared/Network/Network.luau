local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local RunContext = require("@Shared/RunContext")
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
				Singularity = 2,
			}),
			EffectData = p.partial({
				CFrame = p.cframe,
				Variant = p.u8,
				Scale = p.f16,
				Position = p.vector3,
				EntityId = p.u16,
				Delay = p.f32,
				Team = p.u8,
				Lifetime = p.f32,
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

	PlayerKnockback = {
		Protocol = p.build(p.table({
			Velocity = p.vector3,
		})),
		Reliability = "RELIABLE",
	},

	EntityIndicator = {
		Protocol = p.build(p.table({
			Type = p.bitfield({
				Damage = true,
				Kill = true,
			}),
			EntityId = p.u16,
			Params = p.partial({
				Damage = p.u32,
			}),
		})),
		Reliability = "UNRELIABLE",
	},

	KillFeed = {
		Protocol = p.build(p.table({
			TargetId = p.u16,
			KillerId = p.optional(p.u16),
			AssistId = p.optional(p.u16),
			KillTypes = p.array(p.keys(require("@Core/KillTypes"))),
		})),
		Reliability = "RELIABLE",
	},

	DeathEffect = {
		Protocol = p.build(p.table({
			Type = p.keys({
				Ragdoll = 0,
				RagdollStiff = 1, -- No KB

				DecapitatedRagdoll = 3,
				DecapitatedRagdollStiff = 4,

				DecapitatedRagdollStiffBody = 5, -- Only the head flies

				Gib = 10,
				BreakJoints = 11, -- Like the default Roblox death (gibs without velocity)

				Headshot = 20,
				Backstab = 21,
				Decapitation = 22,
			}),
			EntityId = p.u16,
			Params = p.partial({
				Velocity = p.vector3,
			}),
		})),
		Reliability = "UNRELIABLE",
	},

	-- TODO: This should yield the client
	ChangeClass = {
		Protocol = p.build(p.table({
			Class = p.keys(require("@Shared/Character/Definitions/PlayerClass")),
		})),

		Reliability = "RELIABLE",
	},

	UpdateInventory = {
		Protocol = p.build(p.table({
			ClassId = p.u8,
			SlotId = p.u8,
		})),
		Reliability = "RELIABLE",
	},
}

local localPlayer = Players.LocalPlayer

local networkEvents: { [string]: NetworkEvent } = {}
local networkEventOrder: { string } = {}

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

function Network.Create(eventName: string, definition: any): NetworkEvent
	table.insert(networkEventOrder, eventName)
	table.sort(networkEventOrder)

	local networkEvent = NetworkEvent.new(definition)
	networkEvents[eventName] = networkEvent

	-- Update all IDs
	for i, eventName in networkEventOrder do
		networkEvents[eventName].Id = i
	end

	return networkEvent
end

for eventName, definition in DEFINITIONS :: { [string]: any } do
	Network.Create(eventName, definition)
end

if RunContext.IsClient then
	NetworkReliableEvent.OnClientEvent:Connect(function(b: buffer)
		receive(b, localPlayer)
	end)

	NetworkUnreliableEvent.OnClientEvent:Connect(function(b: buffer)
		receive(b, localPlayer)
	end)
end

if RunContext.IsServer then
	NetworkReliableEvent.OnServerEvent:Connect(function(player: Player, b: buffer)
		receive(b, player)
	end)

	NetworkUnreliableEvent.OnServerEvent:Connect(function(player: Player, b: buffer)
		receive(b, player)
	end)
end

return Network
