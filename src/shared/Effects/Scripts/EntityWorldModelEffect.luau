local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Effects = ReplicatedStorage:WaitForChild("Assets"):WaitForChild("Effects") :: Folder

local BaseEffect = require("../BaseEffect")
local Simulation = require("@Core/Simulation/Simulation")
local ParticleEmitterUtilities = require("@Utilities/ParticleEmitterUtilities")

local EffectVariants = require("../EffectVariants")

type BaseEffect = BaseEffect.BaseEffect

local variants, variantComponents = BaseEffect.RegisterVariants(EffectVariants.EntityWorldModelEffect :: any)

return function(self: BaseEffect): BaseEffect
	local variantId = self.EffectData.Variant
	assert(variantId, `EntityWorldModelEffect requires a Variant`)

	local variantName = variants[variantId]
	local components = variantComponents[variantName]

	local entityId = self.EffectData.EntityId
	assert(entityId, `EntityWorldModelEffect requires an EntityId`)

	local entity = Simulation.FromId(entityId)
	assert(entity and entity.WorldModel, `Invalid entity for EntityWorldModelEffect`)

	self.Anchor = entity.WorldModel.PrimaryPart

	self:CloneComponents(components)
	self:ParentAllToAnchor()

	self:ApplyEffectData()
	BaseEffect.ScaleParticleEmitters(self.Components, self.EffectData.Scale or 1)

	self:EnableAll()

	self.Anchor = nil
	self:ScheduleDestroy()

	return self
end
