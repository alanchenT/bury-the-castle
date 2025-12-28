local dt_types = require("./dt/types")
local input_state = require("./input_state")

export type Input = input_state.Input
export type InputEvent = input_state.InputEvent

export type Cursor = dt_types.Cursor
export type DataTable<T = any> = dt_types.DataTable<T>

export type ClassName = string
export type EntityId = number
export type Tick = number
export type PlayerId = number

export type SnapshotType = "full" | "delta"

export type Snapshot = {
	creation_time: number,
	tick: Tick,
	state: State,
}

export type State = { [EntityId]: Entity }

export type EntityMetatable<T = any> = {
	__index: EntityMetatable<T>,

	class_name: ClassName,
	is_a: { [ClassName]: true },
	is_local: boolean,

	data_table: DataTable<T>,

	-- [Server, Client] Constructor, for initializing fields to default values and creating objects
	-- NETWORKED CONSTRUCTORS MUST NOT TAKE ANY PARAMETERS. IF THEY DO, DON'T EXPECT THEM TO WORK ON THE CLIENT
	new: () -> T,

	-- [Server, Client] Called when entity is inserted into the world
	init: (self: T) -> (),

	-- [Server] Update loop
	update: (self: T) -> (),

	-- [Client] Update loop
	client_update: (self: T) -> (),

	-- [Server, Client] Called when entity is removed from the world
	destroy: (self: T) -> (),
}

export type EntityFields = {
	id: EntityId, -- Networked ID
	owned_by: PlayerId?, -- Which player can predict this entity or just who it "belongs" to (e.g., who created it)

	-- Allow iteration through entity fields
	[string]: any,
}

export type Entity<T = any> = setmetatable<EntityFields, EntityMetatable<T>>

export type Effect<T = any> = {
	class_name: ClassName,
	data_table: DataTable<T>,

	new: () -> T,
	init: (self: T) -> (),
}

export type Entity2<T = any> = T & {
	id: EntityId, -- Networked ID
	local_id: EntityId, -- Local ID, not replicated

	is_local: boolean,

	-- Which player can predict this entity or just who it "belongs" to (e.g., who created it)
	owned_by: PlayerId?,

	-- Allow iteration through entity fields
	[string]: any,

	class_name: ClassName,
	is_a: { [ClassName]: true },
	data_table: DataTable<T>,

	new: () -> Entity2<T>,

	-- [Server, Client] Called when entity is inserted into the world
	init: (self: Entity2<T>) -> (),

	-- [Server] Update loop
	update: (self: Entity2<T>) -> (),

	-- [Client] Update loop
	client_update: (self: Entity2<T>) -> (),

	-- [Server, Client] Called when entity is removed from the world
	destroy: (self: Entity2<T>) -> (),
}

--[[
export type function DeepMerge(t1: type, t2: type): type
	-- Validate that both arguments are table types
	if not t1:is("table") then
		error("First argument must be a table type")
	end
	if not t2:is("table") then
		error("Second argument must be a table type")
	end

	local result = types.newtable()

	local props1 = t1:properties()
	local props2 = t2:properties()

	-- Process all keys from t1
	for key, prop1 in props1 do
		local prop2 = props2[key]

		if prop2 then
			-- Key exists in both tables
			local read1 = prop1.read
			local read2 = prop2.read

			-- Check if both are tables - if so, merge recursively
			if read1 and read2 and read1:is("table") and read2:is("table") then
				local merged = DeepMerge(read1, read2)
				result:setproperty(key, merged)
			else
				-- T2 takes precedence for non-table types
				result:setproperty(key, read2)
			end
		else
			-- Key only in t1 - add it to result
			result:setproperty(key, prop1.read)
		end
	end

	-- Add all properties that are only in t2
	for key, prop2 in props2 do
		if not props1[key] then
			result:setproperty(key, prop2.read)
		end
	end

	-- Handle indexers (if either table has one, prefer t2)
	local indexer2 = t2:indexer()
	local indexer1 = t1:indexer()
	if indexer2 then
		result:setindexer(indexer2.index, indexer2.readresult)
	elseif indexer1 then
		result:setindexer(indexer1.index, indexer1.readresult)
	end

	return result
end
]]

export type function StripMetatable(ty: type)
	if not ty:is("table") then
		error("Argument must be a table type")
	end

	local result = types.newtable()
	local props = ty:properties()

	for key, prop in props do
		result:setproperty(key, prop.read)
	end

	return result
end

return nil
