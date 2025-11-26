--!nonstrict
local Types = require("@Types")
local AssetManager = require("@Shared/Assets/AssetManager")
local Main = require("@UI/Main")
local Styles = require("@UI/Styles")
local ItemQualities = require("@UI/Definitions/ItemQualities")
local ItemSchema = require("@Shared/Items/ItemSchema")
local ClientDataStore = require("@Client/ClientDataStore")
local Network = require("@Network/Network")

local Fluid = require("@Packages/Fluid")
local usePx = require("@UI/usePx")
local useAtom = require("@UI/useAtom")

local itemStatistics = require("./ItemStatistics")
local itemSlot = require("./ItemSlot")
local dropdown = require("./Dropdown")
local backButton = require("./BackButton")

local create = Fluid.create
local derive = Fluid.derive
local effect = Fluid.effect
local source = Fluid.source
local indexes = Fluid.for_keys
local untrack = Fluid.untrack

type Source<T> = Fluid.Source<T>
type UsedAs<T> = Fluid.UsedAs<T>
type ItemEntry = Types.ItemEntry
type SortOption = "Alphabetic" | "ReverseAlphabetic" | "Quality" | "BackpackId"

local MAXIMUM_DISPLAYED_ITEMS = 50
local NO_ITEM_PLACEHOLDER = {}

local displayedItems = source(table.create(MAXIMUM_DISPLAYED_ITEMS)) :: Source<{ ItemEntry }> -- Size 50
local page = source(1)

local hoveredOverItem = source(nil) :: Source<ItemEntry?>
local selectedItem = source(nil) :: Source<ItemEntry?>
local sortOption = source("BackpackId") :: Source<SortOption>
local sortReversed = source(false) :: Source<boolean>

local function updateDisplayedItems(items: { ItemEntry })
	local displayedItemsTable = untrack(displayedItems)
	table.clear(displayedItemsTable)

	local currentIndex = (page() - 1) * MAXIMUM_DISPLAYED_ITEMS + 1

	local query = Main.BackpackQuery()
	local validIds = ItemSchema.QueryItems(items, query)

	while #displayedItemsTable < MAXIMUM_DISPLAYED_ITEMS and items[currentIndex] do
		if not table.find(validIds, tostring(items[currentIndex].Id)) then
			currentIndex += 1
			continue
		end

		table.insert(displayedItemsTable, items[currentIndex])
		currentIndex += 1
	end

	-- Fill the rest with placeholders
	for i = #displayedItemsTable + 1, MAXIMUM_DISPLAYED_ITEMS do
		table.insert(displayedItemsTable, NO_ITEM_PLACEHOLDER)
	end

	displayedItems(displayedItemsTable)
end

-- Default tiebreaker
local function compareBackpackId(a: ItemEntry, b: ItemEntry): boolean
	return a.Id < b.Id
end

local function compareName(a: ItemEntry, b: ItemEntry): boolean
	local nameA = a.Name or a.Item
	local nameB = b.Name or b.Item

	if nameA == nameB then
		return compareBackpackId(a, b)
	end

	return nameA < nameB
end

local function compareNameReverse(a: ItemEntry, b: ItemEntry): boolean
	local nameA = a.Name or a.Item
	local nameB = b.Name or b.Item

	if nameA == nameB then
		return compareBackpackId(a, b)
	end

	return nameA > nameB
end

local function compareQuality(a: ItemEntry, b: ItemEntry): boolean
	local qualityA = ItemQualities.Order[a.Quality]
	local qualityB = ItemQualities.Order[b.Quality]

	if qualityA == qualityB then
		return compareBackpackId(a, b)
	end

	return qualityA > qualityB
end

local function finishEditingLoadout()
	Main.IsEditingLoadout(false)
	Main.PopLayer(#Main.LayerStack()) -- Back to loadouts
	Main.PushLayer("Loadouts")
end

local function itemGrid(properties: {
	Visible: Source<boolean>,
})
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
			CellPadding = usePx(UDim2.fromOffset(12, 12)),
			CellSize = usePx(UDim2.fromOffset(65, 65)),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),

		indexes(displayedItems, function(value: () -> ItemEntry?, index: number)
			return itemSlot({
				Visible = properties.Visible,
				Item = value,
				HoverSource = hoveredOverItem,
				SelectedSource = selectedItem,
				ShowItemName = false,
				Activated = function()
					-- We're trying to swap out an item
					if Main.IsEditingLoadout() then
						-- Equip this one!
						local query = Main.BackpackQuery()

						local equipId = tostring(value().Id)
						local loadoutId = Main.LoadoutUsed()

						local loadoutToEdit = ClientDataStore.PlayerData.Loadouts()[query.Class][loadoutId]
						if loadoutToEdit and loadoutToEdit[query.Slot] == equipId then
							finishEditingLoadout()
							return
						end

						Main.BeginServerYield("EditLoadout")

						local result = Network.SendRequest("EditLoadout", query.Class, loadoutId, query.Slot, equipId)

						Main.EndServerYield(result)

						finishEditingLoadout()
					end
				end,
			})
		end),
	})
end

return function()
	local isVisible = derive(function()
		return Main.GetCurrentLayer() == "Backpack"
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

	local currentItems = useAtom(ClientDataStore.PlayerData.Items)

	local currentItemsSorted = derive(function()
		local items = currentItems()

		local rawItems = {}
		for id, itemEntry in items do
			table.insert(rawItems, itemEntry)
		end

		local option = sortOption()

		-- TODO: This might take a while, so make some sort of popup?
		if option == "Quality" then
			table.sort(rawItems, compareQuality)
		elseif option == "Alphabetic" then
			table.sort(rawItems, compareName)
		elseif option == "ReverseAlphabetic" then
			table.sort(rawItems, compareNameReverse)
		elseif option == "BackpackId" then
			table.sort(rawItems, compareBackpackId)
		end

		return rawItems
	end)

	effect(function()
		hoveredOverItem(nil)
		selectedItem(nil)

		updateDisplayedItems(currentItemsSorted())
	end)

	return create("Frame")({
		Name = "Backpack",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = usePx(UDim2.fromOffset(900, 600)),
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
			Size = usePx(UDim2.fromOffset(450, 600)),
			Position = UDim2.fromScale(1.3, 0.5),
		}),

		dropdown({
			SetOptionSource = sortOption,
			Options = {
				Alphabetic = "Alphabetic (A-Z)",
				ReverseAlphabetic = "Alphabetic (Z-A)",
				Quality = "Quality",
				BackpackId = "Default",
			},
			Header = "Sort Backpack",
			Position = UDim2.fromScale(0.15, 0.8),
			Visible = isVisible,
		}),
	})
end
