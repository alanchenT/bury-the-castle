local PhysicsService = game:GetService("PhysicsService")

local engine = require("@engine")
local dt = engine.dt
local signal = require("@utils/signal")
local model_utils = require("@utils/model_utils")
local types = require("./types")
local schema = require("../projectiles")

local charm = require("@pkg/charm")
local atom = charm.atom
local effect = charm.effect

type Entity = engine.Entity
type CustomPhysicalProperties = types.CustomPhysicalProperties
type ProjectileModelDefinition = types.ProjectileModelDefinition
export type ProjectileDefinition = types.ProjectileDefinition
export type Identity = types.Identity

local data_table = dt.new({
	name = schema.projectile_type_field,
	cframe = dt.cframe,
	owned_by = dt.player_id,
	scheduled_for_cleanup = dt.atom(dt.bool),
})

local projectile = {
	data_table = data_table,
}

function projectile.new(): Identity
	local self = {
		name = "",
		cframe = CFrame.identity,
		owned_by = 0,
		creation_time = 0,

		model = engine.world_model.new(),

		touched = signal(),

		owner = atom(nil),
		scheduled_for_cleanup = atom(false),
	}

	return self :: Identity
end

--- Bind a callback to change how the world model on the client responds to being scheduled for cleanup
function projectile.init(self: Identity, cleanup_callback: () -> ()?)
	self.definition = schema.definitions[self.name]
	self.creation_time = workspace:GetServerTimeNow()

	local models = schema.models[self.name]

	self.model:set_entity_id(self)
	self.model:load_clone_of(models.default)
	projectile.disable_collision_with_owner(self, 0.15)

	if engine.IS_SERVER then
		self.model.primary_part:SetNetworkOwner()
		self.model:set_anchored(false)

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

	-- Teleport the model to the starting CFrame
	self.model:pivot_to(self.cframe)

	-- It's possible that projectiles are immediately scheduled for cleanup when
	-- the client creates them, so using effect runs this immediately
	effect(function()
		local is_scheduled = self.scheduled_for_cleanup()

		if not is_scheduled then
			return
		end

		if cleanup_callback then
			cleanup_callback()
		else
			self.model:set_anchored(true)
			model_utils.set_interactable(self.model.instance, false)

			-- No need to set transparency on the server since no one's gonna be seeing it anyways
			if engine.IS_CLIENT then
				model_utils.set_transparency(self.model.instance, 1)
			end
		end
	end)
end

function projectile.set_owner(self: Identity, owner: any)
	self.owner(owner)
	self.owned_by = owner.owned_by
end

function projectile.size(self: Identity): Vector3
	return self.model.instance:GetExtentsSize()
end

function projectile.trigger_touched(self: Identity, part: BasePart)
	self.touched:fire(part)
end

function projectile.mass(self: Identity): number
	return self.model.primary_part.AssemblyMass
end

function projectile.disable_collision_with_owner(self: Identity, duration: number)
	local owner = self.owner() :: any
	if not owner then
		return
	end

	local owner_model = owner.model
	if not owner_model then
		return
	end

	-- TODO: Figure this out
	local constraints =
		model_utils.create_no_collision_constraints(self.model.instance, owner_model.instance.PrimaryPart)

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

-- Sometimes when spawned, the projectile immediately touches its spawner's character, so use this to discard those triggers
function projectile.is_invalid_owner_collision(self: Identity, touched_entity: Entity, threshold: number?): boolean
	if not self.owned_by then
		return false
	end

	if touched_entity ~= self.owner() then
		return false
	end

	return workspace:GetServerTimeNow() - self.creation_time < (threshold or 0.15)
end

return projectile
