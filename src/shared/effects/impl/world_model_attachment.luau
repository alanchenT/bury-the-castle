local engine = require("@engine")
local dt = engine.dt
local schema = require("../../effects")
local effect = require("../effect")

local world_model_attachment = {
	class_name = "effect_world_model_attachment",

	data_table = dt.new({
		asset = schema.effect_asset_field,
		entity_id = dt.entity_id,
		scale = dt.f16,
	}),
}
world_model_attachment.__index = world_model_attachment

export type Identity = setmetatable<{
	asset: string,
	entity_id: engine.EntityId,
	scale: number,
}, typeof(world_model_attachment)>

function world_model_attachment.new(): Identity
	local self = {
		asset = "",
		entity_id = 0,
		scale = 1,
	}
	setmetatable(self, world_model_attachment)

	return self
end

function world_model_attachment.init(self: Identity)
	local instances = schema.assets[self.asset]

	local entity = engine.from_net_id(self.entity_id)
	if not entity then
		return
	end

	local model = engine.model(entity)
	if not model then
		return
	end

	if not model:is_loaded() then
		return
	end

	local used_instances = effect.clone(instances, model.primary_part)
	effect.enable_all(used_instances)

	task.delay(5, function()
		for _, instance in used_instances do
			instance:Destroy()
		end
	end)
end

return world_model_attachment
