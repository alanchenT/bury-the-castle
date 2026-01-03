local engine = require("@engine")
local dt = engine.dt
local schema = require("../../effects")
local explosion = require("./explosion")
local world_model_attachment = require("./world_model_attachment")

local demoman_parry = {
	class_name = "effect_demoman_parry",

	data_table = dt.new({
		explosion_asset = schema.effect_asset_field,
		entity_ids = dt.array(dt.entity_id),
	}),
}
demoman_parry.__index = demoman_parry

export type Identity = setmetatable<{
	explosion_asset: string,
	entity_ids: { engine.EntityId },
}, typeof(demoman_parry)>

function demoman_parry.new(): Identity
	local self = {
		explosion_asset = "",
		entity_ids = {},
	}
	setmetatable(self, demoman_parry)

	return self
end

function demoman_parry.init(self: Identity)
	for _, entity_id in self.entity_ids do
		local entity = engine.from_net_id(entity_id)
		local model = engine.model(entity)

		if not model then
			continue
		end

		local explosion = explosion.new()
		explosion.asset = self.explosion_asset
		explosion.cframe = model:get_pivot()

		explosion:init()

		-- local attachment = world_model_attachment.new()
		-- attachment.asset = self.fuse_prime_assest
		-- attachment.entity_id = entity_id
		-- attachment:init()
	end
end

return demoman_parry
