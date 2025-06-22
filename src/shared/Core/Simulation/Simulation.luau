--!native
local Players = game:GetService("Players")

local Types = require("@Types")
local RunContext = require("@Shared/RunContext")
local Globals = require("@Shared/Globals")
local PlayerRecord = require("./PlayerRecord")
local SnapshotBuffer = require("./SnapshotBuffer")

type Entity = Types.Entity
type SnapshotBuffer = SnapshotBuffer.SnapshotBuffer
type Command = PlayerRecord.Command

export type PlayerRecord = PlayerRecord.PlayerRecord

-- This is dumb
type Simulation = {
	LocalEntities: { Entity },
	NetworkedEntities: { Entity },
	NetworkedEntitiesSnapshotBuffer: SnapshotBuffer,

	Init: () -> (),
	Insert: (entity: any) -> (),
	Remove: (entity: any) -> (),
	PlayerRecords: { [number]: PlayerRecord },

	CurrentTick: () -> number,
	CurrentTime: () -> number,
	GetPlayerRecord: (player: Player?) -> PlayerRecord,
	CreateBotPlayerRecord: () -> PlayerRecord,
	RemoveBot: (playerRecord: PlayerRecord) -> (),
	GetPlayerId: (player: Player?) -> number,
	GetPlayer: (playerId: number) -> Player,
	IsOwnedByPlayer: (entity: any, playerId: number?) -> boolean,
	FromId: (id: number) -> Entity,
	GetId: (entity: any) -> number,
	GetPlayerRecordFromCharacter: (character: Model) -> PlayerRecord?,
	GetEntityIdFromPart: (part: BasePart) -> number?,
	GetEntityIdsFromPartList: (partList: { BasePart }) -> { [number]: true },

	CreateRewoundModels: (entities: { any }) -> { Model },
	Rewind: (command: Command, filter: ((entity: any) -> boolean)?, playerRecord: PlayerRecord?) -> { any }?,
	EndRewind: () -> (),
}

local RewindFolder = Instance.new("Folder")
RewindFolder.Name = "Rewind"

if RunContext.IsServer then
	RewindFolder.Parent = workspace.CurrentCamera
else
	RewindFolder.Parent = workspace
end

local module = if RunContext.IsServer then require("./Server") else require("./Client")

local Simulation = {}

Simulation.LocalEntities = module.LocalEntities
Simulation.NetworkedEntities = module.NetworkedEntities
Simulation.NetworkedEntitiesSnapshotBuffer = module.NetworkedEntitiesSnapshotBuffer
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
		local playerId = Simulation.GetPlayerId(player)
		return Simulation.PlayerRecords[playerId]
	end

	local _, playerRecord = next(Simulation.PlayerRecords)
	return playerRecord
end

function Simulation.CreateBotPlayerRecord(): PlayerRecord
	local botRecord = PlayerRecord.new()
	Simulation.PlayerRecords[botRecord.PlayerId] = botRecord
	return botRecord
end

function Simulation.RemoveBot(playerRecord: PlayerRecord): ()
	Simulation.PlayerRecords[playerRecord.PlayerId] = nil
end

function Simulation.GetPlayerId(player: Player?): number
	if player then
		return player:GetAttribute("PlayerId") :: number
	end

	-- Client side (what a hack!)
	local playerId = next(Simulation.PlayerRecords) :: number
	return playerId
end

function Simulation.GetPlayer(playerId: number): Player
	return Simulation.PlayerRecords[playerId].Player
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

function Simulation.GetId(entity: any): number
	return entity.Id
end

function Simulation.GetPlayerRecordFromCharacter(character: Model): PlayerRecord?
	local entityId = character:GetAttribute("EntityId") :: number?
	if not entityId then
		return nil
	end

	local entity = Simulation.FromId(entityId)

	if entity and entity.PlayerId then
		return Simulation.PlayerRecords[entity.PlayerId]
	end

	return nil
