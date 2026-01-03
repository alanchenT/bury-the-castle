local run_context = require("@shared/run_context")
local types = require("./types")
local animator = require("@self/animator")
local world = require("./world")
local snapshot_buffer = require("./snapshot_buffer")

type EntityId = types.EntityId
type Entity = types.Entity
type Tick = types.Tick
type LimbInfo = animator.LimbInfo
type SnapshotBuffer = snapshot_buffer.Identity

type Pose = {
	transform: CFrame,
	limb_transforms: { [string]: CFrame },
}

local LOCK_TRANSPARENCY_ATTRIBUTE = "lock_transparency"
local ENTITY_ID_ATTRIBUTE = "entity_id"

-- Why Lighting?
local LOCKED_MODEL_PARENT = game:GetService("Lighting")

local client_active_world_models: Folder
if run_context.IS_SERVER then
	client_active_world_models = Instance.new("Folder")
	client_active_world_models.Name = "active_world_models"
	client_active_world_models.Parent = workspace
else
	client_active_world_models = workspace:WaitForChild("active_world_models") :: Folder
end

local server_active_world_models: Folder
if run_context.IS_SERVER then
	server_active_world_models = Instance.new("Folder")
	server_active_world_models.Name = "active_world_models"
	server_active_world_models.Parent = workspace.CurrentCamera
end

local replicated_world_models: Folder
if run_context.IS_SERVER then
	replicated_world_models = Instance.new("Folder")
	replicated_world_models.Name = "replicated_world_models"
	replicated_world_models.Parent = workspace
else
	replicated_world_models = workspace:WaitForChild("replicated_world_models") :: Folder
end

local active_world_models = if run_context.IS_CLIENT then client_active_world_models else server_active_world_models

local world_model_registry = {} :: { [number]: Identity }
local world_model_registry_id = 1

local world_model = {
	LOCK_TRANSPARENCY_ATTRIBUTE = LOCK_TRANSPARENCY_ATTRIBUTE,
	ENTITY_ID_ATTRIBUTE = ENTITY_ID_ATTRIBUTE,
	LOCKED_MODEL_PARENT = LOCKED_MODEL_PARENT,

	CLIENT_WORLD_MODELS = client_active_world_models,

	registry = world_model_registry,
}
world_model.__index = world_model

export type Identity = setmetatable<
	{
		entity_id: EntityId,
		-- Live transform
		transform: CFrame,
		limb_transforms: { [string]: CFrame },

		pose_history: SnapshotBuffer,

		-- Actual Roblox instance
		instance: Model,
		primary_part: BasePart,

		registry_id: number,

		-- The tick to destroy the model
		deadline: Tick,

		-- Is the model's transform handled by Roblox physics or are we running our own physics?
		is_simulated: boolean,
		should_interpolate: boolean,

		-- Should the model be placed in the replicated world models folder?
		is_replicated: boolean,

		transparency: number,
	},
	typeof(world_model)
>

function world_model.get_model(entity: Entity): Identity?
	return (entity :: any).model
end

function world_model.new(model: Model?): Identity
	local self = setmetatable({
		entity_id = 0,

		transform = CFrame.identity,
		limb_transforms = {},

		pose_history = snapshot_buffer.new(),

		registry_id = world_model_registry_id,
		deadline = math.huge,
		is_simulated = false,
		should_interpolate = true,
		is_replicated = false,

		transparency = 0,
	}, world_model) :: Identity

	world_model_registry[world_model_registry_id] = self
	world_model_registry_id += 1

	if model then
		self:load(model)
	end

	return self
end

function world_model.animating() end

function world_model.set_limb_info(self: Identity, limb_info: LimbInfo) end

function world_model.set_entity_id(self: Identity, entity: any)
	self.entity_id = entity.id
end

function world_model.get_active_parent(self: Identity): Folder
	return if self.is_replicated then replicated_world_models else active_world_models
end

