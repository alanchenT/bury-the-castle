local Fluid = require("@Packages/Fluid")
local create, derive = Fluid.create, Fluid.derive

type Source<T> = Fluid.Source<T>
type UsedAs<T> = Fluid.UsedAs<T>

type Properties = {
	Progress: Source<number>,
	BackgroundTransparency: UsedAs<number>,
	BackgroundColor3: UsedAs<Color3>?,
	Type: "VERTICAL" | "HORIZONTAL",
}

return function(properties: Properties)
	local getSize = derive(function()
		if properties.Type == "VERTICAL" then
			return UDim2.fromScale(1, properties.Progress())
		else
			return UDim2.fromScale(properties.Progress(), 1)
		end
	end)

	local getPosition = derive(function()
		if properties.Type == "VERTICAL" then
			return UDim2.fromScale(0, 1 - properties.Progress())
		else
			return UDim2.fromScale(0, 0)
		end
	end)

	return create("Frame")({
		Size = getSize,
		Position = getPosition,
		BackgroundColor3 = properties.BackgroundColor3,
		BackgroundTransparency = properties.BackgroundTransparency,
		BorderSizePixel = 0,
	})
end
