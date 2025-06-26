--!native
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Types = require("@Types")
local Entity = require("./Entity")
local PlayerRecord = require("./PlayerRecord")
local SnapshotBuffer = require("./SnapshotBuffer")

local SimulationEvent = ReplicatedStorage:WaitForChild("SimulationEvent") :: UnreliableRemoteEvent

type Buffer = Types.Buffer
type Entity = Types.Entity
type PlayerRecord = PlayerRecord.PlayerRecord
type SnapshotBuffer = SnapshotBuffer.SnapshotBuffer

type SendQueue = {
	BufferQueue: { buffer },
	CurrentBuffer: Buffer,
	CurrentDataSizeBytes: number,
	WriteMetadata: (b: Buffer) -> ()?,
	Recipient: Player,
}

local UNRELIABLE_BUFFER_MAXIMUM_SIZE = 950 -- Unreliable packets have 1000 byte size limit
local ENTITY_BUFFER_CACHE_MAXIMUM_TICK_LIFETIME = 60 -- In ticks
local EMPTY_BUFFER = buffer.create(0)

local entityBufferCache: {
	[number]: { -- Entity ID
		[number]: { -- Server tick
			Full: buffer?, -- The full snapshot
			[number]: buffer, -- Delta snapshots (keys are comparison ticks); empty buffer indicates no changes
		},
	},
} =
	{}

local playerSendQueues: { [number]: SendQueue } = {}

local function setWriteMetadataFunction(self: SendQueue, fn: (b: Buffer) -> ()): ()
	self.WriteMetadata = fn

	if self.CurrentBuffer.Cursor == 2 then -- No metadata written, so write it now
		fn(self.CurrentBuffer)
	else -- Overwrite previous header (if there's already data written, well, we're fucked)
		self.CurrentBuffer.Cursor = 2
		fn(self.CurrentBuffer)
	end
end

