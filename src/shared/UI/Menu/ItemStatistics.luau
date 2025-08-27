local Types = require("@Types")
local Styles = require("@UI/Styles")
local Items = require("@UI/Definitions/Items")
local ItemQualities = require("@UI/Definitions/ItemQualities")
local ItemAttributes = require("@UI/Definitions/ItemAttributes")
local ItemSchema = require("@Shared/Items/ItemSchema")

local Fluid = require("@Packages/Fluid")
local usePx = require("@UI/usePx")

local create = Fluid.create
local derive = Fluid.derive
local effect = Fluid.effect
local source = Fluid.source
local indexes = Fluid.for_keys
local show = Fluid.show

type Source<T> = Fluid.Source<T>
type UsedAs<T> = Fluid.UsedAs<T>
type ItemEntry = Types.ItemEntry

type ItemAttributeEntry = {
	Name: string,
	Value: any,
}

local function itemAttributeRow(properties: {
	Size: UsedAs<UDim2>,
	AttributeEntry: Source<ItemAttributeEntry>,
	LayoutOrder: UsedAs<number>,
})
	local name = source("")
	local value = source("")
	local imageId = source("")

	effect(function()
		local entry = properties.AttributeEntry()

		name(entry.Name)
		value(entry.Value)

		local attributeDefinition = ItemAttributes[entry.Name]
		if attributeDefinition and attributeDefinition.Icon then
			imageId(attributeDefinition.Icon)
		else
			imageId("")
		end
	end)

	return create("Frame")({
		AutomaticSize = Enum.AutomaticSize.Y,
		Size = properties.Size,
		BackgroundColor3 = Styles.Colors.DarkGray2,
		LayoutOrder = properties.LayoutOrder,

		create("UICorner")({
			CornerRadius = usePx(UDim.new(0, 15)),
		}),

		create("UIPadding")({
			PaddingLeft = usePx(UDim.new(0, 10)),
			PaddingRight = usePx(UDim.new(0, 10)),
			PaddingTop = usePx(UDim.new(0, 8)),
			PaddingBottom = usePx(UDim.new(0, 8)),
		}),

		create("UIListLayout")({
			HorizontalAlignment = Enum.HorizontalAlignment.Left,
			VerticalAlignment = Enum.VerticalAlignment.Top,
			FillDirection = Enum.FillDirection.Horizontal,
			SortOrder = Enum.SortOrder.LayoutOrder,
			Padding = usePx(UDim.new(0, 5)),
		}),

		show(function()
			return imageId() ~= ""
		end, function()
			return create("ImageLabel")({
				LayoutOrder = 1,
				Size = usePx(UDim2.fromOffset(40, 40)),
				Position = UDim2.fromScale(0, 0),
				BackgroundTransparency = 1,
				Image = imageId,
				ScaleType = Enum.ScaleType.Fit,
			})
		end),

		create("Frame")({
			LayoutOrder = 2,
			AutomaticSize = Enum.AutomaticSize.XY,
			Size = UDim2.fromScale(0, 0),
			BackgroundTransparency = 1,

			create("UIListLayout")({
				HorizontalAlignment = Enum.HorizontalAlignment.Left,
				VerticalAlignment = Enum.VerticalAlignment.Top,
				FillDirection = Enum.FillDirection.Vertical,
				SortOrder = Enum.SortOrder.LayoutOrder,
				Padding = usePx(UDim.new(0, 3)),
			}),

			-- Attribute name
			create("TextLabel")({
				LayoutOrder = 1,
				AutomaticSize = Enum.AutomaticSize.XY,
				Size = UDim2.fromScale(0, 0),
				BackgroundTransparency = 1,

				FontFace = Styles.Fonts.NormalBold,
				Text = name,
				TextWrapped = true,
				TextSize = usePx(16),
				TextColor3 = Styles.Colors.LightGray,
				TextXAlignment = Enum.TextXAlignment.Left,
			}),

			-- Attribute value
			create("TextLabel")({
				LayoutOrder = 2,
				AutomaticSize = Enum.AutomaticSize.XY,
				Size = UDim2.fromScale(0, 0),
				BackgroundTransparency = 1,

				FontFace = Styles.Fonts.NormalBold,
				Text = value,
				TextWrapped = true,
				TextSize = usePx(20),
				TextColor3 = Styles.Colors.White,
				TextXAlignment = Enum.TextXAlignment.Left,

				create("UIStroke")({
					Thickness = usePx(4),
					Color = Styles.Colors.Black,
				}),
			}),
		}),
	})
