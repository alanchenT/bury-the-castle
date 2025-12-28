local engine = require("@engine")
local dt = engine.dt
local item = require("../item")
local types = require("../types")
local timer = require("@entities/timer")
local projectile = require("@entities/projectiles/projectile")
local projectile_schema = require("@entities/projectiles")

type Item = item.Identity
type ModelMotorOffsetData = types.ModelMotorOffsetData
type ModelAttachOption = types.ModelAttachOption
type Projectile = projectile_schema.Projectile
type Timer = timer.Identity

export type ThrowableProjectileDefinition = item.ItemDefinition & {
	projectile_name: string,
	model_c0: ModelMotorOffsetData?,
	model_attach: ModelAttachOption?,

	throw_velocity_multiplier: number?,
}

local throwable_projectile = {
	class_name = "throwable_projectile",

	is_a = {
		throwable_projectile = true,
	},

	data_table = dt.extend(
		item.data_table,
		dt.new({
			count = dt.u8,
		})
	),
}
throwable_projectile.__index = throwable_projectile

export type Identity = setmetatable<Item & {
	projectile_name: string,
	count: number,
	throw_velocity_multiplier: number,
}, typeof(throwable_projectile)>

function throwable_projectile.new(): Identity
	local self = setmetatable(item.new(), throwable_projectile) :: Identity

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
	local projectile_models = projectile_schema.models[definition.projectile_name]

	self.projectile_name = definition.projectile_name
	self.throw_velocity_multiplier = definition.throw_velocity_multiplier or 1

	self.count = 10

	item.init(self)
	item.load_model(self, projectile_models.default)
end

function throwable_projectile.update(self: Identity) end

function throwable_projectile.client_update(self: Identity) end

function throwable_projectile.destroy(self: Identity)
	item.destroy(self)
end

function throwable_projectile.create_projectile(self: Identity): Projectile
	local new_projectile = projectile_schema.new_projectile(self.projectile_name)
	projectile.set_owner(new_projectile, self.owner)
	return new_projectile
end

return throwable_projectile
