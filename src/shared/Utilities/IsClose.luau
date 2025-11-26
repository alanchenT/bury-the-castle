--!native

local FP_EPSILON = 1e-4
local CFRAME_EPSILON = 1e-3

local function areVectorsClose(a: Vector3, b: Vector3): boolean
	local difference = a - b
	return math.abs(difference.X) < FP_EPSILON
		or math.abs(difference.Y) < FP_EPSILON
		or math.abs(difference.Z) < FP_EPSILON
end

-- True if the data are close enough
local function isClose(a: any, b: any): boolean
	if type(a) == "number" then
		return math.abs(a - b) < FP_EPSILON
	elseif typeof(a) == "Vector3" then
		return areVectorsClose(a, b)
	elseif typeof(a) == "CFrame" then
		return a:FuzzyEq(b, CFRAME_EPSILON)
	end

	return a == b
end

return isClose