local function queueNewBuffer(self: SendQueue): ()
	local newBuffer = buffer.create(UNRELIABLE_BUFFER_MAXIMUM_SIZE)
	buffer.writeu8(newBuffer, 0, #self.BufferQueue + 1)
	buffer.writeu8(newBuffer, 1, #self.BufferQueue + 1)

	self.CurrentBuffer.Buffer = newBuffer
	self.CurrentBuffer.Cursor = 2

	if self.WriteMetadata then
		self.WriteMetadata(self.CurrentBuffer)
	end
end

local function queueCurrentBuffer(self: SendQueue): ()
	-- if self.CurrentDataSizeBytes == 0 then
	-- 	return
	-- end

	local currentBuffer, currentOffset = self.CurrentBuffer.Buffer, self.CurrentBuffer.Cursor

	local resizedBuffer = buffer.create(currentOffset)
	buffer.copy(resizedBuffer, 0, currentBuffer, 0, currentOffset)
	table.insert(self.BufferQueue, resizedBuffer)

	-- Update header IDs
	for i, buf in self.BufferQueue do
		buffer.writeu8(buf, 1, #self.BufferQueue)
	end

	self.CurrentDataSizeBytes = 0
	queueNewBuffer(self)
end

local function copyBuffer(self: SendQueue, source: buffer, sourceOffset: number?, sourceLength: number?): ()
	local size = buffer.len(source)

	if self.CurrentBuffer.Cursor + size > UNRELIABLE_BUFFER_MAXIMUM_SIZE then
		queueCurrentBuffer(self)
	end

	self.CurrentDataSizeBytes += size

	buffer.copy(self.CurrentBuffer.Buffer, self.CurrentBuffer.Cursor, source, sourceOffset, sourceLength)

	self.CurrentBuffer.Cursor += size
end

local function clear(self: SendQueue): ()
	table.clear(self.BufferQueue)

	self.CurrentDataSizeBytes = 0

	queueNewBuffer(self)
end

-- This is dumb
local function newSendQueue(recipient: Player): SendQueue
	local self = {
		BufferQueue = {},

		CurrentBuffer = {
			Buffer = buffer.create(0),
			Cursor = 0,
		},

		CurrentDataSizeBytes = 0,

		WriteMetadata = nil,

		Recipient = recipient,
	} :: SendQueue

	queueNewBuffer(self)

	return self
end

local function getCachedEntityBuffer(entityId: number, serverTick: number, comparisonTick: number?): buffer?
	local entityBuffers = entityBufferCache[entityId]
	if not entityBuffers then
		return nil
	end

	local buffersAtTick = entityBuffers[serverTick]
	if not buffersAtTick then
		return nil
	end

	if not comparisonTick then
		return buffersAtTick.Full
	end

	return buffersAtTick[comparisonTick]
end

local function cacheEntityBuffer(
	entityId: number,
	serverTick: number,
	entityBuffer: buffer,
	comparisonTick: number?
): ()
	local entityBuffers = entityBufferCache[entityId]
	if not entityBuffers then -- Register new entity
		entityBuffers = {}
		entityBufferCache[entityId] = entityBuffers
	end

	local buffersAtTick = entityBuffers[serverTick]
	if not buffersAtTick then -- Create buffer table under this tick
		buffersAtTick = {}
		entityBuffers[serverTick] = buffersAtTick
	end

	if not comparisonTick then -- Save full snapshot under Full key
		buffersAtTick.Full = entityBuffer
	else -- Save delta snapshot
		buffersAtTick[comparisonTick] = entityBuffer
	end

	-- Invalidate old saved ticks
	for pastTick in entityBuffers do
		if serverTick - pastTick > ENTITY_BUFFER_CACHE_MAXIMUM_TICK_LIFETIME then
			entityBuffers[pastTick] = nil
		end
	end
end

local function getFullSnapshotMetadataWriter(serverTick: number): (b: Buffer) -> ()
	local serverTime = workspace:GetServerTimeNow()

	return function(b: Buffer)
		local buf, cursor = b.Buffer, b.Cursor

		buffer.writeu8(buf, cursor, 1)
		cursor += 1

		buffer.writef64(buf, cursor, serverTime)
		cursor += 8

		buffer.writeu32(buf, cursor, serverTick)
		cursor += 4

		b.Cursor = cursor
	end
end

local function serializeFullSnapshot(playerId: number, serverTick: number, entities: { Entity }): ()
	local sendQueue = playerSendQueues[playerId]

	setWriteMetadataFunction(sendQueue, getFullSnapshotMetadataWriter(serverTick))

	for entityId, entity in entities do
		local cachedBuffer = getCachedEntityBuffer(entityId, serverTick)

		if cachedBuffer then
			copyBuffer(sendQueue, cachedBuffer)
		else
			local sendData = Entity.GenerateFullSendData(entity)
			-- if sendData.Proxy then
			-- 	sendData = sendData.Proxy.Send(sendData, playerId)
			-- end

			local entityBuffer = Entity.SerializeFull(sendData)
			if not entityBuffer then
				continue
			end

			cacheEntityBuffer(entityId, serverTick, entityBuffer)
			copyBuffer(sendQueue, entityBuffer)
		end
	end

	queueCurrentBuffer(sendQueue)
end

local function getDeltaSnapshotMetadataWriter(serverTick: number, comparisonTick: number): (b: Buffer) -> ()
	local serverTime = workspace:GetServerTimeNow()

	return function(b: Buffer)
		local buf, cursor = b.Buffer, b.Cursor

		buffer.writeu8(buf, cursor, 0)
		cursor += 1

		buffer.writef64(buf, cursor, serverTime)
		cursor += 8

		buffer.writeu32(buf, cursor, serverTick)
		cursor += 4

		buffer.writeu32(buf, cursor, comparisonTick)
		cursor += 4

		b.Cursor = cursor
	end
end

local function serializeDeltaSnapshot(
	playerId: number,
	serverTick: number,
	comparisonTick: number,
	entities: { Entity },
	comparisonEntities: { Entity }
): ()
	local sendQueue = playerSendQueues[playerId]

	setWriteMetadataFunction(sendQueue, getDeltaSnapshotMetadataWriter(serverTick, comparisonTick))

	for entityId, entity in entities do
		local cachedBuffer = getCachedEntityBuffer(entityId, serverTick, comparisonTick)

		if cachedBuffer == EMPTY_BUFFER then
			continue
		end

		if cachedBuffer then
			copyBuffer(sendQueue, cachedBuffer)
		else
			if not comparisonEntities[entityId] then -- Full snapshot
				local sendData = Entity.GenerateFullSendData(entity)
				-- if sendData.Proxy then
				-- 	sendData = sendData.Proxy.Send(sendData, playerId)
				-- end

				local entityBuffer = Entity.SerializeFull(sendData)
				if not entityBuffer then
					continue
				end

				cacheEntityBuffer(entityId, serverTick, entityBuffer)
				copyBuffer(sendQueue, entityBuffer)
				continue
			end

			local deltas = Entity.GenerateDeltaSendData(comparisonEntities[entityId], entity, entity.Protocol)

			if not next(deltas) then
				cacheEntityBuffer(entityId, serverTick, EMPTY_BUFFER, comparisonTick)
				continue
			end

			local shouldCache = entity.Proxy == nil

			-- if entity.Proxy then
			-- 	deltas = entity.Proxy.Send(deltas, playerId)
			-- end

			local entityBuffer = Entity.SerializeDelta(entity, deltas)

			if not entityBuffer then
				if shouldCache then
					cacheEntityBuffer(entityId, serverTick, EMPTY_BUFFER, comparisonTick)
				end

				continue
			end

			if shouldCache then
				cacheEntityBuffer(entityId, serverTick, entityBuffer, comparisonTick)
			end

			copyBuffer(sendQueue, entityBuffer)
		end
	end

	-- Now serialize deletions
	for id, pastEntity in comparisonEntities do
		if not entities[id] then
			local deletionBuffer = Entity.SerializeDelta(pastEntity, nil)
			if not deletionBuffer then
				continue
			end

			cacheEntityBuffer(id, serverTick, deletionBuffer, comparisonTick)
			copyBuffer(sendQueue, deletionBuffer)
		end
	end

	-- In the rare event that there are no deltas, send only the header data so the client knows we're alive
	if #sendQueue.BufferQueue == 0 then
		copyBuffer(sendQueue, EMPTY_BUFFER)
	end

	queueCurrentBuffer(sendQueue)
end

local NetworkSend = {}

function NetworkSend.PlayerAdded(player: Player, playerId: number): ()
	playerSendQueues[playerId] = newSendQueue(player)
end

function NetworkSend.PlayerRemoving(playerId: number): ()
	playerSendQueues[playerId] = nil
end

function NetworkSend.Generate(
	playerRecords: { PlayerRecord },
	snapshotBuffer: SnapshotBuffer,
	serverTick: number,
	currentTime: number
): ()
	local currentSnapshot = snapshotBuffer:FromTick(serverTick)
	local currentEntities = currentSnapshot.State

	for playerId, playerRecord in playerRecords do
		local shouldSendUpdate = playerRecord:ShouldSendUpdateToClient(currentTime)
		if not shouldSendUpdate then
			continue
		end

		local comparisonTick = playerRecord.LastAcknowledgedUpdateTick
		local comparisonSnapshot = snapshotBuffer:FromTick(comparisonTick)

		if not comparisonSnapshot then
			serializeFullSnapshot(playerId, serverTick, currentEntities)
			playerRecord.LastAcknowledgedUpdateTick = 0
			continue
		end

		serializeDeltaSnapshot(playerId, serverTick, comparisonTick, currentEntities, comparisonSnapshot.State)
	end
end

function NetworkSend.Dispatch(): ()
	for playerId, sendQueue in playerSendQueues do
		for i, buf in sendQueue.BufferQueue do
			SimulationEvent:FireClient(sendQueue.Recipient, buf)
		end

		clear(sendQueue)
	end
end

return NetworkSend
