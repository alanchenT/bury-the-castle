--!native

local Types = require("@Types")
local TableUtilities = require("@Utilities/TableUtilities")

type Entity = Types.Entity

export type IdAllocator = {
	Allocate: () -> number,
	Release: (id: number) -> (),
}

-- This is dumb: metatable shenanigans
local function copyEntityState(entity: Entity): Entity
	local copy = TableUtilities.DeepCopy(entity)
	setmetatable(copy, getmetatable(entity :: any))

	return copy
end

local Shared = {}

function Shared.IdAllocator(size: number): IdAllocator
	local freeIds = table.create(size) :: { number }

	-- Backwards so that the first ID is 0
	for i = size, 1, -1 do
		table.insert(freeIds, i)
	end

	local function allocate(): number
		assert(#freeIds > 0, `Maximum IDs allocated`)

		return table.remove(freeIds, #freeIds) :: number
	end

	local function release(id: number): ()
		table.insert(freeIds, 1, id)
	end

	return {
		Allocate = allocate,
		Release = release,
	}
end

function Shared.TagEntityInstances(entity: any): ()
	local instanceKeys = entity.InstanceKeys

	if not instanceKeys then
		return
	end

	for key in instanceKeys do
		if entity[key] and typeof(entity[key]) == "Instance" then
			entity[key]:SetAttribute("EntityId", entity.Id)
		end
	end
end

-- This is dumb (true false)
function Shared.Update(entityTable: { Entity }): ()
	for i, entity in entityTable do
		if entity.Updated == false then
			entity:Update()
			entity.Updated = true :: false
		end
	end
end

function Shared.PostUpdate(entityTable: { Entity }): ()
	for i, entity in entityTable do
		entity:PostUpdate()
		entity.Updated = false
	end
end

function Shared.CopyEntityStates(entityTable: { Entity })
	local state = {}

	for i, entity in entityTable do
		state[i] = copyEntityState(entity)
	end

	return state
end

function Shared.GenerateSnapshot(entityTable: { Entity }, tick: number)
	return {
		CreationTime = workspace:GetServerTimeNow(),
		Tick = tick,
		State = Shared.CopyEntityStates(entityTable),
	}
end

return Shared