function world_model.load_clone_of(self: Identity, model: Model)
	local clone = model:Clone()
	self:load(clone)
	return clone
end

function world_model.load(self: Identity, model: Model)
	if self:is_loaded() then
		self.instance:Destroy()
	end

	self:set_model(model)
	model.Parent = self:get_active_parent()

	if run_context.IS_SERVER then
		self.primary_part.Anchored = false
	end

	if run_context.IS_CLIENT and not self.is_replicated then
		self.primary_part.CanCollide = false
	end
end

-- Does not reparent or change network owner
function world_model.set_model(self: Identity, model: Model)
	model:SetAttribute(ENTITY_ID_ATTRIBUTE, self.entity_id)

	self.instance = model
	self.primary_part = model.PrimaryPart :: BasePart
end

function world_model.is_loaded(self: Identity): boolean
	return self.instance :: Model? ~= nil
end

function world_model.update(self: Identity, transform: CFrame?)
	self.transform = if self.is_simulated then transform :: CFrame else self.instance:GetPivot()

	self:update_history(world.tick, self)
end

function world_model.client_update(self: Identity, transform: CFrame)
	self.transform = transform

	self:update_history(world.latest_snapshot_tick(), self)
end

function world_model.update_history(self: Identity, tick: Tick, pose: Pose)
	self.pose_history:insert({
		creation_time = world.networked_entity_snapshots:from_tick(tick).creation_time,
		tick = tick,
		transform = pose.transform,
		limb_transforms = pose.limb_transforms,
	})

	-- Remove old poses (1 second expiry)
	self.pose_history:remove_expired()
end

function world_model.destroy(self: Identity)
	if self:is_loaded() then
		self.instance:Destroy()
	end

	-- Mark for deletion in render loop
	self.deadline = -1

	world_model_registry[self.registry_id] = nil
end

function world_model.get_pivot(self: Identity): CFrame
	return self.instance:GetPivot()
end

function world_model.pivot_to(self: Identity, cframe: CFrame)
	self.instance:PivotTo(cframe)
end

function world_model.articulate_pose(self: Identity, pose: Pose)
	self:pivot_to(pose.transform)

	for limb_name, cframe in pose.limb_transforms do
	end
end

function world_model.articulate(self: Identity)
	self:articulate_pose(self)
end

function world_model.articulate_interpolated(self: Identity, from: Tick, to: Tick, alpha: number)
	local from_pose = self.pose_history:from_tick(from) :: Pose?
	local to_pose = self.pose_history:from_tick(to) :: Pose?

	if from_pose and to_pose then
		if self.transparency == 1 then
			self:set_transparency(0)
		end

		local lerped_pose = {
			transform = from_pose.transform:Lerp(to_pose.transform, alpha),
			limb_transforms = {},
		}

		self:articulate_pose(lerped_pose)
	else
		-- Don't show the model if we can't interpolate fully cause it'll look awful
		if self.transparency < 1 then
			self:set_transparency(1)
		end

		self:articulate()
	end
end

function world_model.set_transparency(self: Identity, alpha: number, exclude_list: { string }?)
	for i, descendant in self.instance:GetDescendants() do
		if descendant:IsA("BasePart") then
			if descendant:GetAttribute(LOCK_TRANSPARENCY_ATTRIBUTE) then
				continue
			end

			if exclude_list and table.find(exclude_list, descendant.Name) then
				continue
			end

			descendant.Transparency = alpha
		end
	end

	self.transparency = alpha
end

function world_model.set_anchored(self: Identity, state: boolean)
	self.primary_part.Anchored = state
end

function world_model.lock(self: Identity, state: boolean)
	self.primary_part.Anchored = state

	if state then
		self.instance.Parent = LOCKED_MODEL_PARENT
	else
		self.instance.Parent = self:get_active_parent()
	end
end

function world_model.is_locked(self: Identity): boolean
	return self.instance.Parent == LOCKED_MODEL_PARENT
end

return world_model
