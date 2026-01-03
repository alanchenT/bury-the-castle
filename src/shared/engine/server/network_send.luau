local types = require("../types")
local constants = require("../constants")
local buffer_send_queue = require("./buffer_send_queue")
local entity_ser = require("./entity_ser")
local instances = require("../instances")
local entity_ids = require("./entity_ids")

type EntityId = types.EntityId
type Tick = types.Tick
type CommandId = types.CommandId
type PlayerId = types.PlayerId
type EntityInternal = types.EntityInternal
type Snapshot = types.Snapshot

type BufferSendQueue = buffer_send_queue.Identity

local UNRELIABLE_BUFFER_MAXIMUM_SIZE = 980 -- Unreliable packets have 1000 byte size limit
local ENTITY_BUFFER_CACHE_MAXIMUM_TICK_LIFETIME = constants.UPDATE_RATE -- In ticks (so 1 second)
local EMPTY_BUFFER = buffer.create(0)

local FULL_ENTITY_CACHE_ID = -1
local NEW_ENTITY_CACHE_ID = -2

local send_remote_event = instances.update_event

local player_send_queues = {} :: { [PlayerId]: BufferSendQueue }

local entity_buffer_cache = {} :: {
	[EntityId]: {
		[Tick]: { -- Server tick
			-- Delta snapshots (keys are comparison ticks); empty buffer indicates no changes
			-- Full snapshots are indexed with -1, new with -2
			[Tick]: buffer,
		},
	},
}

-- Localize for performance
local set_metadata_buffer = buffer_send_queue.set_metadata_buffer
local enqueue_current = buffer_send_queue.enqueue_current
local push = buffer_send_queue.push
local clear = buffer_send_queue.clear

local function get_cached_entity_buffer(entity_id: EntityId, server_tick: Tick, target_tick: Tick): buffer?
	local entity_buffers = entity_buffer_cache[entity_id]
	if not entity_buffers then
		return nil
	end

	local buffers_at_tick = entity_buffers[server_tick]
	if not buffers_at_tick then
		return nil
	end

	return buffers_at_tick[target_tick]
end

local function cache_entity_buffer(entity_id: EntityId, server_tick: Tick, entity_buffer: buffer, target_tick: Tick): ()
	local entity_buffers = entity_buffer_cache[entity_id]
	if not entity_buffers then -- Register new entity
		entity_buffers = {}
		entity_buffer_cache[entity_id] = entity_buffers
	end

	local buffers_at_tick = entity_buffers[server_tick]
	if not buffers_at_tick then -- Create buffer table under this tick
		buffers_at_tick = {}
		entity_buffers[server_tick] = buffers_at_tick
	end

	buffers_at_tick[target_tick] = entity_buffer

	-- Invalidate old saved ticks
	for pastTick in entity_buffers do
		if server_tick - pastTick > ENTITY_BUFFER_CACHE_MAXIMUM_TICK_LIFETIME then
			entity_buffers[pastTick] = nil
		end
	end
end

local function is_entity_new(entity_id: EntityId, send_queue: BufferSendQueue): boolean
	return entity_ids.entity_is_new_since(entity_id, send_queue.player_record.latest_acknowledged_update_tick)
end

--[[
    Each full snapshot packet is prefixed with the following metadata:
    1) A number indicating that the following packet is a full snapshot
    2) The value of workspace:GetServerTimeNow()
    3) The server tick of the full snapshot
]]
@native
local function get_full_snapshot_metadata_buffer(server_tick: Tick): buffer
	local server_time = workspace:GetServerTimeNow()

	local metadata = buffer.create(1 + 8 + 4)
	buffer.writeu8(metadata, 0, constants.FULL_SNAPSHOT_HEADER_ID)
	buffer.writef64(metadata, 1, server_time)
	buffer.writeu32(metadata, 1 + 8, server_tick)

	return metadata
end

@native
local function serialize_entity_new(entity: EntityInternal, server_tick: Tick, send_queue: BufferSendQueue)
	local cached_buffer = get_cached_entity_buffer(entity.id, server_tick, NEW_ENTITY_CACHE_ID)

	if cached_buffer then -- We already serialized this for a previous player, so use the cached buffer instead
		push(send_queue, cached_buffer)
		return
	end

	local context = entity_ser.generate_full_context(entity, send_queue.player_record.id)

	local entity_buffer = entity_ser.serialize_new(context)
	cache_entity_buffer(entity.id, server_tick, entity_buffer, NEW_ENTITY_CACHE_ID)

	push(send_queue, entity_buffer)
end

