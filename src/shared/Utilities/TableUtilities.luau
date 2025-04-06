--!native

local TableUtilities = {}

-- BOUNDED GENERICS
function TableUtilities.DeepCopy<T>(tbl: T & {}): T
	local clone = table.clone(tbl)

	-- NO PAIRS
	for key, value in pairs(tbl) do
		if type(value) == "table" then
			clone[key] = TableUtilities.DeepCopy(value)
		end
	end

	return clone
end

-- This is dumb
function TableUtilities.GenerateDeltas(oldTable: any & {}, newTable: any & {}): (any, number)
	if not oldTable then
		return TableUtilities.DeepCopy(newTable), 0
	end

	if not newTable then
		return nil, 1
	end

	local deltaTable = {}
	local changes = 0

	for key, data in newTable do
		local oldData = oldTable[key]

		if oldData == nil then
			deltaTable[key] = data
		else
			if type(data) == "table" then
				-- Recurse for nested tables (ideally, we shouldn't have any!)
				local innerDeltas, innerChanges = TableUtilities.GenerateDeltas(oldData, data)
				if innerChanges > 0 then
					changes += 1
					deltaTable[key] = innerDeltas
				end
			else
				if oldData ~= data then
					changes += 1
					deltaTable[key] = data
				end
			end
		end
	end

	return deltaTable, changes
end

function TableUtilities.ApplyDeltas(target: any, deltas: any): any
	if not target then
		target = {}
	end

	local newTable = TableUtilities.DeepCopy(target)
	if newTable == nil then
		newTable = {}
	end

	for key, value in deltas do
		if type(value) == "table" then
			newTable[key] = TableUtilities.ApplyDeltas(target[key], value)
		else
			newTable[key] = value
		end
	end

	return newTable
end

return TableUtilities
