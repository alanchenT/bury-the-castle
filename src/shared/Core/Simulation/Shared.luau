--!native

local Types = require("@Types")
local TableUtilities = require("@Utilities/TableUtilities")

type Entity = Types.Entity

export type IdAllocator = {
	Allocate: () -> number,
	Release: (id: number) -> (),
}

local entitiesByClass = {} :: { [string]: { any } }

-- This is dumb: metatable shenanigans
local function copyEntityState(entity: Entity): Entity
	local copy = TableUtilities.DeepCopy(entity)

	if entity.Proxy then
		copy = entity.Proxy.Send(copy)
	end

	setmetatable(copy, getmetatable(entity))

	return copy :: any
end

local Shared = {
	EntitiesByClass = entitiesByClass,
}

function Shared.OnEntityCreated(entity: any): ()
	local className = entity.ClassName
	if not entitiesByClass[className] then
		entitiesByClass[className] = {}
	end

	entitiesByClass[className][entity.Id] = entity
end

function Shared.OnEntityRemoved(entity: any): ()
	local className = entity.ClassName
	if not entitiesByClass[className] then
		return
	end

	entitiesByClass[className][entity.Id] = nil
end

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

-- TODO: Only tag WorldModel since that's the only instance key there ever will be?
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
