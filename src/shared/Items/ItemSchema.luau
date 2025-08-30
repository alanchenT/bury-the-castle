local TableUtilities = require("@Utilities/TableUtilities")

local Definitions = script.Parent.Definitions

local ItemSchema = {
	Definitions = {},
	Qualities = {
		Stock = 0,
		Strange = 5,
	},
}

local function inheritParentProperties(currentDefinition: any): any
	local parentItem = currentDefinition.InheritsFrom

	if not parentItem then
		return currentDefinition
	end

	local parentDefinition = ItemSchema.Definitions[parentItem]

	if not parentDefinition then
		return currentDefinition
	end

	currentDefinition = TableUtilities.DeepMerge(parentDefinition, currentDefinition)

	return currentDefinition
end

for i, definitionScript in Definitions:GetChildren() do
	local definitionList = require(definitionScript) :: any

	for itemName, definition in definitionList do
		ItemSchema.Definitions[itemName] = definition
	end
end

for itemName, definition in ItemSchema.Definitions do
	ItemSchema.Definitions[itemName] = inheritParentProperties(definition)
end

return ItemSchema
