local Types = require("@Types")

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

-- Convert numbered slots such as "Bomb1" or "Bomb2" to "Bomb"
function ItemSchema.GetSlotTypeName(slotName: string): string
	-- Match the "235" in "super235"
	local idIndex, endIndex = string.find(slotName, "[%d]+$")

	if idIndex and endIndex then
		return string.sub(slotName, 1, idIndex - (endIndex - idIndex + 1))
	else
		return slotName
	end
end

function ItemSchema.QueryItems(items: { [string]: Types.ItemEntry }, query: Types.ItemQuery): { string }
	local validIds = {}

	for i, itemEntry in items do
		local itemName = itemEntry.Item

		-- Does the name of the item match?
		if query.Item and itemName ~= query.Item then
			continue
		end

		-- Does the quality match?
		if query.Quality and itemEntry.Quality ~= query.Quality then
			continue
		end

		local itemSchemaEntry = ItemSchema.Definitions[itemName]

		-- Is this weapon usable by the class? If no classes are defined in the item schema entry, yes.
		if query.Class and (itemSchemaEntry.UsedByClasses and not itemSchemaEntry.UsedByClasses[query.Class]) then
			continue
		end

		local slotType = if query.Slot then ItemSchema.GetSlotTypeName(query.Slot) else nil
		local exactSlotName = query.Slot
		local defaultSlot = itemSchemaEntry.DefaultInventorySlot

		-- Matching default inventory slot?
		if
			(slotType and defaultSlot ~= slotType)
			and (exactSlotName and defaultSlot ~= exactSlotName)
			and not query.Class
		then
			continue
		end

		local classSlots = itemSchemaEntry.ClassSpecificInventorySlots

		-- Yeah, this one's fucked
		if
			slotType
			and query.Class
			and (
				(classSlots and (not classSlots[query.Class] or classSlots[query.Class] ~= slotType))
				or defaultSlot ~= slotType
			)
		then
			continue
		end

		-- Does the schema entry contain all requested tags?
		if query.Tags then
			local definedTags = itemSchemaEntry.Tags
			local passed = true

			for i, tagToCheck in query.Tags do
				if not definedTags[tagToCheck] then
					passed = false
					break
				end
			end

			if not passed then
				continue
			end
		end

		table.insert(validIds, tostring(itemEntry.Id))
	end

	return validIds
end

return ItemSchema
