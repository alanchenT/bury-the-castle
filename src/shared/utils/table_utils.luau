local table_utils = {}

function table_utils.deep_copy<T>(tbl: T & {}): T
	local clone = table.clone(tbl)

	for key, value in pairs(tbl) do
		if type(value) == "table" then
			clone[key] = table_utils.deep_copy(value)
		end
	end

	return clone
end

function table_utils.deep_merge(original: any, merger: any): any
	local tbl = table_utils.deep_copy(original)

	for key, value in merger do
		if type(value) == "table" then
			if type(tbl[key]) == "table" then
				tbl[key] = table_utils.deep_merge(tbl[key], value)
			else
				tbl[key] = table_utils.deep_copy(value)
			end
		else
			tbl[key] = value
		end
	end

	return tbl
end

return table_utils
