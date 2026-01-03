local engine = require("@engine")
local players = engine.players
local character = require("@entities/characters/character")
local projectile = require("@entities/projectiles/projectile")

type Entity = engine.Entity
type Character = character.Identity
type Projectile = projectile.Identity

export type DamageType = "blast" | "physical" | "true" | "bypass" | "fire" | "lightning" | "elemental" | "magic"

--[[
    When computing the distance to the target for ramp-up/fall-off modifiers,
    use the distance from the target to...

    damage_origin: The position we set in the constructor
    inflictor: The entity most directly responsible for dealing damage (e.g. a rocket)
    attacker: The entity to whom the inflictor belongs (e.g., the character holding the weapon that shot a rocket)
    target: Itself (but offset a little)
]]
export type OriginType = "damage_origin" | "inflictor" | "attacker" | "target"

export type DistanceModifierType = "linear" | "cosine"

export type DistanceModifier = {
	type: DistanceModifierType?,
	origin: OriginType?,

	max: number?,
	min: number?,
	max_distance: number,
	min_distance: number,
}

export type DamageProperties = {
	base_damage: number,
	damage_type: { [DamageType]: number },
	distance_modifiers: { DistanceModifier }?,
	kill_types: { string }?,
}

export type KnockbackProperties = {
	base_value: number,
	multiply_by_mass: boolean?,
	distance_modifiers: { DistanceModifier }?,
	self_knockback_multiplier: number?,
}

export type DamageEventParams = {
	target: any,
	attacker: any?,
	inflictor: any,
	distance: number?,
	damage_origin: Vector3?,
	damage_properties: DamageProperties,
	knockback_properties: KnockbackProperties?,

	kill_types: { string },
	death_effect_name: string?,
}

export type DamageEventResults = {
	final_damage: number,
	damage_dealt: number,
	knockback_vector: Vector3,
	killed: boolean,
}

export type DamageEventSummary = {
	target_id: number,
	attacker_id: number?,
	results: DamageEventResults,
}

local DAMAGE_ORIGIN_OFFSET = Vector3.new(0, -2, 0)
local CHARACTER_KNOCKBACK_MULTIPLIER = 0.1

local function get_mass(entity: any): number
	local classes = entity.is_a

	if classes.projectile then
		local projectile_entity = entity :: Projectile
		return projectile_entity.model.primary_part.AssemblyMass
	elseif classes.character then
		local character_entity = entity :: Character
		local world_model = character_entity.model

		if world_model:is_loaded() then
			return world_model.primary_part.AssemblyMass
		end
	end

	return 1
end

local function get_health(entity: any): number
	local classes = entity.is_a

	if classes.character then
		local character_entity = entity :: Character
		return character_entity.health()
	elseif classes.projectile then
		local health = entity.health
		if health then
			return health
		end
	end

	return -1
end

local function deal_damage(entity: any, damage: number)
	local classes = entity.is_a

	if classes.character then
		local character_entity = entity :: Character
		local health = character_entity.health
		health(health() - damage)
	elseif entity.projectile then
		-- TODO: Custom damage function?
		local health = entity.health

		if health then
			entity.health = health - damage
		end
	end
end

local function get_origin(entity: any): Vector3?
	local classes = entity.is_a

	if classes.projectile then
		local projectile_entity = entity :: Projectile
		return projectile_entity.cframe.Position
	elseif classes.character then
		local character_entity = entity :: Character
		local world_model = character_entity.model

		if world_model:is_loaded() then
			return world_model:get_pivot().Position
		end
	end

	return nil
end

local function get_damage_origin(self: DamageEvent, origin_type: OriginType?): Vector3
	local current_origin_type: OriginType = origin_type or "damage_origin"

	-- Try damage origin first
	if current_origin_type == "damage_origin" then
		if self.damage_origin then
			return self.damage_origin
		end
		current_origin_type = "inflictor"
	end

	-- Try inflictor origin
	if current_origin_type == "inflictor" then
		local inflictor = self.inflictor
		if inflictor then
			local inflictor_origin = get_origin(inflictor)
			if inflictor_origin then
				return inflictor_origin
			end
		end
		current_origin_type = "attacker"
	end

	-- Try attacker origin
	if current_origin_type == "attacker" then
		local attacker = self.attacker
		if attacker then
			local attacker_origin = get_origin(attacker)
			if attacker_origin then
				return attacker_origin
			end
		end
		current_origin_type = "target"
	end

	-- Fall back to target origin
	return (get_origin(self.target) or Vector3.zero) + DAMAGE_ORIGIN_OFFSET
