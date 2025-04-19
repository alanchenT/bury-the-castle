local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Effects = ReplicatedStorage:WaitForChild("Assets"):WaitForChild("Effects") :: Folder
local DefaultExplosionComponents = Effects:WaitForChild("DefaultExplosion") :: Folder

local BaseEffect = require("../BaseEffect")
local ParticleEmitterUtilities = require("@Utilities/ParticleEmitterUtilities")

type BaseEffect = BaseEffect.BaseEffect

local defaultComponents = DefaultExplosionComponents:GetChildren()

local function scale(self: BaseEffect): ()
	local scale = self.EffectData.Scale or 1

	for componentName, component in self.Components do
		if component:IsA("ParticleEmitter") then
			ParticleEmitterUtilities.ScaleSize(component, scale)
			ParticleEmitterUtilities.ScaleSpeed(component, scale)
		end
	end
end

return function(self: BaseEffect): BaseEffect
	self:CreateAnchor()
	self:CloneComponents(defaultComponents)
	self:ParentAllToAnchor()

	self:ApplyEffectData()
	scale(self)

	self:EnableAll()

	self:ScheduleDestroy()

	return self
end
