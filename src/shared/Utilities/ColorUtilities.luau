local hues = {
	RED = 0 / 360,
	YELLOW = 60 / 360,
	GREEN = 120 / 360,
	CYAN = 180 / 360,
	BLUE = 240 / 360,
	PURPLE = 300 / 360,
}

local function shiftHue(color: Color3, shift: number)
	local hue, saturation, value = color:ToHSV()

	hue += shift
	if hue > 1 then
		hue -= 1
	end

	return Color3.fromHSV(hue, saturation, value)
end

local ColorUtilities = {
	Hues = hues,
}

function ColorUtilities.ShiftHue(color: Color3 | ColorSequence, shift: number): Color3 | ColorSequence
	if typeof(color) == "ColorSequence" then
		local newKeypoints = {}
		for i, keypoint in color.Keypoints do
			table.insert(newKeypoints, ColorSequenceKeypoint.new(keypoint.Time, shiftHue(keypoint.Value, shift)))
		end

		return ColorSequence.new(newKeypoints)
	end

	return shiftHue(color, shift)
end

return ColorUtilities