end

return function(properties: {
	Item: Source<ItemEntry?>,
	Size: () -> UDim2,
	Position: UDim2,
})
	local itemName = source("")
	local flavorText = source("")
	local description = source("")
	local qualityColor = source(Color3.new(1, 1, 1))

	local attributes = source({})
	local padding = usePx(UDim.new(0, 20))

	local isVisible = derive(function()
		return properties.Item() ~= nil
	end)

	effect(function()
		local entry = properties.Item()
		if not entry then
			return
		end

		local name = entry.Item
		local quality = entry.Quality or "Stock"
		local baseProperties = Items[name]

		itemName(baseProperties.DisplayName)
		flavorText(baseProperties.FlavorText or "")
		description(baseProperties.Description)
		qualityColor(ItemQualities.GetQualityColor(quality))

		attributes(baseProperties.Attributes)
	end)

	return create("Frame")({
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = properties.Size,
		Position = properties.Position,
		Visible = isVisible,
		BackgroundColor3 = Styles.Colors.Gray,

		create("UICorner")({
			CornerRadius = usePx(UDim.new(0, 35)),
		}),

		create("UIStroke")({
			Thickness = usePx(10),
			Color = Styles.Colors.DarkGray,
		}),

		create("UIPadding")({
			PaddingTop = padding,
			PaddingLeft = padding,
			PaddingRight = padding,
		}),

		create("UIListLayout")({
			HorizontalAlignment = Enum.HorizontalAlignment.Center,
			VerticalAlignment = Enum.VerticalAlignment.Top,
			FillDirection = Enum.FillDirection.Vertical,
			SortOrder = Enum.SortOrder.LayoutOrder,
			Padding = usePx(UDim.new(0, 10)),
		}),

		-- Item name
		create("TextLabel")({
			AutomaticSize = Enum.AutomaticSize.Y,
			Size = UDim2.new(1, 0, 0, 0),

			BackgroundTransparency = 1,

			FontFace = Styles.Fonts.NormalBold,
			Text = itemName,
			TextSize = usePx(32),
			TextColor3 = qualityColor,
			TextXAlignment = Enum.TextXAlignment.Left,

			create("UIStroke")({
				Thickness = usePx(4),
				Color = Styles.Colors.Black,
			}),
		}),

		-- Description
		create("TextLabel")({
			AutomaticSize = Enum.AutomaticSize.Y,
			Size = UDim2.new(1, 0, 0, 0),
			BackgroundTransparency = 1,

			FontFace = Styles.Fonts.NormalBold,
			Text = description,
			RichText = true,
			TextSize = usePx(18),
			TextWrapped = true,
			TextColor3 = Styles.Colors.White,
			TextXAlignment = Enum.TextXAlignment.Left,

			create("UIStroke")({
				Thickness = usePx(1),
				Color = Styles.Colors.Black,
			}),
		}),

		-- Splash text
		create("TextLabel")({
			AutomaticSize = Enum.AutomaticSize.Y,
			Size = UDim2.new(1, 0, 0, 0),
			BackgroundTransparency = 1,

			FontFace = Styles.Fonts.NormalItalic,
			Text = flavorText,
			RichText = true,
			TextSize = usePx(18),
			TextWrapped = true,
			TextColor3 = Styles.Colors.White,
			TextXAlignment = Enum.TextXAlignment.Left,
		}),

		-- Attributes
		create("Frame")({
			AutomaticSize = Enum.AutomaticSize.Y,
			Size = UDim2.new(1, 0, 0, 0),
			BackgroundTransparency = 1,

			create("UIPadding")({
				PaddingTop = usePx(UDim.new(0, 10)),
			}),

			create("UIListLayout")({
				HorizontalAlignment = Enum.HorizontalAlignment.Left,
				VerticalAlignment = Enum.VerticalAlignment.Top,
				FillDirection = Enum.FillDirection.Horizontal,
				VerticalFlex = Enum.UIFlexAlignment.Fill,
				SortOrder = Enum.SortOrder.LayoutOrder,
				Wraps = true,
				Padding = usePx(UDim.new(0, 5)),
			}),

			indexes(attributes, function(entry: Source<ItemAttributeEntry>, index: number)
				return itemAttributeRow({
					Size = UDim2.new(0.48, 0, 0, 0),
					AttributeEntry = entry,
					LayoutOrder = index,
				})
			end),
		}),
	})
end
