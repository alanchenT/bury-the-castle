--!nonstrict

local AssetManager = require("@Shared/Assets/AssetManager")
local Update = require("@UI/Update")
local Styles = require("@UI/Styles")
local Items = require("@UI/Definitions/Items")
local ItemQualities = require("@UI/Definitions/ItemQualities")
local ItemAttributes = require("@UI/Definitions/ItemAttributes")
local ItemSchema = require("@Shared/Items/ItemSchema")

local Vide = require("@Packages/vide")
local usePx = require("@Packages/usePx")

local itemStatistics = require("./ItemStatistics")
local backButton = require("./BackButton")

local create = Vide.create
local derive = Vide.derive
local effect = Vide.effect
local source = Vide.source
local values = Vide.values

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
	[4] = {
		Item = "SingularityBomb",
		Quality = "Stock",
	},
	[5] = {
		Item = "ClusterBomb",
		Quality = "Stock",
	},
	[6] = {
		Item = "FragBomb",
		Quality = "Stock",
	},
	[7] = {
		Item = "BouncyBomb",
		Quality = "Stock",
	},
	[8] = {
		Item = "MiniBomb",
		Quality = "Stock",
	},
	[9] = {
		Item = "FloatingBomb",
		Quality = "Stock",
	},
	[10] = {
		Item = "MagneticBomb",
		Quality = "Strange",
	},
}
local ownedItems = source(itemsTable)

local hoveredOverItem = source(0)
local selectedItem = source(0)

local function getItemEntry(id: number)
	if id == 0 or itemsTable[id] == nil then
		return nil
	end

	return itemsTable[id]
end

local function getItemQualityColor(quality: string)
	return ItemQualities.Colors[quality or "Stock"]
end

local function classTab() end

local function itemSlot(properties: {
	Item: Source<number>,
	Visible: Source<boolean>,
})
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
			selectedItem(0)
			return
		end

		if isHovering() or selectedItem() == properties.Item() then
			strokeThickness(8)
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

	return create("ImageButton")({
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
			hoveredOverItem(0)
		end,

		MouseButton1Click = function()
			if selectedItem() == properties.Item() then
				selectedItem(0)
			else
				selectedItem(properties.Item())
			end
		end,
	})
end

local function itemGrid(properties: {
	Visible: Source<boolean>,
})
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

	local isItemStatisticsVisible = derive(function()
		return hoveredOverItem() > 0 or selectedItem() > 0
	end)

	local itemToShow = derive(function()
		local hovered = hoveredOverItem()
		local selected = selectedItem()

		local entry = getItemEntry(if hovered > 0 then hovered else selected)
		return entry
	end)

	return create("Frame")({
		Name = "Backpack",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = usePx(UDim2.fromOffset(1000, 750)),
		Position = UDim2.fromScale(0.5, 0.5),
		Visible = isVisible,
		BackgroundColor3 = Styles.Colors.Gray,

		create("UICorner")({
			CornerRadius = usePx(UDim.new(0, 35)),
		}),

		create("UIStroke")({
			Thickness = usePx(10),
			Color = Styles.Colors.DarkGray,
		}),

		itemGrid({
			Visible = isVisible,
		}),

		itemStatistics({
			Item = itemToShow,
			Visible = isItemStatisticsVisible,
			Size = usePx(UDim2.fromOffset(450, 750)),
			Position = UDim2.fromScale(1.25, 0.5),
		}),
	})
end
