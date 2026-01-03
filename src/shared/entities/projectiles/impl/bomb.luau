local engine = require("@engine")
local dt = engine.dt
local projectile = require("../projectile")
local explosion = require("@effects/impl/explosion")
-- local events = require("@entities/events")
local damage_event = require("@entities/events/damage_event")

local charm = require("@pkg/charm")
local atom = charm.atom

export type BombDefinition = projectile.ProjectileDefinition & {
	fuse: number,
	blast_radius: number,

	effects: {
		explosion: string?,
	}?,

	knockback_properties: damage_event.KnockbackProperties,
	explosion_damage_properties: damage_event.DamageProperties,
}

local DEFAULT_EXPLOSION_ASSET = "explosions/default"

local bomb = {
	class_name = "bomb",

	is_a = {
		projectile = true,
	},

	data_table = dt.extend(
		projectile.data_table,
		dt.new({
			fuse = dt.f32,
			is_fuse_active = dt.atom(dt.bool),
		})
	),
}
bomb.__index = bomb

export type Identity = projectile.Identity & {
	definition: BombDefinition,
	--- A negative fuse is essentially an infinite fuse
	fuse: number,
	is_fuse_active: charm.Atom<boolean>,
}

function bomb.new(): Identity
	local self = engine.set_class(projectile.new(), bomb) :: Identity
	self.fuse = -1
	self.is_fuse_active = atom(false)

	return self
end

function bomb.init(self: Identity)
	projectile.init(self)

	if engine.IS_SERVER then
		self.fuse = self.definition.fuse

		self.touched:connect(function(part: BasePart)
			bomb.on_touched(self, part)
		end)
	end

	if engine.IS_CLIENT then
	end
end

function bomb.update(self: Identity)
	if self.scheduled_for_cleanup() == true then
		engine.destroy(self)
	end

	projectile.update(self)

	if self.is_fuse_active() and self.fuse >= 0 then
		self.fuse = math.max(0, self.fuse - engine.constants.DELTA_TIME)
	end

	if self.fuse == 0 and self.scheduled_for_cleanup() == false then
		self.scheduled_for_cleanup(true)
		bomb.explode(self)
	end
end

function bomb.client_update(self: Identity)
	projectile.client_update(self)
end

function bomb.has_infinite_fuse(self: Identity): boolean
	return self.fuse == -1
end

function bomb.create_explosion_effect(self: Identity)
	local effect = explosion.new()

	local definition = self.definition

	if definition.effects and definition.effects.explosion then
		effect.asset = definition.effects.explosion
	else
		effect.asset = DEFAULT_EXPLOSION_ASSET
	end

	effect.cframe = self.cframe
	effect.scale = 2
	engine.effects.create(effect)
end

function bomb.explode(self: Identity)
	if engine.IS_CLIENT then
		return
	end

	bomb.create_explosion_effect(self)

	local definition = self.definition

	local entities = engine.query.sphere({
		position = self.cframe.Position,
		radius = definition.blast_radius,
	})

	for entity_id, result in entities do
		if result.distance == math.huge then
			continue
		end

		local event = damage_event.new({
			target = result.entity,
			inflictor = self,
			attacker = self.owner(),
			distance = result.distance,
			damage_origin = self.cframe.Position,
			damage_properties = definition.explosion_damage_properties,
			knockback_properties = definition.knockback_properties,

			kill_types = { self.name, "bomb_explosion" },
		})
		local damage_results = event:deal_damage()

		print(result.distance, engine.class_name(result.entity), damage_results)
	end
end

function bomb.on_touched(self: Identity, part: BasePart)
	local touched_entity = engine.query.entity_from_part(part)
	if not touched_entity then
		-- If we hit world geometry, light the fuse
		if not self.is_fuse_active() then
			self.is_fuse_active(true)
		end

		return
	end

	if engine.is_a(touched_entity, "character") then
		if projectile.is_invalid_owner_collision(self, touched_entity) then
			return
		end

		-- Blow up if our fuse isn't lit and we hit a character
		if not self.is_fuse_active() then
			self.fuse = 0
			return
		end
	end
end

function bomb.destroy(self: Identity)
	projectile.destroy(self)
end

return bomb
