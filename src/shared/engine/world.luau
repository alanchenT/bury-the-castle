local types = require("./types")
local constants = require("./constants")
local snapshot_buffer = require("./snapshot_buffer")

export type Entity = types.Entity
export type EntityId = types.EntityId
type State = types.State
type Tick = types.Tick
type Snapshot = types.Snapshot

local DELTA_TIME = constants.DELTA_TIME

local local_entities = {} :: State
-- Local entity IDs start from 0 and increment endlessly. Doesn't need to be that complicated.
local local_entity_id = 0

-- On the client, the live mirrors of server entities are stored here
local networked_entities = {} :: State

local networked_entity_snapshots = snapshot_buffer.new()

local world = {
	active = false,

	-- The value of workspace:GetServerTimeNow()
	clock_time = 0,

	-- In terms of clock time
	next_tick_time = 0,
	last_tick_time = 0,

	subtick_time = 0,

	-- Elapsed time, in ticks
	tick = 0,

	-- Elapsed time, in seconds
	time = 0,

	local_entities = local_entities,
	networked_entities = networked_entities,
	networked_entity_snapshots = networked_entity_snapshots,
}

function world.increment_tick()
	local incremented = false

	local clock_time = workspace:GetServerTimeNow()
	world.clock_time = clock_time

	if world.active then
		local time_until_next_tick = world.next_tick_time - clock_time

		if time_until_next_tick <= 0 then
			world.last_tick_time = world.next_tick_time
			world.next_tick_time += math.max(DELTA_TIME, -time_until_next_tick)
			world.tick += 1

			incremented = true
		end
	end

	world.subtick_time = math.clamp(clock_time - world.last_tick_time, 0, DELTA_TIME)
	world.time = (world.tick * DELTA_TIME) + world.subtick_time

	return incremented
end

function world.from_net_id(id: EntityId): Entity
	return networked_entities[id]
end

function world.insert_local(entity: Entity)
	local is_local = entity.is_local
	assert(is_local, "Entity is not local!")

	entity.id = local_entity_id
	local_entity_id += 1

	local_entities[entity.id] = entity

	entity:init()
end

function world.destroy_local(entity: Entity)
	local is_local = entity.is_local
	assert(is_local, "Entity is not local!")

	local_entities[entity.id] = nil
	entity:destroy()
end

function world.update(entity_table: State)
	for id, entity in entity_table do
		entity:update()
	end
end

function world.latest_snapshot_tick(): Tick
	local latest = networked_entity_snapshots:latest()
	return if latest then latest.tick else 1
end

local function deep_copy(tbl: { [string]: any })
	local copy = table.clone(tbl)

	for key, value in tbl do
		if type(value) == "table" and not value.class_name then
			-- ONLY recurse if the table is NOT another entity
			copy[key] = deep_copy(value)
		end
	end

	return copy
end

--[[
	If we wish to store any objects that require special treatment (i.e. atoms),
	we have to run the transformer to convert the objects into a serializable format
]]
local function copy_entity(entity: Entity): Entity
	local copy = deep_copy(entity) -- Raw copy of fields
	entity.data_table.transformer.transform(copy) -- Convert special objects to primitives

	setmetatable(copy, getmetatable(entity))

	return copy
end

local function copy_state(entity_table: State): State
	local state = {}

	for id, entity in entity_table do
		state[id] = copy_entity(entity)
	end

	return state
end

function world.generate_snapshot(): Snapshot
	return {
		creation_time = workspace:GetServerTimeNow(),
		tick = world.tick,
		state = copy_state(world.networked_entities),
	}
end

return world
