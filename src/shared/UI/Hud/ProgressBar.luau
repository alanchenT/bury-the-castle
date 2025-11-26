local Fluid = require("@Packages/Fluid")
local create, derive = Fluid.create, Fluid.derive

type Source<T> = Fluid.Source<T>
type UsedAs<T> = Fluid.UsedAs<T>
type PropertiesFor<T> = Fluid.PropertiesFor<T>

type Properties = {
	Progress: Source<number>,
	BackgroundTransparency: UsedAs<number>?,
	BackgroundColor3: UsedAs<Color3>?,
	Type: "VERTICAL" | "HORIZONTAL",
	BackgroundProperties: PropertiesFor<Frame>?,
	BarProperties: PropertiesFor<Frame>?,
}

return function(properties: Properties)
	-- local getSize = derive(function()
	-- 	if properties.Type == "VERTICAL" then
	-- 		return UDim2.fromScale(1, properties.Progress())
	-- 	else
	-- 		return UDim2.fromScale(properties.Progress(), 1)
	-- 	end
	-- end)

	local getPosition = derive(function()
		if properties.Type == "VERTICAL" then
			return UDim2.fromScale(0, properties.Progress())
		else
			return UDim2.fromScale(properties.Progress() - 1, 0)
		end
	end)

	local getFillPosition = derive(function()
		if properties.Type == "VERTICAL" then
			return UDim2.fromScale(0, -properties.Progress())
		else
			return UDim2.fromScale(1 - properties.Progress(), 0)
		end
	end)

	return create("Frame")({
		Size = UDim2.fromScale(1, 1),
		Position = getPosition,
		BackgroundTransparency = 1,
		ClipsDescendants = true,

		properties.BackgroundProperties,

		create("Frame")({
			Size = UDim2.fromScale(1, 1),
			Position = getFillPosition,
			BorderSizePixel = 0,
			BackgroundColor3 = properties.BackgroundColor3,
			BackgroundTransparency = properties.BackgroundTransparency,

			properties.BarProperties,
		}),
	})
end
