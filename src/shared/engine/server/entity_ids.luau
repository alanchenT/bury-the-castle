local types = require("../types")
local constants = require("../constants")
local world = require("../world")

type EntityId = types.EntityId
type Tick = types.Tick

export type IdState =
	{
		status: "freed",
		freed_tick: Tick,
	}
	| {
		status: "using",
		used_tick: Tick,
	}

local AVAILABILITY_DELAY_TICKS = constants.UPDATE_RATE
local MAX_ENTITIES = constants.MAX_NETWORKED_ENTITIES

local free_ids = table.create(MAX_ENTITIES) :: { EntityId }
local id_updates = {} :: { [EntityId]: IdState }
local recently_freed_ids = {} :: { [EntityId]: true }

-- Backwards so that the first ID is 1
for i = MAX_ENTITIES, 1, -1 do
	table.insert(free_ids, i)
end

local entity_ids = {
	id_updates = id_updates,
}

@native
function entity_ids.get(): EntityId
	assert(#free_ids > 0, "Maximum IDs allocated")

	local id = table.remove(free_ids, #free_ids) :: EntityId

	id_updates[id] = {
		status = "using",
		used_tick = world.tick,
	}

	return id
end

@native
function entity_ids.free(id: EntityId)
	recently_freed_ids[id] = true

	id_updates[id] = {
		status = "freed",
		freed_tick = world.tick,
	}
end

@native
function entity_ids.update()
	for id in recently_freed_ids do
		local update = id_updates[id]
		if update.status ~= "freed" then
			continue
		end

		-- Add the ID back to the pool a certain number of ticks after it's freed
		if world.tick - update.freed_tick > AVAILABILITY_DELAY_TICKS then
			recently_freed_ids[id] = nil
			id_updates[id] = nil
			table.insert(free_ids, id)
		end
	end
end

@native
function entity_ids.peek(): EntityId?
	return free_ids[#free_ids]
end

@native
function entity_ids.is_free(id: EntityId): boolean
	if id_updates[id] and id_updates[id].status == "freed" then
		return true
	end

	return table.find(free_ids, id) ~= nil
end

@native
function entity_ids.entity_is_new_since(id: EntityId, tick: Tick): boolean
	local update = id_updates[id]
	if not update then
		return false
	end

	if update.status == "freed" then
		return false
	end

	-- TODO: Defer entity inserts to the next tick so this horrible-ness isn't necessary
	return update.used_tick >= tick
end

return entity_ids
