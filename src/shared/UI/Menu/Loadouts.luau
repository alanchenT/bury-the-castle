--!nonstrict
local Types = require("@Types")
local AssetManager = require("@Shared/Assets/AssetManager")
local Main = require("@UI/Main")
local Styles = require("@UI/Styles")
local PlayerClass = require("@Shared/Character/Definitions/PlayerClass")
local ClientDataStore = require("@Client/ClientDataStore")
local Components = require("@UI/Components")
local Network = require("@Network/Network")

local Fluid = require("@Packages/Fluid")
local usePx = require("@UI/usePx")
local useAtom = require("@UI/useAtom")

local classTab = require("./ClassTab")
local itemSlot = require("./ItemSlot")
local itemStatistics = require("./ItemStatistics")
local backButton = require("./BackButton")

local create = Fluid.create
local derive = Fluid.derive
local effect = Fluid.effect
local source = Fluid.source
local switch = Fluid.switch

type Source<T> = Fluid.Source<T>
type ItemEntry = Types.ItemEntry
type Input = Types.Input

local currentClass = source("Demoman")
local showItemNames = source(true)

local hoveredOverItem = source(nil) :: Source<ItemEntry?>
local selectedItem = source(nil) :: Source<ItemEntry?>

local function loadoutItemSlot(properties: {
	Slot: string,
	Size: Source<UDim2>,
	Item: Source<ItemEntry?>,
	Input: Source<Input>,
})
	return itemSlot({
		Size = properties.Size,
		Item = properties.Item,
		Input = properties.Input,
		ShowItemName = showItemNames,
		HoverSource = hoveredOverItem,
		SelectedItem = selectedItem,
		Activated = function()
			local itemEntry = properties.Item()

			if not itemEntry then
				return
			end

			if not next(itemEntry) then
				return
			end

			Main.BackpackQuery({
				Class = currentClass(),
				Slot = properties.Slot,
			})

			Main.IsEditingLoadout(true)
			Main.PushLayer("Backpack")
		end,
	})
end

local function itemRow(properties: {
	SlotSize: Source<UDim2>,
	Position: Source<UDim2>?,
	Padding: Source<UDim>?,

	LoadoutSourceTable: { [string]: Source<ItemEntry> },
	Slots: { { Name: string, Input: Input? } },

	HorizontalAlignment: Enum.HorizontalAlignment?,
	VerticalAlignment: Enum.VerticalAlignment?,
})
	local slots = {}

	for i, slotInfo in properties.Slots do
		table.insert(
			slots,
			loadoutItemSlot({
				Slot = slotInfo.Name,
				Size = properties.SlotSize,
				Item = properties.LoadoutSourceTable[slotInfo.Name],
				Input = slotInfo.Input,
			})
		)
	end

	return create("Frame")({
		Size = UDim2.fromOffset(0, 0),
		Position = properties.Position,
		AutomaticSize = Enum.AutomaticSize.XY,
		BackgroundTransparency = 1,

		create("UIListLayout")({
			HorizontalAlignment = properties.HorizontalAlignment or Enum.HorizontalAlignment.Center,
			VerticalAlignment = properties.VerticalAlignment or Enum.VerticalAlignment.Center,
			FillDirection = Enum.FillDirection.Horizontal,
			Padding = properties.Padding or usePx(UDim.new(0, 30)),
		}),

		slots,
	})
end

local function demomanLoadout()
	local itemsTable = {}
	for slotName in PlayerClass.Demoman.Inventory do
		itemsTable[slotName] = source(nil)
	end

	local clientLoadouts = useAtom(ClientDataStore.PlayerData.Loadouts)
	local clientItems = useAtom(ClientDataStore.PlayerData.Items)

	effect(function()
		if currentClass() ~= "Demoman" then
			return
		end

		local loadoutId = Main.LoadoutUsed()
		local currentLoadouts = clientLoadouts()
		local currentItems = clientItems()

		local loadoutItems = currentLoadouts.Demoman[loadoutId]

		if not loadoutItems then
			return
		end

		for slotName, itemEntrySource in itemsTable do
			itemEntrySource(currentItems[loadoutItems[slotName]])
		end
	end)

	local armSlotSize = usePx(UDim2.fromOffset(200, 140))
	local bombSlotSize = usePx(UDim2.fromOffset(140, 100))
	local utilitySlotSize = usePx(UDim2.fromOffset(140, 100))

	return create("Frame")({
		Size = usePx(UDim2.fromOffset(900, 550)),
		BackgroundTransparency = 1,

		create("UIListLayout")({
			HorizontalAlignment = Enum.HorizontalAlignment.Center,
			VerticalAlignment = Enum.VerticalAlignment.Top,
			FillDirection = Enum.FillDirection.Vertical,
			SortOrder = Enum.SortOrder.LayoutOrder,
			Padding = usePx(UDim.new(0, 25)),
		}),

		create("UIPadding")({
			PaddingLeft = usePx(UDim.new(0, 10)),
			PaddingRight = usePx(UDim.new(0, 10)),
			PaddingBottom = usePx(UDim.new(0, 25)),
		}),

		itemRow({
			SlotSize = armSlotSize,
			LoadoutSourceTable = itemsTable,
			Slots = {
				{ Name = "Primary" },
				{ Name = "Secondary" },
			},
		}),

		itemRow({
			SlotSize = bombSlotSize,
			LoadoutSourceTable = itemsTable,
			Slots = {
				{ Name = "Bomb1", Input = "1" },
				{ Name = "Bomb2", Input = "2" },
				{ Name = "Bomb3", Input = "3" },
				{ Name = "Bomb4", Input = "4" },
			},
		}),

		itemRow({
			SlotSize = utilitySlotSize,
			LoadoutSourceTable = itemsTable,
			Slots = {
				{ Name = "Utility1", Input = "E" },
				{ Name = "Utility2", Input = "R" },
				{ Name = "Utility3", Input = "F" },
				{ Name = "Utility4", Input = "Z" },
			},
		}),
	})
