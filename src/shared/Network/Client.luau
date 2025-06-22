local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local RunContext = require("@Shared/RunContext")
local Types = require("@Types")

local NetworkReliableEvent = ReplicatedStorage:WaitForChild("NetworkReliableEvent") :: RemoteEvent
local NetworkUnreliableEvent = ReplicatedStorage:WaitForChild("NetworkUnreliableEvent") :: UnreliableRemoteEvent

type Buffer = Types.Buffer
type Protocol<T> = Types.Protocol<T>

local function newChannel(): Buffer
	return {
		Buffer = buffer.create(50000),
		Cursor = 0,
	}
end

local reliableChannel = newChannel()
local unreliableChannel = newChannel()

local function exportChannel(channel: Buffer): buffer
	local exported = buffer.create(channel.Cursor)
	buffer.copy(exported, 0, channel.Buffer, 0, channel.Cursor)

	-- Clear out buffer
	buffer.fill(channel.Buffer, 0, 0, channel.Cursor)
	channel.Cursor = 0

	return exported
end

local function writeId(channel: Buffer, id: number): ()
	buffer.writeu8(channel.Buffer, channel.Cursor, id)
	channel.Cursor += 1
end

local Client = {}

function Client.SendReliable<T>(eventId: number, protocol: Protocol<T>, data: T): ()
	writeId(reliableChannel, eventId)
	protocol.Serialize(reliableChannel, data)
end

function Client.SendUnreliable<T>(eventId: number, protocol: Protocol<T>, data: T): ()
	writeId(unreliableChannel, eventId)
	protocol.Serialize(unreliableChannel, data)
end

if RunContext.IsClient then
	RunService.PostSimulation:Connect(function(deltaTime: number)
		if reliableChannel.Cursor > 0 then
			NetworkReliableEvent:FireAllClients(exportChannel(reliableChannel))
		end

		if unreliableChannel.Cursor > 0 then
			NetworkUnreliableEvent:FireAllClients(exportChannel(unreliableChannel))
		end
	end)
end

return Client
