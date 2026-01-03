local run_context = require("@shared/run_context")
local types = require("@self/types")
local dt = require("@self/dt")
local constants = require("@self/constants")
local effects = require("@self/effects")
local input_state = require("@self/input_state")
local player_registry = require("@self/player_registry")
local player_records = require("@self/server/player_records")
local query = require("@self/query")
local world = require("@self/world")
local world_model = require("@self/world_model")

export type StripMetatable<T> = types.StripMetatable<T>

export type Entity = types.Entity

export type Input = types.Input
export type InputEvent = types.InputEvent
export type InputState = input_state.Identity

export type DataTable<T = any> = dt.DataTable<T>

export type ClassName = types.ClassName
export type EntityId = types.EntityId
export type Tick = types.Tick
export type PlayerId = types.PlayerId

export type QueryResult = query.QueryResult

export type WorldModel = world_model.Identity

export type PlayerRecord = player_records.Identity

local engine = {
	dt = dt,
	effects = effects,
	players = player_registry,
	input_state = input_state,
	query = query,
	world_model = world_model,

	insert_local = world.insert_local,
	destroy_local = world.destroy_local,
	from_net_id = world.from_net_id,
	get_model = world_model.get_model,

	constants = constants,

	IS_SERVER = run_context.IS_SERVER,
	IS_CLIENT = run_context.IS_CLIENT,
}

if run_context.IS_SERVER then
	local server = require("@self/server")

	engine.insert = server.insert
	engine.destroy = server.destroy
else
	local client = require("@self/client")

	engine.insert = client.insert
	engine.destroy = client.destroy

	engine.local_player_id = client.player_id
	engine.local_input_state = client.input_state
end

function engine.tick(): Tick
	return world.tick
end

function engine.clock_time(): Tick
	return world.clock_time
end

-- TODO: Hopefully, this doesn't need to exist in the future
function engine.set_class<T>(entity: T, class_metatable: any): T
	return setmetatable(entity, class_metatable) :: T
end

function engine.is_a(entity: Entity, class_name: ClassName): boolean
	return getmetatable(entity :: any).is_a[class_name] ~= nil
end

function engine.class_name(entity: Entity): ClassName
	return getmetatable(entity :: any).class_name
end

function engine.is_owned_by_player(entity: Entity): boolean
	return entity.owned_by ~= nil and entity.owned_by ~= 0
end

function engine.is_owned_locally(entity: Entity): boolean
	return engine.IS_CLIENT and entity.owned_by == engine.local_player_id
end

function engine.model(entity: Entity): WorldModel?
	return (entity :: any).model
end

return engine
