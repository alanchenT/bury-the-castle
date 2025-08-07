--!nonstrict

local Styles = require("@UI/Styles")

local Fluid = require("@Packages/Fluid")

local create = Fluid.create
local source = Fluid.source
local indexes = Fluid.for_keys
local read = Fluid.read

type Source<T> = Fluid.Source<T>
type UsedAs<T> = Fluid.UsedAs<T>

return function(
	properties: {
		Size: UsedAs<UDim2>,
		Position: UsedAs<UDim2>,
		Options: { [string]: { [any]: any } }, -- Option name to button style
		SetOption: Source<string>,
		DefaultOption: string?,
	}
)
	local dropdownOptions = source({})

	for optionName in properties.Options do
		if properties.DefaultOption and optionName == properties.DefaultOption then
			continue
		end

		table.insert(dropdownOptions(), optionName)
	end

	return create("Frame")({
		Size = properties.Size,
		Position = properties.Position,

		create("TextButton")({
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			Text = "",

			Activated = function() end,
		}),

		create("Frame")({
			AutomaticSize = Enum.AutomaticSize.Y,
			Size = UDim2.fromScale(1, 0),
			BackgroundTransparency = 1,

			create("UIListLayout")({
				HorizontalAlignment = Enum.HorizontalAlignment.Left,
				VerticalAlignment = Enum.VerticalAlignment.Top,
				FillDirection = Enum.FillDirection.Vertical,
				Padding = usePx(UDim.new(0, 0)),
			}),

			indexes(options, function() end),
		}),
	})
end
