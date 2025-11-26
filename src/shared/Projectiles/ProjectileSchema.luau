local Definitions = script.Parent.Definitions

local ProjectileSchema = {
	Definitions = {},
}

for i, definitionScript in Definitions:GetChildren() do
	local definitionList = require(definitionScript) :: any

	for itemName, definition in definitionList do
		ProjectileSchema.Definitions[itemName] = definition
	end
end

return ProjectileSchema
