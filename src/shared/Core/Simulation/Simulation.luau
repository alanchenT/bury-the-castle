--!native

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
	Init: () -> (),
	Insert: (entity: any) -> (),
	Remove: (entity: any) -> (),
	PlayerRecords: { [Player]: PlayerRecord },

	CurrentTick: () -> number,
	CurrentTime: () -> number,
	GetPlayerRecord: (player: Player?) -> PlayerRecord,
	GetPlayerId: (player: Player?) -> number,
	IsOwnedByPlayer: (entity: any, playerId: number?) -> boolean,
	FromId: (id: number) -> Entity,
	GetPlayerRecordFromCharacter: (character: Model) -> PlayerRecord?,
}

local module = if IS_SERVER then require("./Server") else require("./Client")

local Simulation = {}

Simulation.LocalEntities = module.LocalEntities
Simulation.NetworkedEntities = module.NetworkedEntities
Simulation.Init = module.Init
Simulation.PlayerRecords = module.PlayerRecords
Simulation.Insert = module.Insert
Simulation.Remove = module.Remove

function Simulation.CurrentTick(): number
	return module.CurrentTick
end

function Simulation.CurrentTime(): number
	return module.CurrentTime
end

-- Pass in no argument on the client to get the local player record
function Simulation.GetPlayerRecord(player: Player?): PlayerRecord
	if player then
		return Simulation.PlayerRecords[player]
	end

	return Simulation.PlayerRecords[Players.LocalPlayer]
end

function Simulation.GetPlayerId(player: Player?): number
	if player then
		return Simulation.PlayerRecords[player].PlayerId
	end

	return Simulation.PlayerRecords[Players.LocalPlayer].PlayerId
end

function Simulation.IsOwnedByPlayer(entity: any, playerId: number?): boolean
	if playerId then
		return entity.PlayerId == playerId
	end

	-- Client-side comparison
	return Simulation.GetPlayerRecord().PlayerId == entity.PlayerId
end

function Simulation.FromId(id: number): Entity
	return Simulation.NetworkedEntities[id]
end

function Simulation.GetPlayerRecordFromCharacter(character: Model): PlayerRecord?
	local player = Players:GetPlayerFromCharacter(character)

	if not player then
		return nil
	end

	return Simulation.PlayerRecords[player]
end

return Simulation :: Simulation
