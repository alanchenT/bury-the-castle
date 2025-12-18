local engine = require("@engine")
local dt = engine.dt

type PlayerId = engine.PlayerId

local data_table = dt.new({
	name = dt.string,
	initial_cframe = dt.cframe,
	initial_velocity = dt.vec3,
	owned_by = dt.atom(dt.player_id),
})

local simulated_projectile = {}

return simulated_projectile
