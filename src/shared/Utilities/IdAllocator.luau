--!native

local IdAllocator = {}
IdAllocator.__index = IdAllocator

type Fields = {
	FreeIds: { number },
}

export type IdAllocator = setmetatable<Fields, { __index: typeof(IdAllocator) }>

function IdAllocator.Get(self: IdAllocator): number
	assert(#self.FreeIds > 0, `Maximum IDs allocated`)

	return table.remove(self.FreeIds, #self.FreeIds) :: number
end

function IdAllocator.Return(self: IdAllocator, id: number): ()
	table.insert(self.FreeIds, id)
end

function IdAllocator.Peek(self: IdAllocator): number?
	return self.FreeIds[#self.FreeIds]
end

function IdAllocator.IsFree(self: IdAllocator, id: number): boolean
	return table.find(self.FreeIds, id) ~= nil
end

local function new(size: number, alreadyAllocated: { [any]: any }?): IdAllocator
	local self = {
		FreeIds = table.create(size) :: { number },
	}
	setmetatable(self, IdAllocator)

	-- Backwards so that the first ID is 1
	for i = size, 1, -1 do
		if alreadyAllocated and (alreadyAllocated[i] or alreadyAllocated[tostring(i)]) then
			continue
		end

		table.insert(self.FreeIds, i)
	end

	return self
end

return {
	new = new,
}
