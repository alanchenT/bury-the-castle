local Simulation = require("@Core/Simulation/Simulation")
local Character = require("@Shared/Character/Character")
local Styles = require("@UI/Styles")
local Main = require("@UI/Main")
local ItemSchema = require("@Shared/Items/ItemSchema")

local Fluid = require("@Packages/Fluid")
local usePx = require("@UI/usePx")
local heldItemSlot = require("./HeldItemSlot")
local create, source, derive, indexes = Fluid.create, Fluid.source, Fluid.derive, Fluid.for_keys

type Source<T> = Fluid.Source<T>
type UsedAs<T> = Fluid.UsedAs<T>
type Character = Character.Character

export type Properties = {
	Position: UsedAs<UDim2>,
	Size: UsedAs<UDim2>,
}

local SLOT_NAME_ORDERS = {
	Primary = -1000,
	Secondary = -900,
	Tertiary = -800,

	Bomb = 400,
	Utility = 1000,
}

local currentItems = source({}) :: Source<{ [string]: string }>

local function updateSources()
	local entity = Main.LocalCharacter()

	if not entity then
		currentItems({}) -- Destroy everything
		return
	end

	local character = entity :: Character
	local itemMap = character.ItemMap
	currentItems(itemMap)
end

local function getSlotOrderFromName(slotName: string): number
	local slotNameMatch = string.match(slotName, "^[%a]+")

	if not slotNameMatch then
		return 1
	end

	local currentValue = SLOT_NAME_ORDERS[slotNameMatch] :: number?

	if not currentValue then
		return 1
	end

	-- Slots like "Utility1"
	local idIndex, endIndex = string.find(slotName, "[%d]+$")

	if idIndex then
		local idString = string.sub(slotName, idIndex, endIndex)
		currentValue += tonumber(idString) :: number
	end

	return currentValue
end

local function itemHasTag(itemName: string, tag: string): boolean
	local definition = ItemSchema.Definitions[itemName]
	return definition.Tags and definition.Tags[tag]
end

return function(properties: Properties)
	Main.UpdateSignal:Connect(function()
		updateSources()
	end)

	return create("Frame")({
		Name = "Inventory",

		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = properties.Position,
		Size = properties.Size,

		BackgroundTransparency = 1,

		create("UIListLayout")({
			HorizontalAlignment = Enum.HorizontalAlignment.Center,
			VerticalAlignment = Enum.VerticalAlignment.Center,
			FillDirection = Enum.FillDirection.Horizontal,
			SortOrder = Enum.SortOrder.LayoutOrder,
			Padding = usePx(UDim.new(0, 30)),
		}),

		indexes(currentItems, function(itemName: Source<string>, slotName: string)
			local name = itemName()
			if itemHasTag(name, "HeldItem") then
				return heldItemSlot({
					ItemName = itemName,
					LayoutOrder = getSlotOrderFromName(slotName),
					SlotName = slotName,
				})
			end

			return nil
		end),
	})
end
