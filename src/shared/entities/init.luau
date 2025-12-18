local entity_metadata = require("@engine/entity_metadata")

-- Let's just say having a class_name is enough
local function is_valid_entity_module(module: any): boolean
	if type(module) ~= "table" then
		return false
	end

	return module.class_name ~= nil
end

for name, module in script:GetDescendants() do
	if module:IsA("ModuleScript") then
		local required_module = require(module) :: any

		if is_valid_entity_module(required_module) then
			entity_metadata.register(required_module)
		end
	end
end

return nil
