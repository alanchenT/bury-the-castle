local use_px = require("@ui/use_px")
local use_atom = require("@ui/use_atom")
local local_character = require("@client/local_character")
local character_types = require("@entities/characters/types")

local throwable_projectile_slot = require("./item_slots/throwable_projectile_slot")

local fluid = require("@pkg/fluid")
local create = fluid.create
local derive = fluid.derive
local for_keys = fluid.for_keys
local interval = fluid.interval

type InventorySlot = character_types.InventorySlot
type Source<T> = fluid.Source<T>
type UsedAs<T> = fluid.UsedAs<T>

local SLOT_NAME_ORDERS = {
	primary = -1000,
	secondary = -900,
	tertiary = -800,

	bomb = 400,
	utility = 1000,
}

local function get_slot_order_from_name(slot_name: string): number
	local slot_name_match = string.match(slot_name, "^[%a]+")

	if not slot_name_match then
		return 1
	end

	local current_value = SLOT_NAME_ORDERS[slot_name_match] :: number?

	if not current_value then
		return 1
	end

	-- Get the "1" in slots named like "bomb_1"
	local id_index, end_index = string.find(slot_name, "[%d]+$")

	-- Add to the base slot priority
	if id_index then
		local id_string = string.sub(slot_name, id_index, end_index)
		current_value += tonumber(id_string) :: number
	end

	return current_value
end

local function item_is_a(item: any, class_name: string): boolean
	return item.is_a[class_name] ~= nil
end

local function inventory(properties: {
	position: UsedAs<UDim2>,
	size: UsedAs<UDim2>,
})
	local character = local_character()

	local current_inventory = interval(function()
		return character.inventory
	end)

	-- Only show the inventory if we're alive
	local health = use_atom(character.health)
	local is_visible = derive(function()
		return health() > 0
	end)

	return create("Frame")({
		Name = "inventory",

		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = properties.position,
		Size = properties.size,
		Visible = is_visible,

		BackgroundTransparency = 1,

		create("UIListLayout")({
			HorizontalAlignment = Enum.HorizontalAlignment.Center,
			VerticalAlignment = Enum.VerticalAlignment.Center,
			FillDirection = Enum.FillDirection.Horizontal,
			SortOrder = Enum.SortOrder.LayoutOrder,
			Padding = use_px(UDim.new(0, 30)),
		}),

		-- TODO: This is dumb
		for_keys(current_inventory, function(inventory_slot: () -> InventorySlot, slot_name: string): Frame?
			local slot = inventory_slot()

			if slot.item == nil then
				return nil
			end

			if item_is_a(slot.item, "throwable_projectile") then
				return throwable_projectile_slot({
					layout_order = get_slot_order_from_name(slot.name),
					inventory_slot = inventory_slot,
				})
			end

			return nil
		end) :: any,
	})
end

return inventory
