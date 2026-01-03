local engine = require("@engine")
local types = require("@self/types")
local load_schema = require("@shared/load_schema")

type PlayerClass = types.PlayerClass
type Item = types.Identity
type ItemDefinition = types.ItemDefinition
type ItemConstructorParams = types.ItemConstructorParams
type ItemSchema = load_schema.Schema<ItemDefinition>

local base_schema = load_schema(script, {
	process_model = nil,
	default_impl = "item",
}) :: ItemSchema

local models = {} :: { [string]: { default: Model, [string]: Model } }

for item_name, definition in base_schema.definitions do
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

function schema.new_item(params: ItemConstructorParams): Item
	local impl_name = schema.definitions[params.name].impl
	local impl = base_schema.get_impl(impl_name)

	local item = impl.new()
	item.name = params.name
	item.owner = params.owner

	return item
end

return schema
