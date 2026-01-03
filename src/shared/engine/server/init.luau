local RunService = game:GetService("RunService")

local types = require("./types")
local player_records = require("@self/player_records")
local network_send = require("@self/network_send")
local world = require("./world")
local instances = require("./instances")
local server_handshake = require("@self/server_handshake")
local entity_ids = require("@self/entity_ids")

type Entity = types.Entity
type EntityInternal = types.EntityInternal
type PlayerRecord = player_records.Identity
type PlayerId = types.PlayerId
type Snapshot = types.Snapshot

local networked_entity_snapshots = world.networked_entity_snapshots

player_records.record_created:connect(function(record: PlayerRecord)
	network_send.player_added(record.id, record.player_instance :: Player)
	server_handshake(record)
end)

player_records.record_destroyed:connect(function(player_id: PlayerId)
	network_send.player_removing(player_id)
end)

instances.command_event.OnServerEvent:Connect(function(player: Player, received_buffer: buffer)
	local record = player_records.get_player_record(player)

	if not record then
		return
	end

	record:deserialize_commands(received_buffer)
end)

RunService.PostSimulation:Connect(function(delta_time: number)
	if not world.increment_tick() then
		return
	end

	-- Handle input
	for player_id, player_record in player_records.records do
		player_record:process_commands()
	end

	-- Call update functions on entities
	world.update(world.local_entities)
	world.update(world.networked_entities)

	entity_ids:update()

	-- Create and insert snapshot
	local snapshot = world.generate_snapshot()
	networked_entity_snapshots:insert(snapshot)
	networked_entity_snapshots:remove_expired()

	-- Serialize snapshots for players
	for player_id, player_record in player_records.records do
		if not player_record:should_send_update(world.clock_time) then
			continue
		end

		local comparison_snapshot =
			networked_entity_snapshots:from_tick(player_record.latest_acknowledged_update_tick) :: Snapshot
		if not comparison_snapshot then
			network_send.serialize_full_snapshot(player_id, snapshot)
			player_record.latest_acknowledged_update_tick = -1
			continue
		end

		network_send.serialize_delta_snapshot(player_id, snapshot, comparison_snapshot)
	end

	-- And finally, send them off
	network_send.dispatch()
end)

world.active = true

local server = {}

function server.insert(entity: Entity): number
	entity = entity :: EntityInternal
	if entity.is_local then
		world.insert_local(entity)
		return 0
	end

	local id = entity_ids.get()
	entity.id = id
	world.networked_entities[id] = entity

	entity:init()

	return id
end

function server.destroy(entity: Entity)
	entity = entity :: EntityInternal

	if entity.is_local then
		world.destroy_local(entity)
		return
	end

	local id = entity.id
	entity_ids.free(id)
	world.networked_entities[id] = nil
	entity:destroy()
end

return server
