local function scale_number_sequence(number_sequence: NumberSequence, scale: number): NumberSequence
	local new_keypoints = table.create(#number_sequence.Keypoints) :: { NumberSequenceKeypoint }

	for i, keypoint in number_sequence.Keypoints do
		local t, value, envelope = keypoint.Time, keypoint.Value, keypoint.Envelope

		local new_keypoint = NumberSequenceKeypoint.new(t, value * scale, envelope * scale)
		table.insert(new_keypoints, new_keypoint)
	end

	return NumberSequence.new(new_keypoints)
end

local function scale_number_range(number_range: NumberRange, scale: number): NumberRange
	return NumberRange.new(number_range.Min * scale, number_range.Max * scale)
end

local particle_emitter_utils = {}

function particle_emitter_utils.scale_size(emitter: ParticleEmitter, scale: number)
	emitter.Size = scale_number_sequence(emitter.Size, scale)
end

function particle_emitter_utils.scale_speed(emitter: ParticleEmitter, scale: number)
	emitter.Speed = scale_number_range(emitter.Speed, scale)
end

function particle_emitter_utils.activate(emitter: ParticleEmitter): ()
	if emitter:GetAttribute("EmitCount") then
		particle_emitter_utils.emit(emitter)
	else
		emitter.Enabled = true
	end
end

function particle_emitter_utils.emit(emitter: ParticleEmitter): ()
	local emit_count = emitter:GetAttribute("EmitCount") :: number?

	if emit_count then
		emitter:Emit(emit_count)
	else
		warn(`Particle emitter {emitter.Name} has no EmitCount attribute!`)
	end
end

function particle_emitter_utils.enable(emitter: ParticleEmitter, time: number?): ()
	emitter.Enabled = true

	if time then
		task.delay(time, function()
			emitter.Enabled = false
		end)
	end
end

function particle_emitter_utils.toggle(emitter: ParticleEmitter): ()
	emitter.Enabled = not emitter.Enabled
end

return particle_emitter_utils
