--[[
    Effects are the equivalent to Source Engine's temporary entities
]]

local types = require("../types")
local instances = require("../instances")
local entity_metadata = require("../entity_metadata")

type Effect = types.Effect

local function deserialize_effect(effect_buffer: buffer)
	local cursor = {
		buff = effect_buffer,
		pos = 0,
	}

	local class_id = buffer.readu16(cursor.buff, 0)
	cursor.pos += 2

	local class_name = entity_metadata.id_to_class_name[class_id]
	local metatable = entity_metadata.class_name_to_metatable[class_name]

	local effect_data = metatable.data_table.read_deltas(cursor)
	local new_effect = metatable.new()

	for key, value in effect_data do
		new_effect[key] = value
	end

	new_effect:init()
end

instances.effects_event.OnClientEvent:Connect(deserialize_effect)

local effects = {}

function effects.create(effect: any)
	effect:init()
end

function effects.queue_predicted() end

return effects
