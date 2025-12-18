local engine = require("@engine")
local dt = engine.dt

local item = {
	class_name = "item",
}
item.__index = item

export type Identity = setmetatable<{
	name: string,

	is_active: boolean,
}, typeof(item)>

function item.new()
	local self = {
		is_active = false,
	}
	setmetatable(self, item)

	return self
end

return item
