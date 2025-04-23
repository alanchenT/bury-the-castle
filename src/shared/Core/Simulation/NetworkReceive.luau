local Types = require("@Types")
local Entity = require("./Entity")
local SnapshotBuffer = require("./SnapshotBuffer")
local TableUtilities = require("@Utilities/TableUtilities")

type Buffer = Types.Buffer
type Entity = Types.Entity
type SnapshotBuffer = SnapshotBuffer.SnapshotBuffer

type SnapshotMetadata = {
	Id: number,
	ServerTime: number,
	Total: number,
	Full: boolean,
	ServerTick: number,
	ComparisonTick: number?,
}

export type ServerState = {
	CreatedEntities: { [number]: true },
	DestroyedEntities: { [number]: true },
	Entities: { [number]: Entity },
}

local currentSnapshot = {}
local isBuilding = false

local currentTick = -1

local function deserializeMetadata(b: Buffer): SnapshotMetadata
	local snapshotBuffer, cursor = b.Buffer, b.Cursor

	local id = buffer.readu8(snapshotBuffer, cursor)
	cursor += 1

	local totalPacketsExpected = buffer.readu8(snapshotBuffer, cursor)
	cursor += 1

	local isFullSnapshot = buffer.readu8(snapshotBuffer, cursor) == 1
	cursor += 1

	local serverTime = buffer.readf64(snapshotBuffer, cursor)
	cursor += 8

	local serverTick = buffer.readu32(snapshotBuffer, cursor)
	cursor += 4

	local comparisonTick: number? = -1

	if not isFullSnapshot then
		comparisonTick = buffer.readu32(snapshotBuffer, cursor)
		cursor += 4
	end

	b.Cursor = cursor

	return {
		Id = id,
		ServerTime = serverTime,
		Total = totalPacketsExpected,
		Full = isFullSnapshot,
		ServerTick = serverTick,
		ComparisonTick = comparisonTick,
	}
end

local function deserializeSnapshot(b: Buffer, metadata: SnapshotMetadata, snapshotBuffer: SnapshotBuffer): { Entity }?
	local comparisonTick: number = -1
	local comparisonSnapshot = nil

	local currentSnapshot = {} :: { Entity }

	if not metadata.Full then
		comparisonTick = metadata.ComparisonTick :: number
		comparisonSnapshot = snapshotBuffer:FromTick(comparisonTick)

		if not comparisonSnapshot then
			warn("Missing comparison snapshot!")
			return nil
		else -- Fill in old entities for delta snapshot
			for entityId, oldEntity in comparisonSnapshot.State do
				currentSnapshot[entityId] = oldEntity
			end
		end
	end

	local length = buffer.len(b.Buffer)

	while b.Cursor < length do
		local id, isFullSnapshot, isDeletion = Entity.DeserializeEntityId(b)

		if isFullSnapshot then -- New entity
			local classId = buffer.readu16(b.Buffer, b.Cursor)
			b.Cursor += 2

			local className = Entity.IdToClassName[classId]
			local metatable = Entity.ClassNameToMetatable[className]

			local deserializedEntity = metatable.Protocol.Deserialize(b)
			setmetatable(deserializedEntity, metatable)

			currentSnapshot[id] = deserializedEntity :: any
		else
			if not comparisonSnapshot then
				continue
			end

			if isDeletion then
				currentSnapshot[id] = nil
				continue
			end

			local previousEntity = currentSnapshot[id] :: Entity?

			if not previousEntity then
				continue
			end

			if previousEntity.Protocol.DeserializeDeltas then
				local deltas = previousEntity.Protocol.DeserializeDeltas(b)
				TableUtilities.ApplyDeltas(previousEntity, deltas)
				-- setmetatable(deserializedEntity, getmetatable(previousEntity))

				-- snapshot[id] = deserializedEntity :: any
			end
		end
	end

	return currentSnapshot
end

local NetworkReceive = {}

function NetworkReceive.Build(receivedBuffer: buffer, snapshotBuffer: SnapshotBuffer): (SnapshotMetadata, { Entity }?)
	local b = {
		Buffer = receivedBuffer,
		Cursor = 0,
	}

	local metadata = deserializeMetadata(b)
	local serverTick = metadata.ServerTick

	-- Discard old snapshot fragment and duplicated fragments
	if isBuilding and (serverTick < currentTick) or (serverTick == currentTick and currentSnapshot[metadata.Id]) then
		return metadata, nil
	end

	-- Received snapshot out of order, so start over
	if isBuilding and serverTick ~= currentTick then
		isBuilding = false
	end

	-- Create new snapshot builder
	if not isBuilding then
		table.clear(currentSnapshot)
		currentTick = serverTick

		isBuilding = true
	end

	local entityTable = deserializeSnapshot(b, metadata, snapshotBuffer)

	if not entityTable then
		return metadata, nil
	end

	currentSnapshot[metadata.Id] = entityTable

	local foundAll = true
	for i = 1, metadata.Total do
		if currentSnapshot[i] == nil then
			foundAll = false
			break
		end
	end

	if not foundAll then
		return metadata, nil
	end

	local mergedEntityTable = {}
	for i, partialSnapshot in currentSnapshot do
		for entityId, entityState in partialSnapshot do
			mergedEntityTable[entityId] = entityState
		end
	end

	isBuilding = false
	table.clear(currentSnapshot)

	return metadata, mergedEntityTable
end

return NetworkReceive