end

function Simulation.GetEntityIdFromPart(part: BasePart): number?
	local modelAncestor = part:FindFirstAncestorWhichIsA("Model")

	if not modelAncestor then
		return nil
	end

	local entityId = modelAncestor:GetAttribute("EntityId") :: number?

	return entityId
end

function Simulation.GetEntityIdsFromPartList(partList: { BasePart }): { [number]: true }
	local entities = {}

	for i, part in partList do
		local entityId = Simulation.GetEntityIdFromPart(part)

		if not entityId or entities[entityId] then
			continue
		end

		entities[entityId] = true
	end

	return entities
end

function Simulation.CreateRewoundModels(entities: { any }): { Model }
	local rewoundModels = {}

	for id, entity in entities do
		local instanceKeys = entity.InstanceKeys

		if not instanceKeys then
			continue
		end

		for key in instanceKeys do
			local instance = entity[key] :: Instance

			if not instance:IsA("Model") or instance.Parent == nil then
				continue
			end

			local clone = instance:Clone()
			local primaryPart = clone.PrimaryPart

			-- The entity's probably been destroyed
			if not primaryPart then
				clone:Destroy()
				continue
			end

			primaryPart.Anchored = true
			primaryPart.CanQuery = true
			primaryPart.CanCollide = false

			-- Yeah, this is real dumb
			if entity.CFrame then
				primaryPart.CFrame = entity.CFrame
			end

			if entity.Position then
				primaryPart.Position = entity.Position
			end

			-- Must especially destroy welds because welded assemblies will have infinite mass otherwise
			for i, descendant in clone:GetDescendants() do
				if descendant:IsA("Constraint") or descendant:IsA("WeldConstraint") then
					descendant:Destroy()
				end
			end

			clone.Parent = RewindFolder

			table.insert(rewoundModels, clone)
		end
	end

	return rewoundModels
end

function Simulation.Rewind(command: Command, filter: ((entity: any) -> boolean)?, playerRecord: PlayerRecord): { any }?
	local snapshotBuffer = Simulation.NetworkedEntitiesSnapshotBuffer

	if not RunContext.IsServer then
		return nil
	end

	local clientTick = command.ClientTick
	if clientTick < 0 then
		clientTick = Simulation.CurrentTick()
	end

	local snapshot = snapshotBuffer:FromTick(clientTick)

	local latency = if command.CreationTime < 0 or not snapshot then 0 else command.CreationTime - snapshot.CreationTime

	local interpolationDelay = playerRecord.ViewInterpolationDelay

	local commandExecutionTime = workspace:GetServerTimeNow() - latency - interpolationDelay

	local past, present = snapshotBuffer:FromTime(commandExecutionTime)
	if not past or not present then
		warn("Unable to rewind simulation")
		return nil
	end

	local pastState = {} :: { Entity }
	local presentState = {} :: { Entity }

	for id, pastEntity in past.State do
		if not filter or (filter and filter(pastEntity)) then
			local presentEntity = present.State[id]

			-- Don't include entities that stopped existing
			if not presentEntity then
				continue
			end

			-- Changed entity identity. Still doesn't count
			if presentEntity.ClassName ~= pastEntity.ClassName then
				continue
			end

			presentState[id] = presentEntity
			pastState[id] = pastEntity
		end
	end

	local alpha = (commandExecutionTime - past.CreationTime) / (present.CreationTime - past.CreationTime)

	local interpolatedState = {}
	for id, pastEntity in pastState do
		if pastEntity.Interpolator then
			interpolatedState[id] = pastEntity.Interpolator.Interpolate(pastEntity, presentState[id], alpha)
		else
			interpolatedState[id] = pastEntity
		end
	end

	return interpolatedState
end

function Simulation.EndRewind(): ()
	for i, model in RewindFolder:GetChildren() do
		model:Destroy()
	end
end

return Simulation :: Simulation
