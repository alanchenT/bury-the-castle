local types = require("../types")
local constants = require("../constants")
local entity_des = require("./entity_des")
local snapshot_buffer = require("../snapshot_buffer")

type EntityId = types.EntityId
type SnapshotType = types.SnapshotType
type Snapshot = types.Snapshot
type SnapshotBuffer = snapshot_buffer.Identity
type Cursor = types.Cursor

export type SnapshotMetadata =
	{
		id: number,
		total: number,

		type: "delta",
		server_time: number,

		server_tick: types.Tick,
		comparison_tick: types.Tick,

		latest_applied_command_id: types.CommandId,
	}
	| {
		id: number,
		total: number,

		type: "full",
		server_time: number,

		server_tick: types.Tick,
	}

export type DeserializedSnapshot = {
	state: types.State,
	new_entities: { EntityId },
	deleted_entities: { EntityId },
}

local snapshot_fragments = {} :: { [number]: DeserializedSnapshot }
local is_building = false
local current_tick = -1

local function deserialize_metadata(cursor: Cursor): SnapshotMetadata
	local snapshot_buffer = cursor.buff
	local id = buffer.readu8(snapshot_buffer, cursor.pos)
	cursor.pos += 1

	local total_packets_expected = buffer.readu8(snapshot_buffer, cursor.pos)
	cursor.pos += 1

	local snapshot_type = if buffer.readu8(snapshot_buffer, cursor.pos) == constants.FULL_SNAPSHOT_HEADER_ID
		then "full"
		else "delta"
	cursor.pos += 1

	local server_time = buffer.readf64(snapshot_buffer, cursor.pos)
	cursor.pos += 8

	local server_tick = buffer.readu32(snapshot_buffer, cursor.pos)
	cursor.pos += 4

	if snapshot_type == "delta" then
		local comparison_tick = buffer.readu32(snapshot_buffer, cursor.pos)
		cursor.pos += 4

		local latest_applied_command_id = buffer.readu32(snapshot_buffer, cursor.pos)
		cursor.pos += 4

		return {
			id = id,
			total = total_packets_expected,
			server_time = server_time,

			type = "delta",
			server_tick = server_tick,
			comparison_tick = comparison_tick,

			latest_applied_command_id = latest_applied_command_id,
		}
	else
		return {
			id = id,
			total = total_packets_expected,
			server_time = server_time,

			type = "full",
			server_tick = server_tick,
		}
	end
end

local function new_snapshot(): DeserializedSnapshot
	return {
		state = {},
		new_entities = table.create(512) :: { EntityId },
		deleted_entities = table.create(512) :: { EntityId },
	}
end

local function deserialize_snapshot(
	cursor: Cursor,
	metadata: SnapshotMetadata,
	snapshot_buffer: SnapshotBuffer
): DeserializedSnapshot?
	local comparison_tick = -1
	local comparison_snapshot = nil

	local deserialized_snapshot = new_snapshot()

	if metadata.type == "delta" then
		comparison_tick = metadata.comparison_tick
		-- TODO
		comparison_snapshot = snapshot_buffer:from_tick(comparison_tick) :: Snapshot

		if not comparison_snapshot then
			warn("Missing comparison snapshot!")
			return nil
		else -- Fill in old entities for delta snapshot
			for entity_id, old_entity in comparison_snapshot.state do
				deserialized_snapshot.state[entity_id] = old_entity
			end
		end
	end

	local length = buffer.len(cursor.buff)
	while cursor.pos < length do
		local id, message_type = entity_des.deserialize_entity_id(cursor)

		if message_type == "new" then
			deserialized_snapshot.state[id] = entity_des.deserialize_full(cursor)
			table.insert(deserialized_snapshot.new_entities, id)
			continue
		end

		if message_type == "delete" then
			deserialized_snapshot.state[id] = nil
			table.insert(deserialized_snapshot.deleted_entities, id)
			continue
		end

		if message_type == "full" then
			deserialized_snapshot.state[id] = entity_des.deserialize_full(cursor)
			continue
		end

		if not comparison_snapshot then
			continue
		end

		local past_entity = deserialized_snapshot.state[id]
		if not past_entity then
			continue
		end

		local deltas = entity_des.deserialize_deltas(cursor, past_entity)
		local result_entity = entity_des.apply_deltas_to_entity(past_entity, deltas)
		deserialized_snapshot.state[id] = result_entity
	end

	return deserialized_snapshot
end

local function network_receive(
	received_buffer: buffer,
	snapshot_buffer: SnapshotBuffer
): (SnapshotMetadata, DeserializedSnapshot?)
	local reader = {
		buff = received_buffer,
		pos = 0,
	}

	local metadata = deserialize_metadata(reader)

	local server_tick = metadata.server_tick

	-- Discard old snapshot fragment and duplicated fragments
	if
		is_building and (server_tick < current_tick)
		or (server_tick == current_tick and snapshot_fragments[metadata.id])
	then
		return metadata, nil
	end

	-- Received snapshot out of order, so start over
	if is_building and server_tick ~= current_tick then
		is_building = false
	end

	-- Create new snapshot builder
	if not is_building then
		table.clear(snapshot_fragments)
		current_tick = server_tick

		is_building = true
	end

	local entity_table = deserialize_snapshot(reader, metadata, snapshot_buffer)
	if not entity_table then
		return metadata, nil
	end

	snapshot_fragments[metadata.id] = entity_table

	local found_all = true
	for i = 1, metadata.total do
		if snapshot_fragments[i] == nil then
			found_all = false
			break
		end
	end

	if not found_all then
		return metadata, nil
	end

	local merged_snapshot = new_snapshot()

	for i, partial_snapshot in snapshot_fragments do
		for entity_id, entity_state in partial_snapshot.state do
			merged_snapshot.state[entity_id] = entity_state
		end

		table.move(
			partial_snapshot.new_entities,
			1,
			#partial_snapshot.new_entities,
			#merged_snapshot.new_entities + 1,
			merged_snapshot.new_entities
		)

		table.move(
			partial_snapshot.deleted_entities,
			1,
			#partial_snapshot.deleted_entities,
			#merged_snapshot.deleted_entities + 1,
			merged_snapshot.deleted_entities
		)
	end

	is_building = false
	table.clear(snapshot_fragments)

	return metadata, merged_snapshot
end

return network_receive
