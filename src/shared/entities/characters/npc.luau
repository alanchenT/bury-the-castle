local engine = require("@engine")
local dt = engine.dt
local character = require("./character")

local npc = {
	class_name = "npc",

	is_a = {
		character = true,
	},

	data_table = character.data_table,
}
npc.__index = npc

export type Identity = character.Identity

function npc.new(): Identity
	local self = engine.set_class(character.new(), npc) :: Identity

	return self
end

function npc.init(self: Identity)
	character.init(self)
end

function npc.update(self: Identity)
	character.update(self)
end

function npc.client_update(self: Identity)
	character.client_update(self)
end

function npc.destroy(self: Identity)
	character.destroy(self)
end

return npc
