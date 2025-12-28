local run_context = require("@shared/run_context")
local types = require("@self/types")
local dt = require("@self/dt")
local constants = require("@self/constants")
local effects = require("@self/effects")
local input_state = require("@self/input_state")
local player_registry = require("@self/player_registry")
local world = require("@self/world")
local world_model = require("@self/world_model")

export type StripMetatable<T> = types.StripMetatable<T>

export type Entity<T = any> = types.Entity<T>

export type Input = types.Input
export type InputEvent = types.InputEvent
export type InputState = input_state.Identity

export type DataTable<T = any> = dt.DataTable<T>

export type ClassName = types.ClassName
export type EntityId = types.EntityId
export type Tick = types.Tick
export type PlayerId = types.PlayerId

export type WorldModel = world_model.Identity

local engine = {
	dt = dt,
	effects = effects,
	players = player_registry,
	input_state = input_state,
	world_model = world_model,

	insert_local = world.insert_local,
	destroy_local = world.destroy_local,
	from_net_id = world.from_net_id,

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

return engine
