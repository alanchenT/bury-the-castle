local types = require("../types")
local constants = require("../constants")
local dt = require("../dt")
local entity_metadata = require("../entity_metadata")
local table_utils = require("@utils/table_utils")

type EntityId = types.EntityId
type Entity = types.Entity
type EntityMetatable = types.EntityMetatable
type DataTable = types.DataTable
type Cursor = types.Cursor

type EntityMessageType = "new" | "full" | "delete" | "delta"

local entity_des = {}

function entity_des.deserialize_entity_id(cursor: Cursor): (number, EntityMessageType)
	local entity_id = buffer.readu16(cursor.buff, cursor.pos)
	cursor.pos += 2

	-- 11
	local is_full_snapshot = bit32.band(entity_id, constants.FULL_ENTITY_MASK) == constants.FULL_ENTITY_MASK
	if is_full_snapshot then
		entity_id -= constants.FULL_ENTITY_MASK

		return entity_id, "full"
	end

	-- 01
	local is_new = bit32.band(entity_id, constants.NEW_ENTITY_MASK) == constants.NEW_ENTITY_MASK
	if is_new then
		entity_id -= constants.NEW_ENTITY_MASK
		return entity_id, "new"
	end

	-- 10
	local is_deletion = bit32.band(entity_id, constants.DELETE_ENTITY_MASK) == constants.DELETE_ENTITY_MASK
	if is_deletion then
		entity_id -= constants.DELETE_ENTITY_MASK
		return entity_id, "delete"
	end

	return entity_id, "delta"
end

function entity_des.deserialize_full(cursor: Cursor): Entity
	local class_id = buffer.readu16(cursor.buff, cursor.pos)
	cursor.pos += 2

	local class_name = entity_metadata.id_to_class_name[class_id]
	local metatable = entity_metadata.class_name_to_metatable[class_name]

	local deserialized_entity = metatable.data_table.read(cursor)
	setmetatable(deserialized_entity, metatable)

	return deserialized_entity
end

function entity_des.deserialize_deltas(cursor: Cursor, past_entity: Entity): { [string]: any }
	local deltas = past_entity.data_table.read_deltas(cursor)
	return deltas
end

local function apply_deltas_to_entity_recursive(
	target: Entity,
	deltas: { [string]: any },
	data_table: DataTable
): Entity
	local fields = data_table.fields

	for field_name, value in deltas do
		local field = fields[field_name]

		if type(value) == "table" and dt.is_data_table(field) then -- Apply deltas for nested data table
			target[field_name] = apply_deltas_to_entity_recursive(target[field_name], value, field)
		else
			target[field_name] = value
		end
	end

	return target
end

function entity_des.apply_deltas_to_entity(past_entity: Entity, deltas: { [string]: any }): Entity
	return apply_deltas_to_entity_recursive(table_utils.deep_copy(past_entity), deltas, past_entity.data_table)
end

return entity_des
