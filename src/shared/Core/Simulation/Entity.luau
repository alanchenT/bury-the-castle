--[[
    Structure for each serialized entity:

    2 bytes: metadata
    - 16th bit: whether the entity under the ID is removed
    - 15th bit: whether this is a full snapshot of the entity
    - Rest: entity ID

    If 15th bit is true, 2 bytes will follow the metadata to encode the entity's class
    If the class is different, effectively the old entity under that ID was destroyed and replaced with a new one

    1 byte: bit buffer length in bytes
    Followed by bit buffer contents

    Rest: byte buffer contents
]]

local Types = require("@Types")

type Buffer = Types.Buffer
type Entity = Types.Entity
type EntityMetatable = Types.EntityMetatable

local NEW_ENTITY = 2 ^ 14
local DELETE_ENTITY = 2 ^ 15

local entityBuffer = {
	Buffer = buffer.create(10000),
	Cursor = 0,
}

local classNameToId = {}
local idToClassName = {}
local classNameToMetatable = {}

local function generateId(className: string)
	local n = 0

	for i = 1, string.len(className) do
		n += utf8.codepoint(className, i, i)
	end

	return n
end

local function clearBuffer(): ()
	buffer.fill(entityBuffer.Buffer, 0, 0, entityBuffer.Cursor)
	entityBuffer.Cursor = 0
end

local Entity = {
	ClassNameToId = classNameToId,
	IdToClassName = idToClassName,
	ClassNameToMetatable = classNameToMetatable,
}

-- Used to fill in functions that are still required to satisfy the typechecker
-- This is dumb, really dumb
function Entity.DUMMY_FUNCTION<T>(self: T): ()
	return
end

function Entity.RegisterClass(metatable: EntityMetatable): ()
	local classId = generateId(metatable.ClassName)

	idToClassName[classId] = metatable.ClassName
	classNameToId[metatable.ClassName] = classId

	classNameToMetatable[metatable.ClassName] = metatable
end

function Entity.Interpolate(past: Entity, target: Entity, alpha: number): Entity
	return target
end

function Entity.SerializeFull(entity: Entity): buffer?
	local protocol = entity.Protocol

	if not protocol then
		return nil
	end

	clearBuffer()

	local id = entity.Id + NEW_ENTITY

	protocol.Serialize(entityBuffer, entity)

	local finalBuffer = buffer.create(entityBuffer.Cursor + 4)
	buffer.writeu16(finalBuffer, 0, id)
	buffer.writeu16(finalBuffer, 2, classNameToId[entity.ClassName])
	buffer.copy(finalBuffer, 4, entityBuffer.Buffer, 0, entityBuffer.Cursor)

	return finalBuffer
end

function Entity.SerializeDelta(entity: Entity, deltas: any): buffer?
	local protocol = entity.Protocol

	if not protocol then
		return nil
	end

	if deltas == nil then
		local finalBuffer = buffer.create(2)
		buffer.writeu16(finalBuffer, 0, entity.Id + DELETE_ENTITY)
		return finalBuffer
	elseif deltas.ClassName then
		return Entity.SerializeFull(entity)
	end

	clearBuffer()

	if protocol.SerializeDeltas then
		protocol.SerializeDeltas(entityBuffer, deltas)
	end

	local finalBuffer = buffer.create(entityBuffer.Cursor + 2)
	buffer.writeu16(finalBuffer, 0, entity.Id)
	buffer.copy(finalBuffer, 2, entityBuffer.Buffer, 0, entityBuffer.Cursor)

	return finalBuffer
end

function Entity.DeserializeEntityId(b: Buffer): (number, boolean, boolean)
	local entityId = buffer.readu16(b.Buffer, b.Cursor)
	b.Cursor += 2

	local isFullSnapshot = bit32.band(entityId, NEW_ENTITY) == NEW_ENTITY
	local deserializedEntityId = if isFullSnapshot then entityId - NEW_ENTITY else entityId

	-- This will only be checked for delta snapshots
	local isDeletion = bit32.band(entityId, DELETE_ENTITY) == DELETE_ENTITY

	return deserializedEntityId, isFullSnapshot, isDeletion
end

return Entity
