--!nonstrict

local AssetManager = require("@Shared/Assets/AssetManager")
local Styles = require("@UI/Styles")
local Classes = require("@UI/Definitions/Classes")
local Components = require("@UI/Components")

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
	SelectedSource: Source<string>,
	SetSource: Source<string>,
	ClassName: string,
	Definition: ClassDefinition,
	CanDeselect: boolean?,
})
	local function isSelected()
		return properties.SelectedSource() == properties.ClassName
	end

	local strokeThickness = source(4)

	effect(function()
		if isSelected() then
			strokeThickness(6)
		else
			strokeThickness(4)
		end
	end)

	return Components.Button({
		Type = "ImageButton",
		ScaleSpringDamping = 0.4,
		ScaleSpringSpeed = 12,
		PressVelocity = -5,
		IsSelected = isSelected,

		Properties = {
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

			create("UIStroke")({
				Thickness = usePx(strokeThickness),
				Color = Styles.Colors.DarkGray2,
			}),

			Activated = function()
				if not isSelected() then
					properties.SetSource(properties.ClassName)
				elseif properties.CanDeselect then
					properties.SetSource("None")
				end
			end,
		},
	})
end

return function(properties: {
	SelectedSource: Source<string>,
	SetSource: Source<string>?,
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
				SelectedSource = properties.SelectedSource,
				SetSource = properties.SetSource or properties.SelectedSource,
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
