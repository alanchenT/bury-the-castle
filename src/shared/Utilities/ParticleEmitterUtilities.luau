local MathUtilities = require("@Utilities/MathUtilities")

local ParticleEmitter = {}

function ParticleEmitter.ScaleSize(particleEmitter: ParticleEmitter, scale: number): ()
	particleEmitter.Size = MathUtilities.ScaleNumberSequence(particleEmitter.Size, scale)
end

function ParticleEmitter.ScaleSpeed(particleEmitter: ParticleEmitter, scale: number): ()
	particleEmitter.Speed = MathUtilities.ScaleNumberRange(particleEmitter.Speed, scale)
end

function ParticleEmitter.Activate(particleEmitter: ParticleEmitter): ()
	if particleEmitter:GetAttribute("EmitCount") then
		ParticleEmitter.Emit(particleEmitter)
	else
		particleEmitter.Enabled = true
	end
end

function ParticleEmitter.Emit(particleEmitter: ParticleEmitter): ()
	local emitCount = particleEmitter:GetAttribute("EmitCount") :: number?

	if emitCount then
		particleEmitter:Emit(emitCount)
	else
		warn(`Particle emitter {particleEmitter.Name} has no EmitCount attribute!`)
	end
end

function ParticleEmitter.Enable(particleEmitter: ParticleEmitter, time: number?): ()
	particleEmitter.Enabled = true

	if time then
		task.delay(time, function()
			particleEmitter.Enabled = false
		end)
	end
end

function ParticleEmitter.Toggle(particleEmitter: ParticleEmitter): ()
	particleEmitter.Enabled = not particleEmitter.Enabled
end

return ParticleEmitter
