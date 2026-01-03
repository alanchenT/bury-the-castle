local types = require("../types")
local constants = require("../constants")
local world = require("../world")

type Tick = types.Tick

local last_resync_time = os.clock()
local resync_need = 0

local function resync(latest_server_update_tick: Tick, latest_server_update_time: number)
	local client_time = (world.tick * constants.DELTA_TIME) + world.subtick_time
	local expected_time = (latest_server_update_tick * constants.DELTA_TIME) - constants.INTERPOLATION_DELAY
	local jitter = expected_time - client_time

	if math.abs(jitter) > constants.RESYNC_THRESHOLD or not world.active then
		resync_need += 0.25
	else
		resync_need -= 0.125
	end

	resync_need = math.clamp(resync_need, 0, 1)

	if resync_need >= 1 then
		last_resync_time = os.clock()
		local rollbackTicks = math.floor(constants.INTERPOLATION_DELAY / constants.DELTA_TIME)
		local rollbackTime = constants.INTERPOLATION_DELAY - (rollbackTicks * constants.DELTA_TIME)

		world.tick = latest_server_update_tick - rollbackTicks - 1
		world.next_tick_time = latest_server_update_time + rollbackTime
		world.last_tick_time = latest_server_update_time
	end
end

return resync
