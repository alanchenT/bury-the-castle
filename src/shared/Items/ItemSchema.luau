local Definitions = script.Parent.Definitions

local ItemSchema = {
	Definitions = {},
}

for i, definitionScript in Definitions:GetChildren() do
	local definitionList = require(definitionScript) :: any

	for itemName, definition in definitionList do
		ItemSchema.Definitions[itemName] = definition
	end
end

return ItemSchema
