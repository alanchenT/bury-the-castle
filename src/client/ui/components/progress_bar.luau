local fluid = require("@pkg/fluid")
local create = fluid.create
local derive = fluid.derive

type Source<T> = fluid.Source<T>
type UsedAs<T> = fluid.UsedAs<T>
type PropertiesFor<T> = fluid.PropertiesFor<T>

export type Properties = {
	progress: () -> number,
	background_transparency: UsedAs<number>?,
	background_color3: UsedAs<Color3>?,
	type: "vertical" | "horizontal",
	background_properties: PropertiesFor<Frame>?,
	bar_properties: PropertiesFor<Frame>?,
}

local function progress_bar(properties: Properties)
	-- local getSize = derive(function()
	-- 	if properties.Type == "VERTICAL" then
	-- 		return UDim2.fromScale(1, properties.Progress())
	-- 	else
	-- 		return UDim2.fromScale(properties.Progress(), 1)
	-- 	end
	-- end)

	local get_position = derive(function()
		if properties.type == "vertical" then
			return UDim2.fromScale(0, properties.progress())
		else
			return UDim2.fromScale(properties.progress() - 1, 0)
		end
	end)

	local get_fill_position = derive(function()
		if properties.type == "vertical" then
			return UDim2.fromScale(0, -properties.progress())
		else
			return UDim2.fromScale(1 - properties.progress(), 0)
		end
	end)

	return create("Frame")({
		Size = UDim2.fromScale(1, 1),
		Position = get_position,
		BackgroundTransparency = 1,
		ClipsDescendants = true,

		properties.background_properties,

		create("Frame")({
			Size = UDim2.fromScale(1, 1),
			Position = get_fill_position,
			BorderSizePixel = 0,
			BackgroundColor3 = properties.background_color3,
			BackgroundTransparency = properties.background_transparency,

			properties.bar_properties,
		}),
	})
end

return progress_bar
