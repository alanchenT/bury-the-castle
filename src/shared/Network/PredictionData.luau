local isClose = require("@Utilities/IsClose")

--[[ 
    Used for declaring which properties of an entity should be checked to determine whether a misprediction occured
    True indicates misprediction
]]
export type PredictionData<T> = {
	Compare: (value: T, compareWith: T, epsilon: number?) -> boolean,
	Epsilon: number?,
	Fields: { [string]: PredictionData<any> }?,
}

local VECTOR_EPSILON: number = 0.05

local GENERIC_PREDICTION_DATA: PredictionData<unknown> = {
	Compare = function(value: unknown, compareWith: unknown): boolean
		if typeof(value) ~= typeof(compareWith) then
			return true
		end

		return value ~= compareWith
	end,
}

local function compareNumbers(number1: number, number2: number, epsilon: number?): boolean
	return math.abs(number1 - number2) > (epsilon or VECTOR_EPSILON)
end

local function compareVectors(vector1: Vector3, vector2: Vector3, epsilon: number?): boolean
	local delta = vector2 - vector1

	local maxDifference = if epsilon then epsilon * epsilon else VECTOR_EPSILON * VECTOR_EPSILON

	return (delta.X * delta.X) + (delta.Y * delta.Y) + (delta.Z * delta.Z) > maxDifference * maxDifference
end

-- Use FuzzyEq
local function compareCFrames(cFrame1: CFrame, cFrame2: CFrame, epsilon: number?): boolean
	return cFrame1:FuzzyEq(cFrame2, epsilon)
end

local PredictionData = {}

function PredictionData.table(predictedProperties: { [string]: PredictionData<any> }): PredictionData<any>
	return {
		Compare = function(t1: any, t2: any): boolean
			for key, predictionData in predictedProperties do
				local value1, value2 = t1[key], t2[key]
				if not value1 or not value2 then
					return true
				end

				local epsilon = predictionData.Epsilon

				if predictionData.Compare(value1, value2, epsilon) then
					return true
				end
			end

			return false
		end,

		Fields = predictedProperties,
	}
end

function PredictionData.number(epsilon: number?): PredictionData<number>
	return {
		Compare = compareNumbers,
		Epsilon = epsilon or 0,
	}
end

function PredictionData.vector3(epsilon: number?): PredictionData<Vector3>
	return {
		Compare = compareVectors,
		Epsilon = epsilon or VECTOR_EPSILON,
	}
end

function PredictionData.cFrame(epsilon: number?): PredictionData<CFrame>
	return {
		Compare = compareCFrames,
		Epsilon = epsilon or VECTOR_EPSILON,
	}
end

function PredictionData.any<T>(comparator: ((a: T, b: T) -> boolean)?): PredictionData<T>
	if not comparator then
		return GENERIC_PREDICTION_DATA
	end

	return {
		Compare = comparator,
	} :: PredictionData<T>
end

return PredictionData