end

local function get_distance_modifier_coefficient(distance: number, distance_modifier: DistanceModifier?): number
	if not distance_modifier then
		return 1
	end

	local modifier_type = distance_modifier.type or "linear"
	local max = distance_modifier.max or 1
	local min = distance_modifier.min or 1
	local distance_for_max = distance_modifier.max_distance
	local distance_for_min = distance_modifier.min_distance

	if modifier_type == "linear" then
		local ratio = (distance - distance_for_min) / (distance_for_max - distance_for_min)
		return math.clamp(math.lerp(min, max, ratio), min, max)
	elseif modifier_type == "cosine" then
		local amplitude = (max - min) / 2
		local vertical_shift = (max + min) / 2
		local b = math.pi / (distance_for_min - distance_for_max)
		return math.clamp(amplitude * math.cos(b * (distance - distance_for_max)) + vertical_shift, min, max)
	end

	return 1
end

local function get_knockback(self: DamageEvent, knockback_properties: KnockbackProperties): (number, Vector3)
	local target_origin = get_origin(self.target)
	if not target_origin then
		return 0, Vector3.zero
	end

	local damage_origin = get_damage_origin(self)
	local knockback_magnitude = knockback_properties.base_value

	-- Apply mass multiplier if needed
	if knockback_properties.multiply_by_mass then
		knockback_magnitude *= get_mass(self.target)
	end

	-- Apply self-knockback multiplier if this is self-damage
	if self.target == self.attacker then
		local self_multiplier = knockback_properties.self_knockback_multiplier
		if self_multiplier then
			knockback_magnitude *= self_multiplier
		end
		-- Lower damage origin slightly for easier height gain
		damage_origin += DAMAGE_ORIGIN_OFFSET
	end

	local knockback_direction = target_origin - damage_origin

	-- Avoid NaN from zero-magnitude vectors
	if knockback_direction.Magnitude < 1e-4 then
		return knockback_magnitude, Vector3.zero
	end

	return knockback_magnitude, knockback_direction.Unit
end

local function apply_knockback(entity: any, knockback: Vector3): ()
	local classes = entity.is_a

	if classes.projectile then
		local projectile_entity = entity :: Projectile
		projectile.apply_impulse(projectile_entity, knockback.Unit, knockback.Magnitude)
	elseif classes.character then
		local character_entity = entity :: Character
		local world_model = character_entity.model

		if not world_model:is_loaded() then
			return
		end

		-- Characters take less knockback
		local adjusted_knockback = knockback * CHARACTER_KNOCKBACK_MULTIPLIER

		-- Tell the client to knock itself back if this is a player
		-- local player_record = character.player_record
		-- if player_record.player then
		-- 	PLAYER_KNOCKBACK_EVENT:fire({
		-- 		velocity = adjusted_knockback,
		-- 	}, simulation.get_player(character.player_id))
		-- else
		-- character:apply_impulse(adjusted_knockback)
	end
end

local function apply_distance_modifiers(
	self: DamageEvent,
	base_value: number,
	distance_modifier_list: { DistanceModifier }?
): number
	if not distance_modifier_list then
		return base_value
	end

	local target_origin = get_origin(self.target)
	if not target_origin then
		return base_value
	end

	local distance_coefficient = 1

	for _, distance_modifier in distance_modifier_list do
		local distance = self.distance

		-- Recalculate distance if needed
		if not distance or (distance_modifier.origin and distance_modifier.origin ~= "damage_origin") then
			distance = (target_origin - get_damage_origin(self, distance_modifier.origin)).Magnitude
		end

		distance_coefficient *= get_distance_modifier_coefficient(distance :: number, distance_modifier)
	end

	return base_value * distance_coefficient
end

local damage_event = {}
damage_event.__index = damage_event

