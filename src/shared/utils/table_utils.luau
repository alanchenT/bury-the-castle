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

return table_utils
