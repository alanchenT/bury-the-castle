local engine = require("@engine")
local dt = engine.dt
local types = require("@self/types")
local player_classes = require("@self/definitions/player_classes") :: { [PlayerClass]: PlayerClassDefinition }
local item_schema = require("@self/items")

type PlayerClass = types.PlayerClass
type Inventory = types.Inventory
type Item = types.Item
type PlayerClassDefinition = types.PlayerClassDefinition

-- Bundle all slot names defined in player_classes so we can serialize them as u8s
local all_slot_names = {}
for class, class_definition in player_classes do
	for slot_name in class_definition.inventory_slots do
		if not all_slot_names[slot_name] then
			all_slot_names[slot_name] = true
		end
	end
end

local schema = {
	player_class_field = dt.keys(player_classes :: { [string]: any }),
	inventory_slot_name_field = dt.keys(all_slot_names),

	player_class_definitions = player_classes,
}

function schema.get_slot_for_item(item: Item, player_class: PlayerClass?): string
	local definition = item_schema.definitions[item.name]
	local overrides = definition.player_class_specific_inventory_slots
	local slot_name = definition.default_inventory_slot

	if player_class and overrides and overrides[player_class] then
		slot_name = overrides[player_class]
	end

	return slot_name
end

return schema
