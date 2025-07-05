--!nonstrict

local Styles = require("@UI/Styles")

local Vide = require("@Packages/vide")

local create = Vide.create
local source = Vide.source
local indexes = Vide.indexes
local read = Vide.read

type Source<T> = Vide.Source<T>
type Derivable<T> = Vide.Derivable<T>

return function(
	properties: {
		Size: Derivable<UDim2>,
		Position: Derivable<UDim2>,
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
