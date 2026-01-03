local engine = require("@engine")
local dt = engine.dt
local schema = require("../../effects")
local explosion = require("./explosion")
local world_model_attachment = require("./world_model_attachment")

local primer_charge_explosion = {
	class_name = "effect_primer_charge_explosion",

	data_table = dt.new({
		explosion_asset = schema.effect_asset_field,
		fuse_prime_assest = schema.effect_asset_field,
		position = dt.vec3,
		entity_ids = dt.array(dt.entity_id),
	}),
}
primer_charge_explosion.__index = primer_charge_explosion

export type Identity = setmetatable<{
	explosion_asset: string,
	fuse_prime_assest: string,
	position: Vector3,
	entity_ids: { engine.EntityId },
}, typeof(primer_charge_explosion)>

function primer_charge_explosion.new(): Identity
	local self = {
		explosion_asset = "",
		fuse_prime_assest = "",
		position = Vector3.zero,
		entity_ids = {},
	}
	setmetatable(self, primer_charge_explosion)

	return self
end

function primer_charge_explosion.init(self: Identity)
	local explosion = explosion.new()
	explosion.asset = self.explosion_asset
	explosion.cframe = CFrame.new(self.position)

	explosion:init()

	for _, entity_id in self.entity_ids do
		local attachment = world_model_attachment.new()
		attachment.asset = self.fuse_prime_assest
		attachment.entity_id = entity_id

		attachment:init()
	end
end

return primer_charge_explosion
