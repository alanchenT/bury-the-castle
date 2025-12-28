local particle_emitter_utils = require("@utils/particle_emitter_utils")

local effect = {}

function effect.scale_particle_emitters(root: Instance, scale: number)
	for i, child in root:GetChildren() do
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

function effect.enable_all(root: BasePart)
	for i, child in root:GetChildren() do
		effect.enable(child)
	end
end

function effect.disable_all(root: BasePart)
	for i, child in root:GetChildren() do
		effect.disable(child)
	end
end

return effect
