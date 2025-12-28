local types = require("./types")

type ClassName = types.ClassName
type EntityMetatable = types.EntityMetatable

local function hash_class_name(str: string): number
	local HASH = 2166136261 -- FNV offset basis
	local PRIME = 16777619 -- FNV prime

	for i = 1, #str do
		local char_code = string.byte(str, i)
		HASH = bit32.bxor(HASH, char_code)
		HASH = (HASH * PRIME) % 4294967296
	end

	-- Fold 32-bit hash to 16-bit
	return bit32.bxor(bit32.rshift(HASH, 16), bit32.band(HASH, 0xFFFF))
end

local id_to_class_name = {} :: { [number]: ClassName }
local class_name_to_id = {} :: { [ClassName]: number }
local class_name_to_metatable = {} :: { [ClassName]: EntityMetatable }

local function register_class(metatable: EntityMetatable)
	local class_name = metatable.class_name
	local class_id = hash_class_name(class_name)

	if class_name_to_id[class_name] then
		error(`Tried registering class "{class_name}," but another class has already been registered under that name!`)
	end

	if metatable.is_a == nil then
		metatable.is_a = {}
	end

	metatable.is_a[class_name] = true

	id_to_class_name[class_id] = class_name
	class_name_to_id[class_name] = class_id
	class_name_to_metatable[class_name] = metatable
end

-- Let's just say having a class_name is enough
local function is_valid_entity_module(module: any): boolean
	if type(module) ~= "table" then
		return false
	end

	return module.class_name ~= nil
end

local entity_metadata = {
	id_to_class_name = id_to_class_name,
	class_name_to_id = class_name_to_id,
	class_name_to_metatable = class_name_to_metatable,
}

function entity_metadata.register_descendants(root: Instance)
	for i, module in root:GetDescendants() do
		if module:IsA("ModuleScript") then
			local required_module = require(module) :: any

			if is_valid_entity_module(required_module) then
				register_class(required_module)
			end
		end
	end
end

return entity_metadata
