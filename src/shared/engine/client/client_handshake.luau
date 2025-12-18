local instances = require("../instances")
local world = require("../world")

local function client_handshake()
	instances.handshake_event.OnClientEvent:Once(function(player_id: number)
		instances.handshake_event:FireServer(player_id)
		print(`Player ID: {player_id}`)

		world.active = true
	end)
end

return client_handshake
