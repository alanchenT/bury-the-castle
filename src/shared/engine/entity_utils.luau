local types = require("./types")

type EntityInternal = types.EntityInternal

local function deep_copy(tbl: { [string]: any })
	local copy = table.clone(tbl)

	for key, value in tbl do
		if type(value) == "table" and not value.class_name then
			-- ONLY recurse if the table is NOT another entity
			copy[key] = deep_copy(value)
		end
	end

	return copy
end

local entity_utils = {}

function entity_utils.is_entity(object: any): boolean
	if type(object) ~= "table" then
		return false
	end

	local metatable = getmetatable(object)
	if not metatable then
		return false
	end

	return metatable.class_name ~= nil
end

--[[
	If we wish to store any objects that require special treatment (i.e. atoms),
	we have to run the transformer to convert the objects into a serializable format
]]
function entity_utils.copy_entity(entity: EntityInternal): EntityInternal
	local copy = deep_copy(entity) -- Raw copy of fields
	entity.data_table.transformer.transform(copy) -- Convert special objects to primitives

	setmetatable(copy, getmetatable(entity))

	return copy
end

function entity_utils.has_model(entity: any): boolean
	return entity.model ~= nil
end

return entity_utils
