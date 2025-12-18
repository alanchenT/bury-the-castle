local run_context = require("@shared/run_context")
local types = require("@self/types")
local dt = require("@self/dt")
local constants = require("@self/constants")
local world = require("@self/world")
local world_model = require("@self/world_model")

export type Entity<T = any> = types.Entity<T>

export type Input = types.Input
export type DataTable<T = any> = dt.DataTable<T>

export type ClassName = types.ClassName
export type EntityId = types.EntityId
export type Tick = types.Tick
export type PlayerId = types.PlayerId

export type WorldModel = world_model.Identity

-- Start the server

local engine = {
	dt = dt,
	world_model = world_model,

	insert_local = world.insert_local,
	destroy_local = world.destroy_local,

	from_net_id = world.from_net_id,

	constants = constants,

	is_server = run_context.is_server,
	is_client = run_context.is_client,
}

if run_context.is_server then
	local server = require("@self/server")

	engine.insert = server.insert
	engine.destroy = server.destroy
else
	local client = require("@self/client")

	engine.insert = client.insert
	engine.destroy = client.destroy
end

function engine.tick(): Tick
	return world.tick
end

function engine.clock_time(): Tick
	return world.clock_time
end

function engine.entity_is_a(entity: Entity, class_name: string): boolean
	return entity.is_a[class_name] == true
end

return engine
