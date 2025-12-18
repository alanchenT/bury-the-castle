local FP_EPSILON = 1e-4
local CFRAME_EPSILON = 1e-3

@native
local function are_vectors_close(a: Vector3, b: Vector3): boolean
	local difference = a - b
	return math.abs(difference.X) < FP_EPSILON
		or math.abs(difference.Y) < FP_EPSILON
		or math.abs(difference.Z) < FP_EPSILON
end

local function are_tables_close(tbl1: any, tbl2: any): boolean
	if tbl1 == tbl2 then
		return true
	elseif type(tbl1) == "table" and type(tbl2) == "table" then
		for key1, value1 in tbl1 do
			local value2 = tbl2[key1]

			if value2 == nil then
				return false
			elseif value1 ~= value2 then
				if type(value1) == "table" and type(value2) == "table" then
					if not are_tables_close(value1, value2) then
						return false
					end
				else
					return false
				end
			end
		end

		-- Check for missing keys in tbl1
		for key2 in tbl2 do
			if tbl1[key2] == nil then
				return false
			end
		end

		return true
	end

	return false
end

-- True if the data are close enough
@native
local function is_close(a: any, b: any): boolean
	if type(a) == "number" then
		return math.abs(a - b) < FP_EPSILON
	elseif type(a) == "table" then
		return are_tables_close(a, b)
	elseif typeof(a) == "Vector3" then
		return are_vectors_close(a, b)
	elseif typeof(a) == "CFrame" then
		return a:FuzzyEq(b, CFRAME_EPSILON)
	end

	return a == b
end

return is_close
