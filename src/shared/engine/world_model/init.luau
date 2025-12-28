local run_context = require("@shared/run_context")
local types = require("./types")
local animator = require("@self/animator")
local world = require("./world")
local snapshot_buffer = require("./snapshot_buffer")

type Tick = types.Tick
type LimbInfo = animator.LimbInfo
type SnapshotBuffer = snapshot_buffer.Identity

type Pose = {
	transform: CFrame,
	limb_transforms: { [string]: CFrame },
}

local LOCK_TRANSPARENCY_ATTRIBUTE = "lock_transparency"

-- Why Lighting?
local LOCKED_MODEL_PARENT = game:GetService("Lighting")

local active_world_models: Folder
active_world_models = Instance.new("Folder")
active_world_models.Parent = if run_context.IS_CLIENT then workspace else workspace.CurrentCamera
active_world_models.Name = "active_world_models"

local world_model_registry = {} :: { [number]: Identity }
local world_model_registry_id = 1

local world_model = {
	LOCK_TRANSPARENCY_ATTRIBUTE = LOCK_TRANSPARENCY_ATTRIBUTE,
	registry = world_model_registry,
}
world_model.__index = world_model

export type Identity = setmetatable<
	{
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

		transparency: number,
	},
	{ __index: typeof(world_model) }
>

function world_model.new(model: Model?): Identity
	local self = setmetatable({
		transform = CFrame.identity,
		limb_transforms = {},

		pose_history = snapshot_buffer.new(),

		registry_id = world_model_registry_id,
		deadline = math.huge,
		is_simulated = false,
		should_interpolate = true,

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

function world_model.load(self: Identity, model: Model)
	if self:is_loaded() then
		self.instance:Destroy()
	end

	local clone = model:Clone()
	clone.Parent = active_world_models

	self.instance = clone
	self.primary_part = clone.PrimaryPart :: BasePart

	if run_context.IS_SERVER then
		self.primary_part.Anchored = false
		self.primary_part:SetNetworkOwner(nil)
	end

	return clone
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
		creation_time = world.clock_time,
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
		self.instance.Parent = active_world_models
	end
end

function world_model.is_locked(self: Identity): boolean
	return self.instance.Parent == LOCKED_MODEL_PARENT
end

return world_model
