--!nonstrict

local AssetManager = require("@Shared/Assets/AssetManager")
local Update = require("@UI/Update")
local Styles = require("@UI/Styles")
local Items = require("@UI/Definitions/Items")
local ItemQualities = require("@UI/Definitions/ItemQualities")
local ItemSchema = require("@Shared/Items/ItemSchema")

local Vide = require("@Packages/vide")
local usePx = require("@Packages/usePx")
local backButton = require("./BackButton")

local create = Vide.create
local derive = Vide.derive
local effect = Vide.effect
local source = Vide.source

type Source<T> = Vide.Source<T>

local UNKNOWN_BACKPACK_ICON = AssetManager.GetImageId("backpack_item_icons/unknown")

local itemsTable = {
	[1] = {
		Item = "Bomb",
		Quality = "Stock",
	},
	[2] = {
		Item = "StickyBomb",
		Quality = "Strange",
	},
	[3] = {
		Item = "SquareBomb",
		Quality = "Stock",
	},
}
local ownedItems = source(itemsTable)

local hoveredOverItem = source(-1)

local function getHoveredItem()
	local id = hoveredOverItem()
	if id == -1 or itemsTable[id] == nil then
		return nil
	end

	return itemsTable[id]
end

local function getHoveredItemBaseProperty(propertyName: string)
	local entry = getHoveredItem()
	if not entry then
		return nil
	end

	local itemName = entry.Item
	return Items[itemName][propertyName]
end

local function getItemQualityColor(quality: string)
	return ItemQualities.Colors[quality or "Stock"]
end

local function classTab() end

local function itemStatistics()
	local isVisible = derive(function()
		return hoveredOverItem() ~= -1
	end)

	local itemName = derive(function()
		return getHoveredItemBaseProperty("DisplayName") or ""
	end)

	local splashText = derive(function()
		return getHoveredItemBaseProperty("SplashText") or ""
	end)

	local description = derive(function()
		return getHoveredItemBaseProperty("Description") or ""
	end)

	local qualityColor = derive(function()
		return getHoveredItemBaseProperty("Description") or ""
	end)

	return create("Frame")({
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = usePx(UDim2.fromOffset(450, 750)),
		Position = UDim2.fromScale(1.25, 0.5),

		create("UICorner")({
			CornerRadius = usePx(UDim.new(0, 35)),
		}),

		create("UIStroke")({
			Thickness = usePx(10),
			Color = Styles.Colors.DarkGray,
		}),

		create("UIPadding")({
			PaddingLeft = usePx(UDim.new(0, 20)),
			PaddingRight = usePx(UDim.new(0, 20)),
		}),

		Visible = isVisible,
		BackgroundColor3 = Styles.Colors.Gray,

		create("UIListLayout")({
			HorizontalAlignment = Enum.HorizontalAlignment.Center,
			VerticalAlignment = Enum.VerticalAlignment.Top,
			FillDirection = Enum.FillDirection.Vertical,
			Padding = usePx(UDim.new(0, 10)),
		}),

		-- Item name
		create("TextLabel")({
			Size = usePx(UDim2.fromOffset(400, 80)),

			BackgroundTransparency = 1,

			FontFace = Styles.Fonts.NormalBold,
			Text = itemName,
			TextSize = usePx(36),
			TextColor3 = Styles.Colors.White,
			TextXAlignment = Enum.TextXAlignment.Left,

			create("UIStroke")({
				Thickness = usePx(4),
				Color = Styles.Colors.Black,
			}),
		}),

		-- Splash text
		create("TextLabel")({
			AutomaticSize = Enum.AutomaticSize.Y,
			Size = usePx(UDim2.fromOffset(400, 0)),
			BackgroundTransparency = 1,

			FontFace = Styles.Fonts.NormalItalic,
			Text = splashText,
			TextSize = usePx(24),
			TextWrapped = true,
			TextColor3 = Styles.Colors.White,
			TextXAlignment = Enum.TextXAlignment.Left,
		}),

		-- Description
		create("TextLabel")({
			AutomaticSize = Enum.AutomaticSize.Y,
			Size = usePx(UDim2.fromOffset(400, 0)),
			BackgroundTransparency = 1,

			FontFace = Styles.Fonts.NormalBold,
			Text = description,
			TextSize = usePx(24),
			TextWrapped = true,
			TextColor3 = Styles.Colors.White,
			TextXAlignment = Enum.TextXAlignment.Left,

			create("UIStroke")({
				Thickness = usePx(1),
				Color = Styles.Colors.Black,
			}),
		}),
	})
