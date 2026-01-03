local RunService = game:GetService("RunService")

local types = require("./types")
local network_receive = require("@self/network_receive")
local client_input = require("@self/client_input")
local world = require("./world")
local instances = require("./instances")
local diagnostics = require("@self/diagnostics")
local prediction = require("@self/prediction")
local client_handshake = require("@self/client_handshake")
local send_commands = require("@self/send_commands")
local resync = require("@self/resync")

require("@self/rendering")

type Entity = types.Entity
type EntityInternal = types.EntityInternal

local networked_entity_snapshots = world.networked_entity_snapshots
local networked_entities = world.networked_entities

local latest_server_update_tick = 0
local latest_server_update_time = 0

local player_id = client_handshake()

local function should_be_predicted(entity: EntityInternal): boolean
	return entity.owned_by == player_id and entity.prediction_table ~= nil
end

local function reconcile_networked_entity(client_mirror: EntityInternal, server_data: EntityInternal)
	client_mirror.data_table.transformer.reconcile(server_data, client_mirror)
end

instances.update_event.OnClientEvent:Connect(function(received_buffer: buffer)
	local metadata, server_snapshot = network_receive(received_buffer, networked_entity_snapshots)

	-- The payload was incomplete or invalid
	if not server_snapshot then
		return
	end

	local state, new_entities, deleted_entities =
		server_snapshot.state, server_snapshot.new_entities, server_snapshot.deleted_entities

	latest_server_update_tick = metadata.server_tick
	latest_server_update_time = workspace:GetServerTimeNow()

	if metadata.type == "delta" then
		prediction.set_latest_applied_command_id(metadata.latest_applied_command_id)
	end

	local new_entity_map = {}

	for i, new_entity_id in new_entities do
		if networked_entities[new_entity_id] then
			continue
			-- networked_entities[new_entity_id]:destroy()
			-- networked_entities[new_entity_id] = nil
		end

		local new_entity_data = state[new_entity_id]
		local metatable = getmetatable(new_entity_data)

		local new_entity = metatable.new()

		new_entity.id = new_entity_id -- Don't forget the ID

		networked_entities[new_entity_id] = new_entity
		new_entity_map[new_entity_id] = true
	end

	-- Delete all entities that need to go
	for i, deleted_entity_id in deleted_entities do
		if not networked_entities[deleted_entity_id] then
			continue
		end

		-- Doesn't matter if it's actually predicted
		prediction.destroy(deleted_entity_id)

		networked_entities[deleted_entity_id]:destroy()
		networked_entities[deleted_entity_id] = nil
	end

	prediction.verify(state)

	for entity_id, entity_data in state do
		-- For non-predicted entities, apply the server's state to its live state immediately
		if not prediction.is_predicted(entity_id) then
			reconcile_networked_entity(networked_entities[entity_id], entity_data)
		end

		if new_entity_map[entity_id] then
			networked_entities[entity_id]:init()
		end

		if should_be_predicted(networked_entities[entity_id]) then
			prediction.insert(networked_entities[entity_id])
		end
	end

	networked_entity_snapshots:insert({
		creation_time = metadata.server_time,
		tick = metadata.server_tick,
		state = state,
	})
end)

RunService.PostSimulation:Connect(function()
	if not world:increment_tick() then
		return
	end

	client_input.generate_command()

	for entity_id, entity in world.networked_entities do
		entity:client_update()
	end
	-- Only call update for local entities
	world.update(world.local_entities)

	-- Update predicted entities
	prediction.update()

	networked_entity_snapshots:remove_expired()

	send_commands(latest_server_update_tick)

	--resync(latest_server_update_tick, latest_server_update_time)
end)

local client = {
	insert = world.insert_local,
	destroy = world.destroy_local,
	player_id = player_id,
	input_state = client_input.input_state,
}

return client
