local PhysicsService = game:GetService("PhysicsService")

local engine = require("@engine")
local dt = engine.dt
local signal = require("@utils/signal")
local model_utils = require("@utils/model_utils")
local types = require("./types")
local schema = require("../projectiles")

local charm = require("@pkg/charm")
local atom = charm.atom

type Entity = engine.Entity
type PlayerId = engine.PlayerId
type WorldModel = engine.WorldModel
type Signal<T = any> = signal.Identity<T>

type Atom<T> = charm.Atom<T>

type CustomPhysicalProperties = types.CustomPhysicalProperties
type ProjectileModelDefinition = types.ProjectileModelDefinition
type ProjectileDefinition = types.ProjectileDefinition

local data_table = dt.new({
	name = schema.projectile_type_field,
	cframe = dt.cframe,
	owned_by = dt.atom(dt.player_id),
})

local projectile = {
	class_name = "projectile",
	data_table = data_table,
}
projectile.__index = projectile

export type Identity = setmetatable<
	{
		name: string,
		cframe: CFrame,
		owned_by: Atom<PlayerId>,

		physical_properties: CustomPhysicalProperties?,

		model: WorldModel,

		--- Which entity originally created the projectile
		creator: Entity,

		--- Which entity we consider currently owns the projectile
		owner: Entity,

		on_update: Signal,

		touched: Signal<BasePart>,
		touched_connection: RBXScriptConnection,
	},
	typeof(projectile)
>

function projectile.new()
	local self = {
		name = "",
		cframe = CFrame.identity,
		owned_by = atom(0),

		model = engine.world_model.new(),

		on_update = signal(),
		touched = signal(),
	}
	setmetatable(self, projectile)

	return self
end

function projectile.init(self: Identity)
	local definition = schema.definitions[self.name]
	local model = schema.models[self.name]

	self.model:load(model)

	if engine.is_server then
		self.model.primary_part:SetNetworkOwner()
		self.model:set_anchored(false)
	end

	-- Teleport the model to the starting CFrame
	self.model:pivot_to(self.cframe)

	local impl = schema.get_impl(definition.impl)

	self.touched_connection = self.model.primary_part.Touched:Connect(function(other_part: BasePart)
		-- Don't collide with ourselves or things we aren't supposed to
		if
			not PhysicsService:CollisionGroupsAreCollidable(
				other_part.CollisionGroup,
				self.model.primary_part.CollisionGroup
			) or other_part:IsDescendantOf(self.model.primary_part)
		then
			return
		end

		self.touched:fire(other_part)
	end)
end

function projectile.mass(self: Identity): number
	return self.model.primary_part.AssemblyMass
end

function projectile.disable_collision_with_owner(self: Identity, duration: number)
	local owner_model = self.owner.model

	if not owner_model then
		return
	end

	-- TODO: Figure this out
	local constraints =
		model_utils.create_no_collision_constraints(self.model.instance, owner_model.instance.primary_part)

	task.delay(duration, function()
		for i, constraint in constraints do
			constraint:Destroy()
		end
	end)
end

function projectile.apply_impulse(self: Identity, direction: Vector3, velocity: number, multiply_by_mass: true?)
	local velocity_vector = direction * velocity

	if multiply_by_mass == true then
		velocity_vector *= self.model.primary_part.AssemblyMass
	end

	self.model.primary_part:ApplyImpulse(velocity_vector)
end

function projectile.set_cframe(self: Identity, position: Vector3, look_vector: Vector3)
	local new_cframe = CFrame.new(position, position + look_vector)
	self.cframe = new_cframe
	self.model:pivot_to(self.cframe)
end

-- Preserves the rotation!
function projectile.set_position(self: Identity, position: Vector3)
	self.cframe = CFrame.new(position) * self.model:get_pivot().Rotation
	self.model:pivot_to(self.cframe)
end

function projectile.update(self: Identity)
	self.cframe = self.model:get_pivot()
	self.on_update:fire()
end

function projectile.client_update(self: Identity)
	self.model:client_update(self.cframe)
end

function projectile.destroy(self: Identity)
	self.model:destroy()

	if self.touched_connection then
		self.touched_connection:Disconnect()
	end
end

return projectile
