local RunService = game:GetService("RunService")
local Players = game:GetService("Players")

local IS_SERVER = RunService:IsServer()

local Types = require("@Types")
local PlayerRecord = require("./PlayerRecord")

type Entity = Types.Entity
export type PlayerRecord = PlayerRecord.PlayerRecord

-- This is dumb
type Simulation = {
	LocalEntities: { Entity },
	NetworkedEntities: { Entity },
	Insert: (entity: any) -> (),
	Remove: (entity: any) -> (),
	PlayerRecords: { [Player]: PlayerRecord },

	CurrentTick: () -> number,
	GetPlayerRecord: (player: Player?) -> PlayerRecord,
}

local module = if IS_SERVER then require("./Server") else require("./Client")

local Simulation = {}

Simulation.LocalEntities = module.LocalEntities
Simulation.NetworkedEntities = module.NetworkedEntities
Simulation.PlayerRecords = module.PlayerRecords
Simulation.Insert = module.Insert
Simulation.Remove = module.Remove

function Simulation.CurrentTick(): number
	return module.CurrentTick
end

-- Pass in no argument on the client to get the local player record
function Simulation.GetPlayerRecord(player: Player?): PlayerRecord
	if player then
		return Simulation.PlayerRecords[player]
	end

	return Simulation.PlayerRecords[Players.LocalPlayer]
end

return Simulation :: Simulation
