local engine = require("@engine")
local dt = engine.dt

local npc = {
	class_name = "npc",
	data_table = dt.new({
		cframe = dt.cframe,
		look_pitch = dt.f32,
		look_yaw = dt.f32,
	}),
}
npc.__index = npc

export type Npc = setmetatable<{
	cframe: CFrame,
	look_pitch: number,
	look_yaw: number,
}, typeof(npc)>

function npc.new(): Npc
	local self = {
		cframe = CFrame.identity,
		look_pitch = 0,
		look_yaw = 0,
	}
	setmetatable(self, npc)

	return self
end

function npc.update(self: Npc) end

function npc.client_update(self: Npc) end

function npc.destroy(self: Npc) end

return npc
