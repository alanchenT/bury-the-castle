local BaseEffect = require("../BaseEffect")
local ParticleEmitterUtilities = require("@Utilities/ParticleEmitterUtilities")

local EffectVariants = require("../EffectVariants")

type BaseEffect = BaseEffect.BaseEffect

local variants, variantComponents = BaseEffect.RegisterVariants(EffectVariants.Explosion :: any)

return function(self: BaseEffect): BaseEffect
	self:CreateAnchor()

	local components = BaseEffect.GetComponentsForVariant(self.EffectData.Variant, variants, variantComponents)
	self:CloneComponents(components)
	self:ParentAllToAnchor()

	self:ApplyEffectData()
	BaseEffect.ScaleParticleEmitters(self.Components, self.EffectData.Scale or 1)

	self:EnableAll()

	self:ScheduleDestroy()

	return self
end
