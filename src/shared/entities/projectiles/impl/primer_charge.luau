local engine = require("@engine")
local dt = engine.dt
local projectile = require("../projectile")
local primer_charge_explosion = require("@effects/impl/primer_charge_explosion")
local bomb = require("./bomb")

type QueryResult = engine.QueryResult
type Bomb = bomb.Identity

export type PrimerChargeDefinition = projectile.ProjectileDefinition & {
	blast_radius: number,
	fuse_settings: { [number]: number },
}

local primer_charge = {
	class_name = "primer_charge",

	is_a = {
		projectile = true,
	},

	data_table = projectile.data_table,
}
primer_charge.__index = primer_charge

export type Identity = projectile.Identity & {
	definition: PrimerChargeDefinition,
	fuse_setting: number,
}

function primer_charge.new(): Identity
	local self = engine.set_class(projectile.new(), primer_charge) :: Identity
	self.fuse_setting = 1

	return self
end

function primer_charge.init(self: Identity)
	projectile.init(self)

	if engine.IS_SERVER then
		self.touched:connect(function(part: BasePart)
			primer_charge.on_touched(self, part)
		end)
	end
end

function primer_charge.update(self: Identity)
	projectile.update(self)
end

function primer_charge.client_update(self: Identity)
	projectile.client_update(self)
end

function primer_charge.create_explosion_effect(self: Identity, affected_entities: { number })
	local effect = primer_charge_explosion.new()
	effect.explosion_asset = "explosions/primer_charge"
	effect.fuse_prime_assest = "fuse_prime"
	effect.position = self.cframe.Position
	effect.entity_ids = affected_entities

	engine.effects.create(effect)
end

function primer_charge.explode(self: Identity)
	if engine.IS_CLIENT then
		return
	end

	local setting = self.fuse_setting
	local affected_entities = {}

	engine.query.sphere({
		position = self.cframe.Position,
		radius = self.definition.blast_radius,
		callback = function(result: QueryResult)
			local entity = result.entity

			if not engine.is_a(entity, bomb.class_name) then
				return
			end
			entity = entity :: Bomb

			if bomb.has_infinite_fuse(entity) then
				return
			end

			entity.fuse = self.definition.fuse_settings[setting]
			table.insert(affected_entities, entity.id)
		end,
	})

	primer_charge.create_explosion_effect(self, affected_entities)

	engine.destroy(self)
end

function primer_charge.on_touched(self: Identity, part: BasePart)
	-- Hit world geometry, so explode
	local entity = engine.query.entity_from_part(part)

	if not entity then
		primer_charge.explode(self)
		return
	end

	-- Hit ourselves too early, so don't explode
	if projectile.is_invalid_owner_collision(self, entity) then
		return
	end

	primer_charge.explode(self)
end

function primer_charge.destroy(self: Identity)
	projectile.destroy(self)
end

return primer_charge
