local engine = require("@engine")
local dt = engine.dt
local item = require("../item")
local projectile = require("@entities/projectiles/projectile")
local timer = require("@entities/timer")
local demoman_parry = require("@effects/impl/demoman_parry")

type Item = item.Identity
type Projectile = projectile.Identity
type Timer = timer.Identity
type QueryResult = engine.QueryResult

export type DemomanLeftArmDefinition = item.ItemDefinition & {
	parry_cooldown: number,
	parry_force: number,
}

local PARRY_INTERVAL = 1 / 20 -- The command rate
local PARRY_HITBOXES = 4
local PARRY_HITBOX_SIZE = Vector3.new(10, 8, 12)

local demoman_left_arm = {
	class_name = "demoman_left_arm",

	is_a = {
		item = true,
	},

	data_table = dt.extend(
		item.data_table,
		dt.new({
			parry_timer = timer.timer_field,
		})
	),

	prediction_table = {
		parry_timer = timer.mispredict_evaluator,
	},
}
demoman_left_arm.__index = demoman_left_arm

export type Identity = Item & {
	parry_timer: Timer,
}

function demoman_left_arm.new(): Identity
	local self = engine.set_class(item.new(), demoman_left_arm) :: Identity
	self.parry_timer = timer.new()

	self.on_set_active:connect(function(activation_event)
		item.on_set_active(self, activation_event)
	end)

	return self
end

function demoman_left_arm.init(self: Identity)
	local definition = item.definition(self) :: DemomanLeftArmDefinition
	self.parry_timer:set_duration(definition.parry_cooldown)

	self.on_input:connect(function(input_event)
		if not self.is_active then
			return
		end

		local input = input_event.name
		if input == "mouse_2" and input_event.state == "pressed" then
			if self.parry_timer.is_active then
				return
			end

			demoman_left_arm.parry(self)
		end
	end)

	item.init(self)
end

function demoman_left_arm.update(self: Identity)
	self.parry_timer:update()
end

function demoman_left_arm.client_update(self: Identity)
	--self.throw_timer:update()
end

function demoman_left_arm.destroy(self: Identity)
	item.destroy(self)
end

function demoman_left_arm.parry(self: Identity)
	if not self.owner then
		return
	end

	local definition = item.definition(self) :: DemomanLeftArmDefinition

	self.parry_timer:start()

	if engine.IS_CLIENT then
		return
	end

	local overlap_params = OverlapParams.new()
	overlap_params.FilterType = Enum.RaycastFilterType.Exclude
	overlap_params:AddToFilter(self.owner.model.instance)

	local hit_entities_lookup = {}
	local hit_entity_ids = {}

	for i = 1, PARRY_HITBOXES do
		if not self.is_active then
			return
		end

		table.clear(hit_entity_ids)

		local look_vector = self.owner.look_vector
		local origin = self.owner.cframe.Position + look_vector * (PARRY_HITBOX_SIZE.Z / 2 + 1)

		engine.query.box({
			cframe = CFrame.new(origin, origin + look_vector),
			size = PARRY_HITBOX_SIZE,
			los_position = self.owner.cframe.Position,
			los_max_distance = PARRY_HITBOX_SIZE.Z + 1,
			overlap_params = overlap_params,
			callback = function(result: QueryResult)
				-- Can't parry non-projectiles
				if not engine.is_a(result.entity, "projectile") then
					return
				end

				-- Already parried
				if hit_entities_lookup[result.entity] then
					return
				end

				hit_entities_lookup[result.entity] = true
				table.insert(hit_entity_ids, result.entity.id)

				projectile.apply_impulse(result.entity :: Projectile, look_vector, definition.parry_force, true)
			end,
		})

		local effect = demoman_parry.new()
		effect.explosion_asset = "parry"
		effect.entity_ids = hit_entity_ids
		engine.effects.create(effect)

		task.wait(PARRY_INTERVAL)
	end
end

return demoman_left_arm
