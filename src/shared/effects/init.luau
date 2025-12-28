local engine = require("@engine")
local dt = engine.dt
local assets = require("@engine/assets")

local PATH_TO_IMPLS = script:FindFirstChild("impl") :: Folder

local schema = {
	effect_asset_field = dt.keys(assets.effects.flat_map),
	assets = assets.effects.flat_map,
}

-- You're responsible for filling in the fields
function schema.new_effect(effect_name: string): any
	local impl = schema.get_impl(effect_name)

	return impl.new()
end

function schema.get_impl(impl_name: string): any
	return require(PATH_TO_IMPLS:FindFirstChild(impl_name, true)) :: any
end

return schema
