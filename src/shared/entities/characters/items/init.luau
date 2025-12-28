local engine = require("@engine")
local types = require("@self/types")
local table_utils = require("@utils/table_utils")
local load_schema = require("@shared/load_schema")

type PlayerClass = types.PlayerClass
type Item = types.Identity
type ItemDefinition = types.ItemDefinition
type ItemSchema = load_schema.Schema<ItemDefinition>

local base_schema = load_schema(script) :: ItemSchema

local function inherit_from_parent_definition(current_definition: ItemDefinition): ItemDefinition
	local parent_name = current_definition.inherits_from

	if not parent_name then
		return current_definition
	end

	local parent_definition = base_schema.definitions[parent_name]

	if not parent_definition then
		warn(
			`Item definition "{current_definition.name}" inherits from "{parent_name}", but "{parent_name}" does not exist!`
		)
		return current_definition
	end

	current_definition = table_utils.deep_merge(parent_definition, current_definition)

	return current_definition
end

local models = {} :: { [string]: { default: Model, [string]: Model } }

for item_name, definition in base_schema.definitions do
	-- Resolve inheritance chains
	base_schema.definitions[item_name] = inherit_from_parent_definition(definition)

	models[item_name] = {} -- TODO: Precache models
end

local schema = {
	definitions = base_schema.definitions,
	models = models,
	get_impl = base_schema.get_impl,

	item_type_field = engine.dt.keys(base_schema.definitions),
}

-- Convert numbered slots such as "bomb_1" or "bomb_2" to "bomb"
function schema.get_slot_type_name(slot_name: string): string
	-- Match the "235" in "super_235"
	local id_index, end_index = string.find(slot_name, "_[%d]+$")

	if id_index and end_index then
		return string.sub(slot_name, 1, id_index - (end_index - id_index))
	else
		return slot_name
	end
end

function schema.new_item(item_name: string): Item
	local impl_name = schema.definitions[item_name].impl
	local impl = base_schema.get_impl(impl_name)

	local item = impl.new()

	-- We didn't set the item's name in the constructor or we're overriding it
	if item.name == "" or item.name ~= item_name then
		item.name = item_name
	end

	return item
end

return schema
