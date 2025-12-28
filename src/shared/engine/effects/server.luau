--[[
    Effects are the equivalent to Source Engine's temporary entities
]]

local types = require("../types")
local instances = require("../instances")
local player_registry = require("../player_registry")
local entity_metadata = require("../entity_metadata")

type Effect = types.Effect
type PlayerId = types.PlayerId

local function serialize_effect(effect: Effect): buffer
	local cursor = {
		buff = buffer.create(900),
		pos = 0,
	}

	buffer.writeu16(cursor.buff, 0, entity_metadata.class_name_to_id[effect.class_name])
	cursor.pos += 2

	effect.data_table.write_deltas(cursor, effect)

	return cursor.buff
end

local effects = {}

function effects.create(effect: any)
	instances.effects_event:FireAllClients(serialize_effect(effect))
end

function effects.create_predicted(effect: any, predicted_for: PlayerId)
	local buff = serialize_effect(effect)

	for player_id, player in player_registry.registry do
		if player_id == predicted_for then
			continue
		end

		instances.effects_event:FireClient(player, buff)
	end
end

return effects
