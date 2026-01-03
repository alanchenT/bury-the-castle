local engine = require("@engine")
local dt = engine.dt
local item = require("../item")
local projectile = require("@entities/projectiles/projectile")
local projectile_spawner = require("../projectile_spawner")
local timer = require("@entities/timer")
local throwable_projectile = require("./throwable_projectile")

type Item = item.Identity
type Timer = timer.Identity
type ThrowableProjectile = throwable_projectile.Identity

export type DemomanRightArmDefinition = item.ItemDefinition & {
	throw_cooldown: number,
	switch_cooldown: number,
}

local demoman_right_arm = {
	class_name = "demoman_right_arm",

	is_a = {
		item = true,
	},

	data_table = dt.extend(
		item.data_table,
		dt.new({
			throw_timer = timer.timer_field,
		})
	),

	prediction_table = {
		throw_timer = timer.mispredict_evaluator,
	},
}
demoman_right_arm.__index = demoman_right_arm

export type Identity = Item & {
	throw_timer: Timer,
	projectile_to_throw: ThrowableProjectile?,
}

function demoman_right_arm.new(): Identity
	local self = engine.set_class(item.new(), demoman_right_arm) :: Identity
	self.throw_timer = timer.new()

	self.on_set_active:connect(function(activation_event)
		item.on_set_active(self, activation_event)
	end)

	self.on_other_item_set_active:connect(function(activation_event)
		-- We're unequipping that item, so ignore
		if not activation_event.is_active then
			return
		end

		local item = activation_event.item

		-- We can't throw this thing
		if not engine.is_a(item, throwable_projectile.class_name) then
			return
		end

		self.projectile_to_throw = activation_event.item :: ThrowableProjectile
	end)

	return self
end

function demoman_right_arm.init(self: Identity)
	local definition = item.definition(self) :: DemomanRightArmDefinition
	self.throw_timer:set_duration(definition.throw_cooldown)

	self.on_input:connect(function(input_event)
		if not self.is_active then
			return
		end

		local input = input_event.name
		if input == "mouse_1" and input_event.state == "pressed" then
			if self.throw_timer.is_active then
				return
			end

			demoman_right_arm.spawn_bomb(self)
		end
	end)

	item.init(self)
end

function demoman_right_arm.update(self: Identity)
	self.throw_timer:update()
end

function demoman_right_arm.client_update(self: Identity)
	--self.throw_timer:update()
end

function demoman_right_arm.destroy(self: Identity)
	item.destroy(self)
end

function demoman_right_arm.spawn_bomb(self: Identity)
	if not self.owner then
		return
	end

	if not self.projectile_to_throw then
		return
	end

	if not throwable_projectile.can_throw(self.projectile_to_throw) then
		return
	end

	self.throw_timer:start()
	-- Deduct item values
	throwable_projectile.throw(self.projectile_to_throw)

	if engine.IS_CLIENT then
		return
	end

	local spawn_result = projectile_spawner.determine_spawn_position(self)

	local new_projectile = throwable_projectile.create_projectile(self.projectile_to_throw)
	engine.insert(new_projectile)

	local raycast_result = spawn_result.raycast_result
	if raycast_result then -- Don't spawn things inside or through walls
		projectile.set_position(
			new_projectile,
			raycast_result.Position - projectile.size(new_projectile).Z / 2 * self.owner.look_vector
		)
		projectile.trigger_touched(new_projectile, raycast_result.Instance)
	else
		projectile.set_position(new_projectile, spawn_result.position)
		projectile.apply_impulse(
			new_projectile,
			self.owner.look_vector,
			45 * self.projectile_to_throw.throw_velocity_multiplier,
			true
		)
	end
end

return demoman_right_arm
