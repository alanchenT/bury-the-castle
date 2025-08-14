--!nonstrict

local AssetManager = require("@Shared/Assets/AssetManager")
local Styles = require("@UI/Styles")
local Classes = require("@UI/Definitions/Classes")

local Fluid = require("@Packages/Fluid")
local usePx = require("@UI/usePx")
local backButton = require("./BackButton")

local create = Fluid.create
local effect = Fluid.effect
local source = Fluid.source
local spring = Fluid.spring

type Source<T> = Fluid.Source<T>
type UsedAs<T> = Fluid.UsedAs<T>
type ClassDefinition = Classes.ClassDefinition

local function classButton(properties: {
	Source: Source<string>,
	ClassName: string,
	Definition: ClassDefinition,
	CanDeselect: boolean?,
})
	local function isSelected()
		return properties.Source() == properties.ClassName
	end

	local strokeThickness = source(4)

	local scale, scaleControl = spring(function()
		return 1
	end, 8, 0.5)

	effect(function()
		if isSelected() then
			strokeThickness(6)
			scaleControl({
				impulse = 3,
			})
		else
			strokeThickness(4)
			scaleControl({
				position = 1,
				velocity = 0,
			})
		end
	end)

	return create("ImageButton")({
		Name = properties.Definition.DisplayName,
		AnchorPoint = Vector2.new(0.5, 0.5),

		Size = usePx(UDim2.fromOffset(50, 50)),
		Image = properties.Definition.ClassIcon,
		ScaleType = Enum.ScaleType.Fit,
		LayoutOrder = properties.Definition.Order,
		BackgroundColor3 = Styles.Colors.LightGray,

		create("UICorner")({
			CornerRadius = usePx(UDim.new(0, 15)),
		}),

		create("UIScale")({
			Scale = scale,
		}),

		create("UIStroke")({
			Thickness = usePx(strokeThickness),
			Color = Styles.Colors.DarkGray2,
		}),

		MouseButton1Click = function()
			if not isSelected() then
				properties.Source(properties.ClassName)
			elseif properties.CanDeselect then
				properties.Source("")
			end
		end,
	})
end

return function(properties: {
	Source: Source<string>,
	Direction: "Horizontal" | "Vertical",
	Size: UsedAs<UDim2>,
	Position: UsedAs<UDim2>?,
	CanDeselect: boolean?,
})
	local classButtons = {}
	for className, classDefinition in Classes do
		table.insert(
			classButtons,
			classButton({
				Source = properties.Source,
				ClassName = className,
				Definition = classDefinition,
				CanDeselect = properties.CanDeselect,
			})
		)
	end

	return create("Frame")({
		Name = "ClassTab",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = properties.Size,
		Position = properties.Position,
		BackgroundTransparency = 1,

		create("UIListLayout")({
			HorizontalAlignment = Enum.HorizontalAlignment.Center,
			VerticalAlignment = Enum.VerticalAlignment.Center,
			FillDirection = Enum.FillDirection.Horizontal,
			SortOrder = Enum.SortOrder.LayoutOrder,
			Padding = usePx(UDim.new(0, 15)),
		}),

		classButtons,
	})
end
