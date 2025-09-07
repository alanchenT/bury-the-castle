--!nonstrict
local Types = require("@Types")
local AssetManager = require("@Shared/Assets/AssetManager")
local Main = require("@UI/Main")
local Styles = require("@UI/Styles")
local ItemQualities = require("@UI/Definitions/ItemQualities")
local ClientDataStore = require("@Client/ClientDataStore")
local Network = require("@Network/Network")

local Fluid = require("@Packages/Fluid")
local usePx = require("@UI/usePx")
local useAtom = require("@UI/useAtom")

local itemStatistics = require("./ItemStatistics")
local itemSlot = require("./ItemSlot")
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

local function filter(entry: ItemEntry): boolean
	return true
end

local function updateDisplayedItems(items: { ItemEntry })
	local displayedItemsTable = untrack(displayedItems)
	table.clear(displayedItemsTable)

	local currentIndex = (page() - 1) * MAXIMUM_DISPLAYED_ITEMS + 1

	while #displayedItemsTable < MAXIMUM_DISPLAYED_ITEMS and items[currentIndex] do
		if not filter(items[currentIndex]) then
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

local function sortOptionDropdown(properties: {
	Position: UsedAs<UDim2>,
	Visible: Source<boolean>,
})
	local optionText = {
		Alphabetic = "Alphabetic (A-Z)",
		ReverseAlphabetic = "Alphabetic (Z-A)",
		Quality = "Quality",
		BackpackId = "Default",
	}

	local availableOptions = source({})

	for optionName in optionText do
		if optionName == sortOption() then
			continue
		end

		table.insert(availableOptions(), optionName)
	end
	table.sort(availableOptions())

	local currentOptionText = derive(function()
		return optionText[sortOption()]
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
				local pastOption = sortOption()
				local nextOption = properties.Option()

				sortOption(nextOption)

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
		Name = "SortOptions",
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
			Text = "Sort Backpack",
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

			indexes(availableOptions, function(value: () -> SortOption, index: number)
				return optionButton({
					Option = value,
					LayoutOrder = index,
				})
			end),
		}),
	})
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

						Main.BeginServerYield("EditLoadout")
						local result = Network.SendRequest(
							"EditLoadout",
							query.Class,
							Main.LoadoutUsed(),
							query.Slot,
							tostring(value().Id) -- Not a number! ... Yikes
						)

						Main.EndServerYield(result)

						Main.IsEditingLoadout(false)
						Main.PopLayer(#Main.LayerStack()) -- Back to loadouts
						Main.PushLayer("Loadouts")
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

		sortOptionDropdown({
			Position = UDim2.fromScale(0.15, 0.8),
			Visible = isVisible,
		}),
	})
end
