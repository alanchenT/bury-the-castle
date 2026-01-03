local particle_emitter_utils = require("@utils/particle_emitter_utils")

type Instances = { [string]: Instance }

local effect = {}

function effect.clone(instances: Instances, parent: Instance?): Instances
	local cloned_instances = {}

	for _, instance in instances do
		local clone = instance:Clone()
		cloned_instances[clone.Name] = clone
		clone.Parent = parent
	end

	return cloned_instances
end

function effect.scale_particle_emitters(root: Instance | Instances, scale: number)
	for _, child in (if typeof(root) == "Instance" then root:GetChildren() else root) do
		if child:IsA("ParticleEmitter") then
			particle_emitter_utils.scale_size(child, scale)
			particle_emitter_utils.scale_speed(child, scale)
		end
	end
end

function effect.enable(instance: Instance)
	if instance:IsA("ParticleEmitter") then
		particle_emitter_utils.activate(instance)
	elseif instance:IsA("Sound") then
		instance:Play()
	elseif instance:IsA("AudioPlayer") then
		instance:Play()
	end
end

function effect.disable(instance: Instance)
	if instance:IsA("ParticleEmitter") then
		instance.Enabled = false
	elseif instance:IsA("Sound") then
		instance:Stop()
	elseif instance:IsA("AudioPlayer") then
		instance:Stop()
	end
end

function effect.enable_all(root: BasePart | Instances)
	for _, child in (if typeof(root) == "Instance" then root:GetChildren() else root) do
		effect.enable(child)
	end
end

function effect.disable_all(root: BasePart | Instances)
	for _, child in (if typeof(root) == "Instance" then root:GetChildren() else root) do
		effect.disable(child)
	end
end

return effect
