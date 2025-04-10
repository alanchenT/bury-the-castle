local MathUtilities = require("@Utilities/MathUtilities")

export type InterpolationFunction<T = any> = (a: T, b: T, alpha: number) -> T

export type Interpolator = {
	Fields: { [string]: true },
	Models: { [string]: true },
	Interpolate: InterpolationFunction,
}

local Interpolator = {}

Interpolator.angle = MathUtilities.LerpAngle
Interpolator.lerp = MathUtilities.Lerp

function Interpolator.cframe(a: CFrame, b: CFrame, alpha: number): CFrame
	return a:Lerp(b, alpha)
end

function Interpolator.constant(a: any, b: any, alpha: number): any
	return b
end

function Interpolator.build(
	interpolatedFields: { [string]: InterpolationFunction },
	modelFields: { [string]: true }?
): Interpolator
	local function interpolate(pastTable: any & {}, goalTable: any & {}, alpha: number): any
		if not goalTable then
			return pastTable
		elseif not pastTable then
			return goalTable
		end

		local interpolatedTable = {}

		for key, value in goalTable do
			local interpolationFunction = interpolatedFields[key]

			if interpolationFunction then
				interpolatedTable[key] = interpolationFunction(pastTable[key], goalTable[key], alpha)
			else
				interpolatedTable[key] = goalTable[key]
			end
		end

		-- This is dumb
		setmetatable(interpolatedTable, getmetatable(goalTable :: any))

		return interpolatedTable
	end

	local fields = {}
	for fieldName in interpolatedFields do
		fields[fieldName] = true
	end

	return {
		Fields = fields,
		Models = modelFields or {},
		Interpolate = interpolate,
	}
end

return Interpolator
