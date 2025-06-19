local BaseEffect = require("../BaseEffect")
local ParticleEmitterUtilities = require("@Utilities/ParticleEmitterUtilities")

local EffectVariants = require("../EffectVariants")

type BaseEffect = BaseEffect.BaseEffect

local variants, variantComponents = BaseEffect.RegisterVariants(EffectVariants.Singularity :: any)

return function(self: BaseEffect): BaseEffect
	self:CreateAnchor()
	-- self:CreateAttachmentAnchor() UNCOMMENT ME WHEN THE ATTACHMENT CHANGE IS LIVE

	self:CloneComponents(BaseEffect.GetComponentsForVariant(self.EffectData.Variant, variants, variantComponents))
	self:ParentAllToAnchor(true)

	self:ApplyEffectData()
	BaseEffect.ScaleParticleEmitters(self.Components, self.EffectData.Scale or 1)

	for name, component in self.Components do
		if name == "End" then
			continue
		end

		self:Enable(component)
	end
	-- self:EnableAll()

	local lifetime = self.EffectData.Lifetime or 10
	task.delay(lifetime, function()
		self:DisableAll()
		self:Enable("End") -- Power down
	end)

	self:ScheduleDestroy(lifetime + 5)

	return self
end
