local ParticleEmitterUtilities = require("@Utilities/ParticleEmitterUtilities")

local EffectScripts = script.Parent.Scripts
local EffectsFolder = workspace:WaitForChild("Effects") :: Folder

export type EffectData = {
	CFrame: CFrame?,
	Variant: number?,
	Scale: number?,
	Position: Vector3?,
	EntityId: number?,
	Delay: number,
}

export type EffectDefinition = {
	Name: string,
	EffectData: EffectData,
}

local anchorPart = Instance.new("Part")
anchorPart.Name = "EffectAnchor"
anchorPart.Size = Vector3.new(0.5, 0.5, 0.5)
anchorPart.Transparency = 1
anchorPart.Anchored = true
anchorPart.CanCollide = false
anchorPart.CanQuery = false
anchorPart.CanTouch = false

do
	local attachment = Instance.new("Attachment")
	attachment.Name = "Main"
	attachment.Parent = anchorPart
end

type EffectAnchor = typeof(anchorPart)

local BaseEffect = {}
BaseEffect.__index = BaseEffect

type Fields = {
	Anchor: EffectAnchor?,
	Components: { [string]: Instance },
	EffectData: EffectData,
}

export type BaseEffect = setmetatable<Fields, { __index: typeof(BaseEffect) }>

function BaseEffect.CreateAnchor(self: BaseEffect): EffectAnchor
	local anchor = anchorPart:Clone()
	anchor.Parent = EffectsFolder

	self.Anchor = anchor

	return anchor
end

function BaseEffect.ApplyEffectData(self: BaseEffect): ()
	local effectData = self.EffectData

	if self.Anchor then
		if effectData.CFrame then
			self.Anchor.CFrame = effectData.CFrame
		end

		if effectData.Position then
			self.Anchor.Position = effectData.Position
		end
	end
end

function BaseEffect.Enable(self: BaseEffect, component: Instance): ()
	if component:IsA("ParticleEmitter") then
		ParticleEmitterUtilities.Activate(component)
	elseif component:IsA("Sound") then
		component:Play()
	elseif component:IsA("AudioPlayer") then
		component:Play()
	end
end

function BaseEffect.Disable(self: BaseEffect, component: Instance)
	if component:IsA("ParticleEmitter") then
		component.Enabled = false
	elseif component:IsA("Sound") then
		component:Stop()
	elseif component:IsA("AudioPlayer") then
		component:Stop()
	end
end

function BaseEffect.EnableAll(self: BaseEffect): ()
	for i, component in self.Components do
		self:Enable(component)
	end
end

function BaseEffect.DisableAll(self: BaseEffect): ()
	for i, component in self.Components do
		self:Disable(component)
	end
end

function BaseEffect.CloneComponents(self: BaseEffect, components: { Instance }): ()
	for i, component in components do
		local clone = component:Clone()
		self.Components[clone.Name] = clone
	end
end

function BaseEffect.ParentAllToAnchor(self: BaseEffect): ()
	for componentName, component in self.Components do
		component.Parent = self.Anchor
	end
end

function BaseEffect.ScheduleDestroy(self: BaseEffect, time: number?): thread
	return task.delay(time or 10, function()
		self:Destroy()
	end)
end

function BaseEffect.Destroy(self: BaseEffect)
	if self.Anchor ~= nil then
		self.Anchor:Destroy()
	end

	table.clear(self.Components)
end

local function new(definition: EffectDefinition): BaseEffect
	local self = {
		Anchor = nil,
		Components = {},
		EffectData = definition.EffectData,
	} :: Fields
	setmetatable(self, BaseEffect)

	local implModule = EffectScripts:FindFirstChild(definition.Name, true)
	local impl = require(implModule) :: (BaseEffect) -> BaseEffect

	return impl(self)
end

return {
	new = new,
}
