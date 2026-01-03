--[[
    Structure for each serialized entity:

    2 bytes: metadata
    - 16th bit: whether the entity under the ID is removed
    - 15th bit: whether this is a full snapshot of the entity
    - Rest: entity ID

    If 15th bit is true, 2 bytes will follow the metadata to encode the entity's class
    If the class is different, effectively the old entity under that ID was destroyed and replaced with a new one

	Serialize functions return a copy of the buffer for caching
]]

local types = require("../types")
local constants = require("../constants")
local entity_metadata = require("../entity_metadata")
local dt = require("../dt")
local is_close = require("@utils/is_close")

type EntityId = types.EntityId
type PlayerId = types.PlayerId
type EntityInternal = types.EntityInternal
type EntityMetatable = types.EntityMetatable
type DataTable = dt.DataTable
type ReplicationContext = dt.ReplicationContext

export type SendData = {
	id: EntityId,
	fields: setmetatable<{ [string]: any }, EntityMetatable>,
	metatable: EntityMetatable,
}

local writer = {
	buff = buffer.create(1024),
	pos = 0,
}

@native
local function reset_write_buffer()
	writer.pos = 0
end

local entity_ser = {}

@native
function entity_ser.generate_full_context(entity: EntityInternal, player_id: PlayerId): ReplicationContext
	local entity_metatable = getmetatable(entity)
	local fields = entity_metatable.data_table.fields

	local context = {
		entity_id = entity.id,
		player_id = player_id,
		fields = {},
		entity = entity,
		is_filtering = false,
	}

	for field_name in fields do
		context.fields[field_name] = entity[field_name]
	end

	return context
end

@native
function entity_ser.serialize_full(context: ReplicationContext): buffer
	reset_write_buffer()

	local data_table = context.entity.data_table
	local id = context.entity_id + constants.FULL_ENTITY_MASK

	data_table.write(writer, context.fields)

	local final_buffer = buffer.create(writer.pos + 4)
	buffer.writeu16(final_buffer, 0, id)
	buffer.writeu16(final_buffer, 2, entity_metadata.class_name_to_id[context.entity.class_name])
	buffer.copy(final_buffer, 4, writer.buff, 0, writer.pos)

	return final_buffer
end

@native
function entity_ser.serialize_new(context: ReplicationContext): buffer
	reset_write_buffer()

	local data_table = context.entity.data_table
	local id = context.entity_id + constants.NEW_ENTITY_MASK

	data_table.write(writer, context.fields)

	local final_buffer = buffer.create(writer.pos + 4)
	buffer.writeu16(final_buffer, 0, id)
	buffer.writeu16(final_buffer, 2, entity_metadata.class_name_to_id[context.entity.class_name])
	buffer.copy(final_buffer, 4, writer.buff, 0, writer.pos)

	return final_buffer
end

--[[
    The assumption is that data table fields will never be added to or removed from the entity
]]
local function generate_deltas_recursive(
	current: { [string]: any },
	past: { [string]: any },
	data_table: DataTable
): { [string]: any }
	local fields = data_table.fields
	local delta_table = {}

	for field_name, serdes in fields do
		local data = current[field_name]
		local old_data = past[field_name]

		if type(data) == "table" and dt.is_data_table(serdes) then -- We declared this table as a nested data table, so recurse
			local inner_deltas = generate_deltas_recursive(data, old_data, serdes)
			if next(inner_deltas) then
				delta_table[field_name] = inner_deltas
			end
		elseif not is_close(data, old_data) then
			delta_table[field_name] = data
		end
	end

	return delta_table
end

function entity_ser.generate_delta_context(
	entity: EntityInternal,
	past: EntityInternal,
	player_id: PlayerId
): ReplicationContext
	local entity_metatable = getmetatable(entity)

	local deltas = generate_deltas_recursive(entity, past, entity_metatable.data_table)

	local context = {
		entity_id = entity.id,
		player_id = player_id,
		entity = entity,
		fields = deltas,
		is_filtering = true,
	}

	return context
end

@native
function entity_ser.serialize_deltas(context: ReplicationContext): buffer
	reset_write_buffer()

	local data_table = context.entity.data_table

	data_table.write_deltas(writer, context.fields)

	local final_buffer = buffer.create(writer.pos + 2)
	buffer.writeu16(final_buffer, 0, context.entity_id)
	buffer.copy(final_buffer, 2, writer.buff, 0, writer.pos)

	return final_buffer
end

@native
function entity_ser.serialize_deletion(deleted_entity: EntityInternal): buffer
	local b = buffer.create(2)
	buffer.writeu16(b, 0, deleted_entity.id + constants.DELETE_ENTITY_MASK)
	return b
end

return entity_ser
