local engine = require("@engine")
local types = require("@self/types")
local load_schema = require("./load_schema")

type ItemDefinition = types.ItemDefinition
type ItemSchema = load_schema.Schema<ItemDefinition>

local base_schema = load_schema(script) :: ItemSchema

local schema = {
	definitions = base_schema.definitions,
	get_impl = base_schema.get_impl,

	item_type_field = engine.dt.keys(base_schema.definitions),
}

return schema
