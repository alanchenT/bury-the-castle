--!native
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local Types = require("@Types")
local RunContext = require("@Shared/RunContext")

local NetworkReliableEvent = ReplicatedStorage:WaitForChild("NetworkReliableEvent") :: RemoteEvent
local NetworkUnreliableEvent = ReplicatedStorage:WaitForChild("NetworkUnreliableEvent") :: UnreliableRemoteEvent

type Buffer = Types.Buffer
type Protocol<T> = Types.Protocol<T>

local function newChannel(): Buffer
	return {
		Buffer = buffer.create(25000),
		Cursor = 0,
	}
end

local playerReliableChannels = {}
local playerUnreliableChannels = {}

local globalReliableChannel = newChannel()
local globalUnreliableChannel = newChannel()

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

local Server = {}

function Server.SendReliable<T>(eventId: number, protocol: Protocol<T>, data: T, player: Player): ()
	writeId(playerReliableChannels[player], eventId)
	protocol.Serialize(playerReliableChannels[player], data)
end

function Server.SendUnreliable<T>(eventId: number, protocol: Protocol<T>, data: T, player: Player): ()
	writeId(playerUnreliableChannels[player], eventId)
	protocol.Serialize(playerUnreliableChannels[player], data)
end

function Server.SendAllReliable<T>(eventId: number, protocol: Protocol<T>, data: T): ()
	writeId(globalReliableChannel, eventId)
	protocol.Serialize(globalReliableChannel, data)
end

function Server.SendAllUnreliable<T>(eventId: number, protocol: Protocol<T>, data: T): ()
	writeId(globalUnreliableChannel, eventId)
	protocol.Serialize(globalUnreliableChannel, data)
end

if RunContext.IsServer then
	-- For studio? I don't know why this is a problem
	for i, player in Players:GetPlayers() do
		playerReliableChannels[player] = newChannel()
		playerUnreliableChannels[player] = newChannel()
	end

	Players.PlayerAdded:Connect(function(player: Player)
		playerReliableChannels[player] = newChannel()
		playerUnreliableChannels[player] = newChannel()
	end)

	Players.PlayerRemoving:Connect(function(player: Player)
		playerReliableChannels[player] = nil
		playerUnreliableChannels[player] = nil
	end)

	RunService.PostSimulation:Connect(function(deltaTime: number)
		if globalReliableChannel.Cursor > 0 then
			NetworkReliableEvent:FireAllClients(exportChannel(globalReliableChannel))
		end

		if globalUnreliableChannel.Cursor > 0 then
			NetworkUnreliableEvent:FireAllClients(exportChannel(globalUnreliableChannel))
		end

		for i, player in Players:GetPlayers() do
			local reliableChannel = playerReliableChannels[player]

			if not reliableChannel then
				continue
			end

			if reliableChannel.Cursor > 0 then
				NetworkReliableEvent:FireClient(player, exportChannel(reliableChannel))
			end

			local unreliableChannel = playerUnreliableChannels[player]

			if not unreliableChannel then
				continue
			end

			if unreliableChannel.Cursor > 0 then
				NetworkUnreliableEvent:FireClient(player, exportChannel(unreliableChannel))
			end
		end
	end)
end

return Server
