--!nonstrict

local AssetManager = require("@Shared/Assets/AssetManager")
local Styles = require("@UI/Styles")
local Classes = require("@UI/Definitions/Classes")

local Vide = require("@Packages/vide")
local usePx = require("@Packages/usePx")
local backButton = require("./BackButton")

local create = Vide.create
local derive = Vide.derive
local effect = Vide.effect
local source = Vide.source

type Source<T> = Vide.Source<T>
type ClassDefinition = Classes.ClassDefinition

local function classButton(properties: {
	Source: Source<string>,
	ClassName: string,
	Definition: ClassDefinition,
})
	local function isSelected()
		return properties.Source() == properties.ClassName
	end

	local strokeThickness = source(5)

	effect(function()
		if isSelected() then
			strokeThickness(10)
		else
			strokeThickness(5)
		end
	end)

	return create("ImageButton")({
		Name = properties.Definition.DisplayName,
		Size = usePx(UDim2.fromOffset(75, 75)),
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

		MouseButton1Click = function()
			if not isSelected() then
				properties.Source(properties.ClassName)
			end
		end,
	})
end

return function(properties: {
	Source: Source<string>,
	Direction: "Horizontal" | "Vertical",
	Size: () -> UDim2,
	Position: UDim2,
})
	local classButtons = {}
	for className, classDefinition in Classes do
		table.insert(
			classButtons,
			classButton({
				Source = properties.Source,
				ClassName = className,
				Definition = classDefinition,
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
			VerticalAlignment = Enum.VerticalAlignment.Top,
			FillDirection = Enum.FillDirection.Horizontal,
			Wraps = true,
			Padding = usePx(UDim.new(0, 15)),
		}),

		classButtons,
	})
end
