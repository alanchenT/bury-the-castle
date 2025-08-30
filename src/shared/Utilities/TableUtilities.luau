--!native
local isClose = require("@Utilities/IsClose")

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

function TableUtilities.Merge<T, U>(target: T, source: U): T & U
	local newTable = table.clone(target :: any)

	for key, value in source :: any do
		newTable[key] = value
	end

	return (newTable :: any) :: T & U
end

function TableUtilities.DeepMerge(original: any, merger: any): any
	local tbl = TableUtilities.DeepCopy(original)

	for key, value in merger do
		if type(value) == "table" then
			if type(tbl[key]) == "table" then
				tbl[key] = TableUtilities.DeepMerge(tbl[key], value)
			else
				tbl[key] = TableUtilities.DeepCopy(value)
			end
		else
			tbl[key] = value
		end
	end

	return tbl
end

function TableUtilities.Reconcile<T, U>(source: T, template: U): T & U
	local tbl = table.clone(source :: any)

	for key, value in template :: any do
		local sourceValue = (source :: any)[key]

		if sourceValue == nil then
			if type(value) == "table" then
				tbl[key] = TableUtilities.DeepCopy(value)
			else
				tbl[key] = value
			end
		elseif type(sourceValue) == "table" then
			if type(value) == "table" then
				tbl[key] = TableUtilities.Reconcile(sourceValue, value)
			else
				tbl[key] = TableUtilities.DeepCopy(sourceValue)
			end
		end
	end

	return (tbl :: any) :: T & U
end

-- This is dumb
function TableUtilities.GenerateDeltas(oldTable: any, newTable: any): (any, number)
	if not oldTable then
		return TableUtilities.DeepCopy(newTable), 0
	end

	if not newTable then
		return nil, 1
	end

	local deltaTable = {}
	local changes = 0

	for key, data in newTable do
		local oldData = (oldTable :: any)[key]

		if oldData == nil then
			changes += 1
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
				if not isClose(oldData, data) then
					changes += 1
					deltaTable[key] = data
				end
			end
		end
	end

	for key, value in oldTable do
		-- There's a deletion in this table, so add the rest of the table to deltas
		if (newTable :: any)[key] == nil then
			changes += 1
			for k, v in newTable do
				deltaTable[k] = v
			end

			break
		end
	end

	return deltaTable, changes
end

function TableUtilities.GenerateDeltasWithDeletions(oldTable: any, newTable: any): (any, number)
	if not oldTable then
		return TableUtilities.DeepCopy(newTable), 0
	end

	if not newTable then
		return nil, 1
	end

	local deltaTable = {}
	local changes = 0

	for key, data in newTable do
		local oldData = (oldTable :: any)[key]

		if oldData == nil then
			changes += 1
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
				if not isClose(oldData, data) then
					changes += 1
					deltaTable[key] = data
				end
			end
		end
	end

	for key, value in oldTable do
		if (newTable :: any)[key] == nil then
			if deltaTable.__deletions == nil then
				deltaTable.__deletions = {}
			end
			table.insert(deltaTable.__deletions, key)
		end
	end

	return deltaTable, changes
end

function TableUtilities.ApplyDeltas(target: any, deltas: any): any
	if not target then
		target = {}
	end

	for key, value in deltas do
		if key == "__deletions" then
			continue
		end

		if type(value) == "table" then
			target[key] = TableUtilities.ApplyDeltas(target[key], value)
		else
			target[key] = value
		end
	end

	if deltas.__deletions then
		for i, key in deltas.__deletions do
			target[key] = nil
		end
	end

	return target
end

function TableUtilities.KeyCount(t: any): number
	local count = 0
	for key in t do
		count += 1
	end

	return count
end

return TableUtilities
