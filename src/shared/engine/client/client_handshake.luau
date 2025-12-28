local types = require("@engine/types")
local instances = require("../instances")
local world = require("../world")

type PlayerId = types.PlayerId

local function client_handshake(): PlayerId
	local player_id: PlayerId = instances.handshake_event.OnClientEvent:Wait()

	instances.handshake_event:FireServer(player_id)
	print(`[Client Handshake]: Our player ID is {player_id}`)

	world.active = true

	return player_id
end

return client_handshake
