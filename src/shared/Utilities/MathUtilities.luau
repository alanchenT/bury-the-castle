--!native

local MathUtilities = {}

-- Bounded generics
function MathUtilities.Lerp(a: any, b: any, alpha: number): any
	return a + (b - a) * alpha
end

-- Bounded generics
function MathUtilities.SmoothLerp(a: any, b: any, alpha: number, deltaTime: number): any
	local fraction = 1.0 - math.pow(1.0 - alpha, deltaTime)

	if type(a) == "number" and type(b) == "number" then
		return ((1 - fraction) * a) + (b * fraction)
	elseif typeof(a) == "Vector3" then
		return a:Lerp(b, fraction)
	elseif typeof(a) == "CFrame" then
		return a:Lerp(b, fraction)
	end

	return b
end

function MathUtilities.NormalizeAngle(angle: number): number
	while angle < 0 do
		angle += 2 * math.pi
	end

	while angle >= 2 * math.pi do
		angle -= 2 * math.pi
	end

	return angle
end

function MathUtilities.LerpAngle(angle: number, goalAngle: number, alpha: number): number
	angle = MathUtilities.NormalizeAngle(angle)
	goalAngle = MathUtilities.NormalizeAngle(goalAngle)

	local difference = goalAngle - angle
	local lerpedAngle = angle

	if math.abs(difference) < math.pi then
		lerpedAngle += (difference * alpha)
	else
		local newDifference = (2 * math.pi) - math.abs(difference)

		if difference > 0 then
			newDifference *= -1
		end

		lerpedAngle *= (newDifference * alpha)
	end

	return lerpedAngle
end

function MathUtilities.WeightedAverage(...: number): number
	local args = { ... }

	local totalValue = 0
	local totalWeight = 0

	for i = 1, #args, 2 do
		local value, weight = args[i], args[i + 1]

		totalValue += value * weight
		totalWeight += weight
	end

	return totalValue / totalWeight
end

function MathUtilities.ScaleNumberSequence(numberSequence: NumberSequence, scale: number): NumberSequence
	local newKeypoints = table.create(#numberSequence.Keypoints) :: { NumberSequenceKeypoint }

	for i, keypoint in numberSequence.Keypoints do
		local t, value, envelope = keypoint.Time, keypoint.Value, keypoint.Envelope

		local newKeypoint = NumberSequenceKeypoint.new(t, value * scale, envelope * scale)
		table.insert(newKeypoints, newKeypoint)
	end

	return NumberSequence.new(newKeypoints)
end

function MathUtilities.ScaleNumberRange(numberRange: NumberRange, scale: number): NumberRange
	local newMin = numberRange.Min * scale
	local newMax = numberRange.Max * scale

	return NumberRange.new(newMin, newMax)
end

function MathUtilities.ClipVector(vector: Vector3, normal: Vector3): Vector3
	return vector - (normal * normal:Dot(vector))
end

function MathUtilities.ReflectVector(vector: Vector3, normal: Vector3): Vector3
	return vector - ((normal * normal:Dot(vector)) * 2)
end

function MathUtilities.HorizontalMagnitude(vector: Vector3): number
	return math.sqrt(vector.X * vector.X + vector.Z * vector.Z)
end

return MathUtilities
