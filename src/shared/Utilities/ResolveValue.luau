export type Value<T> = { Value: T }
export type Resolvable<T> = T | ((...any) -> T) | Value<T>

--[[
	Extracts the primitive from:

	1) A function returning the primitive type
	2) Any table containing the key "Value"
]]
return function<T>(resolvable: Resolvable<T>, ...: any): T
	if type(resolvable) == "function" then
		return resolvable(...)
	elseif type(resolvable) == "table" and resolvable.Value then -- Super dumb
		return resolvable.Value
	end

	return resolvable
end
