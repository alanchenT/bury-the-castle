--!nonstrict

local Types = require("@Types")
local AssetManager = require("@Shared/Assets/AssetManager")
local Update = require("@UI/Update")
local Styles = require("@UI/Styles")
local PlayerData = require("@Client/PlayerData")

local Vide = require("@Packages/vide")
local usePx = require("@Packages/usePx")

local itemStatistics = require("./ItemStatistics")
local itemSlot = require("./ItemSlot")
local backButton = require("./BackButton")

local create = Vide.create
local derive = Vide.derive
local effect = Vide.effect
local source = Vide.source
local values = Vide.values

type Source<T> = Vide.Source<T>
type ItemEntry = Types.ItemEntry

local itemsTable = PlayerData.Data.Items
local ownedItems = source(itemsTable)

local hoveredOverItem = source(nil) :: Source<ItemEntry?>
local selectedItem = source(nil) :: Source<ItemEntry?>
local itemFilter = source({})

local function itemGrid(properties: {
	Visible: Source<boolean>,
})
	local things = {}
	for i = 1, 50 do
		table.insert(
			things,
			itemSlot({
				Visible = properties.Visible,
				Item = source(itemsTable[i]),
				HoverSource = hoveredOverItem,
				SelectedSource = selectedItem,
				ShowItemName = false,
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

	local itemToShow = derive(function()
		local hovered = hoveredOverItem()
		if hovered then
			return hovered
		end

		local selected = selectedItem()

		if selected then
			return selected
		end

		return nil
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
			Size = usePx(UDim2.fromOffset(450, 750)),
			Position = UDim2.fromScale(1.25, 0.5),
		}),
	})
end
