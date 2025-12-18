local instances = require("../instances")
local player_records = require("./player_records")

type PlayerRecord = player_records.Identity

local function server_handshake(player_record: PlayerRecord)
	-- Unnecessary check
	if not player_record.player_instance then
		return
	end

	instances.handshake_event.OnServerEvent:Once(function(player: Player, received_id: number)
		if player_record.id == received_id then
			player_record.completed_handshake = true
		else -- Failed the handshake
			player:Kick("Failed handshake")
		end
	end)
	instances.handshake_event:FireClient(player_record.player_instance, player_record.id)
end

return server_handshake
