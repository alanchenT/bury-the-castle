local engine = require("@engine")
local types = require("@self/types")
local utils = require("@self/utils")
local load_schema = require("@shared/load_schema")

export type Projectile = types.Identity
type ProjectileDefinition = types.ProjectileDefinition
type ProjectileSchema = load_schema.Schema<ProjectileDefinition>

local base_schema: ProjectileSchema = load_schema(script, {
	process_model = utils.apply_definition_to_model,
	default_impl = "projectile",
})

-- local models = {} :: { [string]: { default: Model, [string]: Model } }

-- for projectile_name, definition in base_schema.definitions do
-- 	models[projectile_name] = utils.stage_models(definition)
-- end

local schema = {
	definitions = base_schema.definitions,
	models = base_schema.models,

	get_impl = base_schema.get_impl,

	projectile_type_field = engine.dt.keys(base_schema.definitions),
}

function schema.new_projectile(projectile_name: string): Projectile
	local impl_name = schema.definitions[projectile_name].impl
	local impl = base_schema.get_impl(impl_name)

	local projectile = impl.new()

	-- We didn't set the projectile's name in the constructor or we're overriding it
	if projectile.name == "" or projectile.name ~= projectile_name then
		projectile.name = projectile_name
	end

	return projectile
end

return schema
