--!nonstrict

local Styles = require("@UI/Styles")

local Fluid = require("@Packages/Fluid")
local usePx = require("@UI/usePx")

local create = Fluid.create
local derive = Fluid.derive
local effect = Fluid.effect
local source = Fluid.source
local indexes = Fluid.for_keys

type Source<T> = Fluid.Source<T>
type UsedAs<T> = Fluid.UsedAs<T>

return function(properties: {
	Options: { [string]: string },
	SetOptionSource: Source<string>,

	Header: UsedAs<string>,
	Position: UsedAs<UDim2>,
	Visible: Source<boolean>,
})
	local optionText = properties.Options

	local setOption = properties.SetOptionSource
	local availableOptions = source({})

	for optionName in optionText do
		if optionName == setOption() then
			continue
		end

		table.insert(availableOptions(), optionName)
	end
	table.sort(availableOptions())

	local currentOptionText = derive(function()
		return optionText[setOption()]
	end)

	local isDropdownActive = source(false)

	effect(function()
		if not properties.Visible() then
			isDropdownActive(false)
		end
	end)

	local function optionButton(properties: {
		Option: Source<string>,
		LayoutOrder: number,
	})
		local buttonBackgroundColor = source(Styles.Colors.CoolGray)
		local buttonTextColor = source(Styles.Colors.DarkGray2)

		local text = derive(function()
			return optionText[properties.Option()]
		end)

		return create("TextButton")({
			LayoutOrder = properties.LayoutOrder,

			AutomaticSize = Enum.AutomaticSize.Y,
			Size = usePx(UDim2.new(1, 0, 0, 20)),
			BackgroundColor3 = buttonBackgroundColor,

			FontFace = Styles.Fonts.NormalBold,
			Text = text,
			TextWrapped = true,
			TextSize = usePx(14),
			TextColor3 = buttonTextColor,
			TextXAlignment = Enum.TextXAlignment.Center,

			create("UICorner")({
				CornerRadius = usePx(UDim.new(0, 8)),
			}),

			MouseEnter = function()
				buttonBackgroundColor(Styles.Colors.DarkGray2)
				buttonTextColor(Styles.Colors.White)
			end,

			MouseLeave = function()
				buttonBackgroundColor(Styles.Colors.CoolGray)
				buttonTextColor(Styles.Colors.DarkGray2)
			end,

			Activated = function()
				local pastOption = setOption()
				local nextOption = properties.Option()

				setOption(nextOption)

				local optionsTable = availableOptions()
				local index = table.find(optionsTable, nextOption)

				if index then
					table.remove(optionsTable, index)
				end

				table.insert(optionsTable, pastOption)
				table.sort(optionsTable)

				availableOptions(optionsTable)
			end,
		})
	end

	local frameBackgroundColor = source(Styles.Colors.DarkGray2)
	local frameTextColor = source(Styles.Colors.White)

	return create("TextButton")({
		Name = "DropdownOptions",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = usePx(UDim2.fromOffset(150, 24)),
		Position = properties.Position,
		BackgroundColor3 = frameBackgroundColor,
		FontFace = Styles.Fonts.NormalBold,
		Text = currentOptionText,
		TextSize = usePx(18),
		TextColor3 = frameTextColor,

		MouseEnter = function()
			frameBackgroundColor(Styles.Colors.CoolGray)
			frameTextColor(Styles.Colors.DarkGray2)
		end,

		MouseLeave = function()
			frameBackgroundColor(Styles.Colors.DarkGray2)
			frameTextColor(Styles.Colors.White)
		end,

		Activated = function()
			isDropdownActive(not isDropdownActive())
		end,

		create("UICorner")({
			CornerRadius = usePx(UDim.new(0, 8)),
		}),

		create("UIStroke")({
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			Thickness = usePx(4),
			Color = Styles.Colors.DarkGray,
		}),

		-- Label on top of the dropdown
		create("TextLabel")({
			Size = usePx(UDim2.fromOffset(150, 24)),
			Position = usePx(UDim2.fromOffset(0, -28)),
			BackgroundTransparency = 1,

			FontFace = Styles.Fonts.NormalBold,
			Text = properties.Header,
			TextSize = usePx(16),
			TextColor3 = Styles.Colors.DarkGray,
			TextXAlignment = Enum.TextXAlignment.Left,
		}),

		-- Dropdown menu
		create("Frame")({
			AutomaticSize = Enum.AutomaticSize.Y,
			Size = UDim2.fromScale(1, 0),
			Position = UDim2.fromScale(0, 1.2),
			BackgroundTransparency = 1,
			ZIndex = 1000,
			Visible = isDropdownActive,

			create("UIListLayout")({
				HorizontalAlignment = Enum.HorizontalAlignment.Left,
				VerticalAlignment = Enum.VerticalAlignment.Top,
				FillDirection = Enum.FillDirection.Vertical,
				Padding = usePx(UDim.new(0, 2)),
			}),

			indexes(availableOptions, function(value: () -> string, index: number)
				return optionButton({
					Option = value,
					LayoutOrder = index,
				})
			end),
		}),
	})
end