end

local function itemSlot(properties: { Item: Source<number>, Visible: Source<boolean> })
	local strokeColor = derive(function()
		local itemId = properties.Item()
		local entry = itemsTable[itemId]

		if entry then
			return getItemQualityColor(entry.Quality) or Styles.Colors.DarkGray2
		end

		return Styles.Colors.DarkGray2
	end)

	local isHovering = source(false)
	local strokeThickness = source(4)

	effect(function()
		if not properties.Visible() then
			isHovering(false)
			return
		end

		if isHovering() then
			strokeThickness(6)
			return
		end

		strokeThickness(4)
	end)

	local imageId = derive(function()
		local itemId = properties.Item()

		local entry = itemsTable[itemId]
		if not entry then
			return ""
		end

		local itemName = entry.Item
		local definition = Items[itemName]

		if not definition then
			return ""
		end

		if definition.BackpackIcon and string.len(definition.BackpackIcon) > 0 then
			return definition.BackpackIcon
		end

		return UNKNOWN_BACKPACK_ICON
	end)

	return create("ImageLabel")({
		AnchorPoint = Vector2.new(0.5, 0.5),

		Image = imageId,
		ScaleType = Enum.ScaleType.Fit,

		create("UICorner")({
			CornerRadius = usePx(UDim.new(0, 10)),
		}),

		create("UIStroke")({
			Thickness = usePx(strokeThickness),
			Color = strokeColor,
		}),

		BackgroundColor3 = Styles.Colors.DarkGray,

		MouseEnter = function()
			isHovering(true)
			hoveredOverItem(properties.Item())
		end,

		MouseLeave = function()
			isHovering(false)
			hoveredOverItem(-1)
		end,
	})
end

local function itemGrid(properties: { Visible: Source<boolean> })
	local things = {}
	for i = 1, 50 do
		table.insert(
			things,
			itemSlot({
				Visible = properties.Visible,
				Item = source(if itemsTable[i] then i else -1),
			})
		)
	end

	return create("Frame")({
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromScale(0.95, 0.9),
		Position = UDim2.fromScale(0.5, 0.5),

		BackgroundTransparency = 1,

		create("UIGridLayout")({
			StartCorner = Enum.StartCorner.TopLeft,
			FillDirection = Enum.FillDirection.Horizontal,
			HorizontalAlignment = Enum.HorizontalAlignment.Center,
			FillDirectionMaxCells = 10,
			CellPadding = usePx(UDim2.fromOffset(15, 15)),
			CellSize = usePx(UDim2.fromOffset(75, 75)),
		}),

		things,
	})
end

return function()
	local isVisible = derive(function()
		return Update.GetCurrentLayer() == "Backpack"
	end)

	return create("Frame")({
		Name = "Backpack",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = usePx(UDim2.fromOffset(1000, 750)),
		Position = UDim2.fromScale(0.5, 0.5),

		create("UICorner")({
			CornerRadius = usePx(UDim.new(0, 35)),
		}),

		create("UIStroke")({
			Thickness = usePx(10),
			Color = Styles.Colors.DarkGray,
		}),

		Visible = isVisible,

		BackgroundColor3 = Styles.Colors.Gray,

		itemGrid({
			Visible = isVisible,
		}),

		itemStatistics(),
	})
end
