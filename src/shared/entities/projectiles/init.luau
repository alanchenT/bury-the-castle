local engine = require("@engine")
local types = require("@self/types")
local utils = require("@self/utils")
local load_schema = require("./load_schema")

type ProjectileDefinition = types.ProjectileDefinition

type ProjectileSchema = load_schema.Schema<ProjectileDefinition>

local base_schema = load_schema(script) :: ProjectileSchema

local models = {} :: { [string]: Model }
for projectile_name, definition in base_schema.definitions do
	models[projectile_name] = utils.stage_model(definition)
end

local schema = {
	definitions = base_schema.definitions,
	models = models,

	get_impl = base_schema.get_impl,

	projectile_type_field = engine.dt.keys(base_schema.definitions),
}

return schema