-- Pretty much identical to serialize_entity_new
@native
local function serialize_entity_full(entity: EntityInternal, server_tick: Tick, send_queue: BufferSendQueue)
	local cached_buffer = get_cached_entity_buffer(entity.id, server_tick, FULL_ENTITY_CACHE_ID)

	if cached_buffer then -- We already serialized this for a previous player, so use the cached buffer instead
		push(send_queue, cached_buffer)
		return
	end

	local context = entity_ser.generate_full_context(entity, send_queue.player_record.id)

	local entity_buffer = entity_ser.serialize_full(context)
	cache_entity_buffer(entity.id, server_tick, entity_buffer, FULL_ENTITY_CACHE_ID)

	push(send_queue, entity_buffer)
end

@native
local function serialize_full_snapshot(player_id: PlayerId, snapshot: Snapshot): ()
	local server_tick, entities = snapshot.tick, snapshot.state
	local send_queue = player_send_queues[player_id]

	set_metadata_buffer(send_queue, get_full_snapshot_metadata_buffer(server_tick))

	for entity_id, entity in entities do
		if is_entity_new(entity_id, send_queue) then
			serialize_entity_new(entity, server_tick, send_queue)
		else
			serialize_entity_full(entity, server_tick, send_queue)
		end
	end

	enqueue_current(send_queue)
end

@native
local function serialize_entity_deltas(
	entity: EntityInternal,
	comparison_entity: EntityInternal,
	server_tick: Tick,
	comparison_tick: Tick,
	send_queue: BufferSendQueue
)
	local cached_buffer = get_cached_entity_buffer(entity.id, server_tick, comparison_tick)

	-- We figured out that this entity didn't change already, so don't do anything
	if cached_buffer == EMPTY_BUFFER then
		return
	end

	if cached_buffer then
		push(send_queue, cached_buffer)
		return
	end

	local context = entity_ser.generate_delta_context(entity, comparison_entity, send_queue.player_record.id)

	local is_cacheable = entity.data_table.is_cacheable
	if not is_cacheable then
		entity.data_table.filter(context)
	end

	if not next(context.fields) then -- The entity did not change
		cache_entity_buffer(entity.id, server_tick, EMPTY_BUFFER, comparison_tick)
		return
	end

	local entity_buffer = entity_ser.serialize_deltas(context)

	if is_cacheable then
		cache_entity_buffer(entity.id, server_tick, entity_buffer, comparison_tick)
	end

	push(send_queue, entity_buffer)
end

@native
local function get_delta_snapshot_metadata_buffer(
	server_tick: Tick,
	comparison_tick: Tick,
	command_id: CommandId
): buffer
	local server_time = workspace:GetServerTimeNow()

	local metadata = buffer.create(1 + 8 + 4 + 4 + 4)
	buffer.writeu8(metadata, 0, constants.DELTA_SNAPSHOT_HEADER_ID)
	buffer.writef64(metadata, 1, server_time)
	buffer.writeu32(metadata, 1 + 8, server_tick)
	buffer.writeu32(metadata, 1 + 8 + 4, comparison_tick)
	buffer.writeu32(metadata, 1 + 8 + 4 + 4, command_id)

	return metadata
end

@native
local function serialize_delta_snapshot(player_id: number, current: Snapshot, comparison: Snapshot): ()
	local server_tick, entities = current.tick, current.state
	local comparison_tick, comparison_entities = comparison.tick, comparison.state
	local send_queue = player_send_queues[player_id]

	set_metadata_buffer(
		send_queue,
		get_delta_snapshot_metadata_buffer(
			server_tick,
			comparison_tick,
			send_queue.player_record.latest_applied_command_id
		)
	)

	for entity_id, entity in entities do
		if is_entity_new(entity_id, send_queue) then
			serialize_entity_new(entity, server_tick, send_queue)
		else
			serialize_entity_deltas(entity, comparison_entities[entity_id], server_tick, comparison_tick, send_queue)
		end
	end

	-- Now serialize deletions
	for id, past_entity in comparison_entities do
		if not entities[id] then
			local deletion_buffer = entity_ser.serialize_deletion(past_entity)
			cache_entity_buffer(id, server_tick, deletion_buffer, comparison_tick)
			push(send_queue, deletion_buffer)
		end
	end

	-- In the rare event that there are no deltas, send only the header data to acknowledge client updates
	if #send_queue.buffer_queue == 0 then
		push(send_queue, EMPTY_BUFFER)
	end

	enqueue_current(send_queue)
end

local network_send = {
	serialize_full_snapshot = serialize_full_snapshot,
	serialize_delta_snapshot = serialize_delta_snapshot,
}

function network_send.player_added(player_id: PlayerId, player: Player)
	player_send_queues[player_id] = buffer_send_queue.new(player_id, UNRELIABLE_BUFFER_MAXIMUM_SIZE)
end

function network_send.player_removing(player_id: PlayerId)
	player_send_queues[player_id] = nil
end

function network_send.dispatch()
	for player_id, send_queue in player_send_queues do
		for i, buffer in send_queue.buffer_queue do
			send_remote_event:FireClient(send_queue.player_record.player_instance :: Player, buffer)
		end

		clear(send_queue)
	end
end

return network_send