export type DamageEvent = setmetatable<{
	target: any,
	attacker: any?,
	inflictor: any,
	distance: number?,
	damage_origin: Vector3?,
	damage_properties: DamageProperties,
	knockback_properties: KnockbackProperties?,

	results: DamageEventResults?,
	kill_types: { string },

	death_effect_name: string?,
}, typeof(damage_event)>

function damage_event.new(params: DamageEventParams): DamageEvent
	local self = {
		target = params.target,
		attacker = params.attacker,
		inflictor = params.inflictor,
		distance = params.distance,
		damage_origin = params.damage_origin,
		damage_properties = params.damage_properties,
		knockback_properties = params.knockback_properties,
		death_effect_name = params.death_effect_name,
		kill_types = {},
	}
	setmetatable(self, damage_event)

	-- Collect kill types from damage properties
	local damage_kill_types = params.damage_properties.kill_types
	if damage_kill_types then
		table.move(damage_kill_types, 1, #damage_kill_types, 1, self.kill_types)
	end

	-- Add custom kill types
	local custom_kill_types = params.kill_types
	if custom_kill_types then
		table.move(custom_kill_types, 1, #custom_kill_types, #self.kill_types + 1, self.kill_types)
	end

	return self :: DamageEvent
end

function damage_event.should_damage(self: DamageEvent): boolean
	local attacker = self.attacker

	-- Allow damage if there's no attacker
	if not attacker then
		return true
	end

	local target = self.target

	-- Allow self-damage
	if attacker == target then
		return true
	end

	-- TOOD: Check for friendly fire

	--[[
	local attacker_class = attacker.class_name
	local target_class = target.class_name

	if attacker_class == "character" and target_class == "character" then
		local attacker_team = attacker.team
		local target_team = target.team

		-- Block friendly fire (except for unassigned team)
		if attacker_team == target_team and attacker_team ~= "UNASSIGNED" then
			return false
		end
	end
    ]]

	return true
end

function damage_event.should_network(self: DamageEvent): Player?
	local results = self.results
	if not results then
		return nil
	end

	local attacker = self.attacker

	-- Network if:
	-- 1. Damage was dealt
	-- 2. There's an attacker
	-- 3. Not self-damage
	-- 4. Attacker has a player ID
	-- 5. Attacker has a world model
	if results.damage_dealt > 0 and attacker and self.target ~= attacker and attacker.owned_by and attacker.model then
		return players.from_player_id(attacker.owned_by :: number)
	end

	return nil
end

function damage_event.get_event_summary(self: DamageEvent): DamageEventSummary
	local attacker = self.attacker

	return {
		target_id = self.target.id,
		attacker_id = if attacker then attacker.id else nil,
		results = self.results,
	} :: DamageEventSummary
end

function damage_event.deal_damage(self: DamageEvent): DamageEventResults?
	if not self:should_damage() then
		return nil
	end

	local target = self.target
	local target_health = get_health(target)
	local damage_properties = self.damage_properties

	local final_damage = 0
	local damage_dealt = 0

	-- Calculate and apply damage if target has health
	if target_health > 0 then
		final_damage = damage_properties.base_damage
		final_damage = apply_distance_modifiers(self, final_damage, damage_properties.distance_modifiers)

		-- TODO: Apply damage resistances and vulnerabilities

		damage_dealt = math.ceil(math.clamp(final_damage, 0, target_health))
		deal_damage(target, damage_dealt)
	end

	-- Calculate and apply knockback
	local knockback_properties = self.knockback_properties
		or { base_value = damage_properties.base_damage } :: KnockbackProperties

	local knockback_magnitude, knockback_direction = get_knockback(self, knockback_properties)
	knockback_magnitude = apply_distance_modifiers(self, knockback_magnitude, knockback_properties.distance_modifiers)

	local knockback_vector = knockback_direction * knockback_magnitude
	apply_knockback(target, knockback_vector)

	-- Build results
	local damage_results = {
		final_damage = final_damage,
		damage_dealt = damage_dealt,
		knockback_vector = knockback_vector,
		killed = target_health > 0 and get_health(target) <= 0,
	}
	self.results = damage_results

	return damage_results
end

return damage_event
