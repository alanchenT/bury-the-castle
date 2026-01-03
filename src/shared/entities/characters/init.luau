local engine = require("@engine")
local dt = engine.dt
local types = require("@self/types")
local player_classes = require("@self/definitions/player_classes") :: { [PlayerClass]: PlayerClassDefinition }
local item_schema = require("@self/items")
local load_schema = require("@shared/load_schema")
local stage_character_model = require("@self/stage_character_model")

type PlayerClass = types.PlayerClass
type Item = types.Item
type PlayerClassDefinition = types.PlayerClassDefinition
type CharacterDefinition = types.CharacterDefinition
type CharacterSchema = load_schema.Schema<CharacterDefinition>

-- Bundle all slot names defined in player_classes so we can serialize them as u8s
local all_slot_names = {}
for class, class_definition in player_classes do
	for slot_name in class_definition.inventory_slots do
		if not all_slot_names[slot_name] then
			all_slot_names[slot_name] = true
		end
	end
end

local base_schema = load_schema(script, {
	process_model = stage_character_model,
	default_impl = "character",
}) :: CharacterSchema

local schema = {
	definitions = base_schema.definitions,
	models = base_schema.models,

	get_impl = base_schema.get_impl,

	player_class_field = dt.keys(player_classes :: { [string]: any }),
	inventory_slot_name_field = dt.keys(all_slot_names),
	character_type_field = dt.keys(base_schema.definitions),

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
