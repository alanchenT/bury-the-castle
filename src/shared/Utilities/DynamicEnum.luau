--[[
    TODO: Find a better name for this

    Associates strings with numbers, so that strings can be more efficiently
    transmitted across the network as numbers.
]]

local DEFAULT_CAPACITY = 256
local REUSE_DELAY_SECONDS = 2

local DynamicEnum = {}
DynamicEnum.__index = DynamicEnum

type Fields = {
	Capacity: number,

	ItemToIdMap: { [string]: number },
	IdToItemMap: { [number]: string },

	AvailableIds: { number },
}

export type DynamicEnum = setmetatable<Fields, { __index: typeof(DynamicEnum) }>

function DynamicEnum.GetId(self: DynamicEnum, item: string): number
	return self.ItemToIdMap[item]
end

function DynamicEnum.GetItem(self: DynamicEnum, id: number): string
	return self.IdToItemMap[id]
end

function DynamicEnum.Add(self: DynamicEnum, item: string): ()
	if self.ItemToIdMap[item] ~= nil then
		return
	end

	local id = table.remove(self.AvailableIds, #self.AvailableIds)
	assert(id, `Ran out of IDs`)

	self.ItemToIdMap[item] = id
	self.IdToItemMap[id] = item
end

function DynamicEnum.AddFromList(self: DynamicEnum, items: { string }): ()
	for i, item in items do
		self:Add(item)
	end
end

function DynamicEnum.Remove(self: DynamicEnum, item: string): ()
	local id = self.ItemToIdMap[item]

	if id == nil then
		return
	end

	self.ItemToIdMap[item] = nil
	self.IdToItemMap[id] = nil

	--[[ 
        This looks pretty dumb, but ids shouldn't be immediately replaced

        If "Apple" is 5, and we replace "Apple" with "Orange" by removing "Apple"
        and adding "Orange," "Orange" will be assigned 5.

        Actually, I don't know what the hell I'm talking about
    ]]
	task.delay(REUSE_DELAY_SECONDS, table.insert, self.AvailableIds, id)
end

function DynamicEnum.RemoveById(self: DynamicEnum, id: number): ()
	self:Remove(self.IdToItemMap[id])
end

local function new(maxItems: number?): DynamicEnum
	local capacity = maxItems or DEFAULT_CAPACITY

	local self = {
		Capacity = capacity,

		ItemToIdMap = {},
		IdToItemMap = {},

		AvailableIds = table.create(capacity) :: { number },
	}
	setmetatable(self, DynamicEnum)

	for i = 1, capacity do
		table.insert(self.AvailableIds, i)
	end

	return self
end

return {
	new = new,
}
