local engine = require("@engine")
local dt = engine.dt
local item = require("../item")
local types = require("../types")
local timer = require("@entities/timer")
local projectile = require("@entities/projectiles/projectile")
local projectile_schema = require("@entities/projectiles")

type ProjectileDefinition = projectile.ProjectileDefinition
type Projectile = projectile_schema.Projectile
type Timer = timer.Identity

export type ThrowableProjectileDefinition = item.ItemDefinition & {
	projectile_name: string,
	model_c0: types.ModelMotorOffsetData?,
	model_attach: types.ModelAttachOption?,

	throw_velocity_multiplier: number?,
	count: number,
	max_count: number,
	restore_time: number,
	restore_count: number,
}

local throwable_projectile = {
	class_name = "throwable_projectile",

	is_a = {
		item = true,
	},

	data_table = dt.extend(
		item.data_table,
		dt.new({
			count = dt.u8,
			restore_timer = timer.timer_field,
		})
	),

	prediction_table = {
		count = true,
		restore_field = timer.mispredict_evaluator,
	},
}
throwable_projectile.__index = throwable_projectile

export type Identity = item.Identity & {
	projectile_name: string,
	count: number,
	throw_velocity_multiplier: number,
	restore_timer: Timer,

	create_projectile_callback: (Projectile) -> ()?,
}

function throwable_projectile.new(): Identity
	local self = engine.set_class(item.new(), throwable_projectile) :: Identity
	self.restore_timer = timer.new()

	self.on_set_active:connect(function(activation_event)
		item.on_set_active(self, activation_event)
		item.equip(self)
	end)

	self.on_other_item_set_active:connect(function(activation_event)
		item.unequip(self)
	end)

	return self
end

function throwable_projectile.init(self: Identity)
	local definition = item.definition(self) :: ThrowableProjectileDefinition
	self.projectile_name = definition.projectile_name
	self.throw_velocity_multiplier = definition.throw_velocity_multiplier or 1
	self.count = definition.count
	self.restore_timer:set_duration(definition.restore_time)

	self.restore_timer.ended:connect(function(status)
		if status.state ~= "completed" then
			return
		end

		self.count = math.clamp(self.count + definition.restore_count, 0, definition.max_count)

		-- Keep restoring until we're full
		if self.count < definition.max_count then
			self.restore_timer:start()
		end
	end)

	item.init(self)

	local projectile_models = projectile_schema.models[definition.projectile_name]
	item.load_model(self, projectile_models.default)
end

function throwable_projectile.update(self: Identity)
	self.restore_timer:update()
end

function throwable_projectile.client_update(self: Identity) end

function throwable_projectile.destroy(self: Identity)
	item.destroy(self)
end

function throwable_projectile.can_throw(self: Identity): boolean
	return self.count > 0
end

function throwable_projectile.throw(self: Identity)
	if self.count >= 1 then
		self.count -= 1
	end

	local definition = item.definition(self) :: ThrowableProjectileDefinition
	if self.count < definition.max_count and not self.restore_timer.is_active then
		self.restore_timer:start()
	end
end

function throwable_projectile.projectile_definition(self: Identity): ProjectileDefinition
	return projectile_schema.definitions[self.projectile_name]
end

function throwable_projectile.create_projectile(self: Identity): Projectile
	local new_projectile = projectile_schema.new_projectile(self.projectile_name)
	projectile.set_owner(new_projectile, self.owner)

	if self.create_projectile_callback then
		self.create_projectile_callback(new_projectile)
	end

	return new_projectile
end

return throwable_projectile