end

local function loadoutButton(properties: {
	Id: number,
	CurrentLoadout: Source<number>,
})
	local selectedLoadouts = useAtom(ClientDataStore.PlayerData.SelectedLoadouts)

	local function isSelected()
		return properties.CurrentLoadout() == properties.Id
	end

	local strokeThickness = source(5)

	effect(function()
		if isSelected() then
			strokeThickness(8)
		else
			strokeThickness(5)
		end
	end)

	effect(function()
		local loadouts = selectedLoadouts()
		local id = loadouts[currentClass()]

		if id == properties.Id then
			properties.CurrentLoadout(properties.Id)
		end
	end)

	return Components.Button({
		Type = "TextButton",
		ScaleSpringDamping = 1,
		ScaleSpringSpeed = 12,
		PressVelocity = -15,
		IsSelected = isSelected,

		Properties = {
			Size = usePx(UDim2.fromOffset(36, 36)),
			LayoutOrder = properties.Id,

			FontFace = Styles.Fonts.NormalBold,
			Text = tostring(properties.Id),
			TextSize = usePx(24),
			TextColor3 = Styles.Colors.White,

			BackgroundColor3 = Styles.Colors.DarkGray2,

			create("UICorner")({
				CornerRadius = usePx(UDim.new(0, 10)),
			}),

			create("UIStroke")({
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
				Thickness = usePx(strokeThickness),
				Color = Styles.Colors.DarkGray,
			}),

			Activated = function()
				local class = currentClass()
				local selectedLoadoutId = ClientDataStore.PlayerData.SelectedLoadouts()[class]

				-- Already selected this loadout
				if isSelected() and selectedLoadoutId == properties.Id then
					return
				end

				Main.BeginServerYield("ChangeSelectedLoadout")
				local result = Network.SendRequest("ChangeSelectedLoadout", class, properties.Id)
				Main.EndServerYield(result)
			end,
		},
	})
end

local function loadoutsTab()
	local loadoutButtons = {}
	for i = 1, 6 do
		table.insert(
			loadoutButtons,
			loadoutButton({
				Id = i,
				CurrentLoadout = Main.LoadoutUsed,
			})
		)
	end

	return create("Frame")({
		Name = "LoadoutTab",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = usePx(UDim2.fromOffset(900, 75)),
		Position = UDim2.fromScale(0.5, 0.2),
		BackgroundTransparency = 1,

		create("UIListLayout")({
			HorizontalAlignment = Enum.HorizontalAlignment.Center,
			VerticalAlignment = Enum.VerticalAlignment.Center,
			FillDirection = Enum.FillDirection.Horizontal,
			SortOrder = Enum.SortOrder.LayoutOrder,
			Padding = usePx(UDim.new(0, 20)),
		}),

		loadoutButtons,
	})
end

return function()
	local isVisible = derive(function()
		return Main.GetCurrentLayer() == "Loadouts"
	end)

	-- Get rid of this soon
	effect(function()
		local selected = selectedItem()
		if not selected then
			return
		end
	end)

	return create("Frame")({
		Name = "Loadouts",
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

		create("UIPadding")({
			PaddingTop = usePx(UDim.new(0, 15)),
		}),

		create("Frame")({
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,

			create("UIListLayout")({
				HorizontalAlignment = Enum.HorizontalAlignment.Center,
				VerticalAlignment = Enum.VerticalAlignment.Top,
				FillDirection = Enum.FillDirection.Vertical,
				SortOrder = Enum.SortOrder.LayoutOrder,
				Padding = usePx(UDim.new(0, 15)),
			}),

			classTab({
				SelectedSource = currentClass,
				Size = usePx(UDim2.fromOffset(800, 70)),
			}),

			loadoutsTab(),

			switch(currentClass)({
				["Demoman"] = function()
					return demomanLoadout()
				end,
			}),
		}),

		itemStatistics({
			Item = hoveredOverItem,
			Size = usePx(UDim2.fromOffset(450, 600)),
			Position = UDim2.fromScale(1.3, 0.5),
		}),
	})
end
