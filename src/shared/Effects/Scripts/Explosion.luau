local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Effects = ReplicatedStorage:WaitForChild("Assets"):WaitForChild("Effects") :: Folder
local DefaultExplosionComponents = Effects:WaitForChild("DefaultExplosion") :: Folder

local BaseEffect = require("../BaseEffect")
local ParticleEmitterUtilities = require("@Utilities/ParticleEmitterUtilities")
local Base = require(ReplicatedStorage.Shared.Core.Game.Base)

local EffectVariants = require("../EffectVariants")

type BaseEffect = BaseEffect.BaseEffect

local defaultComponents = DefaultExplosionComponents:GetChildren()
local variants, variantComponents = BaseEffect.RegisterVariants(EffectVariants.Explosion :: any)

return function(self: BaseEffect): BaseEffect
	self:CreateAnchor()

	local components = defaultComponents
	local variantId = self.EffectData.Variant
	if variantId then
		local variantName = variants[variantId]
		components = variantComponents[variantName]
	end

	self:CloneComponents(components)
	self:ParentAllToAnchor()

	self:ApplyEffectData()
	BaseEffect.ScaleParticleEmitters(self.Components, self.EffectData.Scale or 1)

	self:EnableAll()

	self:ScheduleDestroy()

	return self
end
