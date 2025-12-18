local types = require("./types")

type ClassName = types.ClassName
type EntityMetatable = types.EntityMetatable

local function hash_class_name(str: string): number
	local hash = 2166136261 -- FNV offset basis
	local prime = 16777619 -- FNV prime

	for i = 1, #str do
		local char_code = string.byte(str, i)
		hash = bit32.bxor(hash, char_code)
		hash = (hash * prime) % 4294967296
	end

	-- Fold 32-bit hash to 16-bit
	return bit32.bxor(bit32.rshift(hash, 16), bit32.band(hash, 0xFFFF))
end

local id_to_class_name = {} :: { [number]: ClassName }
local class_name_to_id = {} :: { [ClassName]: number }
local class_name_to_metatable = {} :: { [ClassName]: EntityMetatable }

local extensions_to_resolve = {} :: { [ClassName]: ClassName }

local entity_metadata = {
	id_to_class_name = id_to_class_name,
	class_name_to_id = class_name_to_id,
	class_name_to_metatable = class_name_to_metatable,
}

function entity_metadata.register(metatable: EntityMetatable)
	local class_name = metatable.class_name
	local class_id = hash_class_name(class_name)

	if metatable.is_a == nil then
		metatable.is_a = {}
	end

	metatable.is_a[class_name] = true

	if metatable.extends_class then
		extensions_to_resolve[class_name] = metatable.extends_class
	end

	id_to_class_name[class_id] = class_name
	class_name_to_id[class_name] = class_id
	class_name_to_metatable[class_name] = metatable
end

function entity_metadata.resolve_extensions()
	for child_class_name, parent_class_name in extensions_to_resolve do
	end
end

return entity_metadata
