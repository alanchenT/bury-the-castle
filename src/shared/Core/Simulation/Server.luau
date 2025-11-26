--!native

local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Types = require("@Types")
local Globals = require("@Shared/Globals")
local SnapshotBuffer = require("./SnapshotBuffer")
local Shared = require("./Shared")
local PlayerRecord = require("./PlayerRecord")
local NetworkSend = require("./NetworkSend")

local CommandEvent = ReplicatedStorage:WaitForChild("CommandEvent") :: UnreliableRemoteEvent

type Entity = Types.Entity
type PlayerRecord = PlayerRecord.PlayerRecord

local networkedEntityTable = {}
local networkedEntityIds = Shared.IdAllocator(Globals.MAX_NETWORKED_ENTITIES)
local networkedEntitySnapshotBuffer = SnapshotBuffer.new()

local localEntityTable = {}
local localEntityIds = Shared.IdAllocator(Globals.MAX_LOCAL_ENTITIES)

local playerRecords: { [number]: PlayerRecord } = {}

local Server = {
	CurrentTime = workspace:GetServerTimeNow(),
	CurrentTick = 0,
	NextTickTime = workspace:GetServerTimeNow(),

	NetworkedEntities = networkedEntityTable,
	NetworkedEntitiesSnapshotBuffer = networkedEntitySnapshotBuffer,

	LocalEntities = localEntityTable,

	PlayerRecords = playerRecords,
}

local function scheduleNextTickTime(currentTime: number)
	local ticksAhead = math.floor((currentTime - Server.NextTickTime) / Globals.DELTA_TIME) + 1
	Server.NextTickTime += ticksAhead * Globals.DELTA_TIME

	Server.CurrentTick += ticksAhead
end

local function receiveCommandBuffer(player: Player, commandBuffer: buffer): ()
	local playerId = player:GetAttribute("PlayerId") :: number
	playerRecords[playerId]:ReceiveCommandBuffer(commandBuffer)
end

local function main(): ()
	local currentTime = workspace:GetServerTimeNow()
	Server.CurrentTime = currentTime

	if currentTime < Server.NextTickTime then
		return
	end

	scheduleNextTickTime(currentTime)

	local oldestSnapshot = networkedEntitySnapshotBuffer:Oldest()
	if oldestSnapshot then
		for player, playerRecord in playerRecords do
			playerRecord:ProcessCommands(oldestSnapshot.Tick, Server.CurrentTick)
		end
	end

	Shared.Update(networkedEntityTable)
	Shared.Update(localEntityTable)

	local currentSnapshot = Shared.GenerateSnapshot(networkedEntityTable, Server.CurrentTick)
	networkedEntitySnapshotBuffer:Insert(currentSnapshot)

	networkedEntitySnapshotBuffer:RemoveExpired()

	NetworkSend.Generate(playerRecords, networkedEntitySnapshotBuffer, Server.CurrentTick, currentTime)
	NetworkSend.Dispatch()

	Shared.PostUpdate(networkedEntityTable)
	Shared.PostUpdate(localEntityTable)
end

function Server.Init(): ()
	CommandEvent.OnServerEvent:Connect(receiveCommandBuffer)
	RunService.PostSimulation:Connect(main)
end

function Server.PlayerAdded(player: Player): ()
	local playerRecord = PlayerRecord.new(player)
	playerRecords[playerRecord.PlayerId] = playerRecord
	NetworkSend.PlayerAdded(player, playerRecord.PlayerId)
end

function Server.PlayerRemoving(player: Player): ()
	local playerId = player:GetAttribute("PlayerId") :: number
	playerRecords[playerId] = nil
	NetworkSend.PlayerRemoving(playerId)
end

function Server.Insert(entity: any): ()
	local isLocal = entity.IsLocal

	if isLocal then
		local id = localEntityIds.Allocate()
		entity.Id = id
		localEntityTable[id] = entity
	else
		local id = networkedEntityIds.Allocate()
		entity.Id = id
		networkedEntityTable[id] = entity
	end

	entity.CreationTime = workspace:GetServerTimeNow()

	Shared.TagEntityInstances(entity)
	--[[
	if entity.Init then
		entity:Init()
	end
    ]]
end

function Server.Remove(entity: any): ()
	local id = entity.Id

	if entity.IsLocal then
		localEntityIds.Release(id)
		localEntityTable[id] = nil
	else
		networkedEntityIds.Release(id)
		networkedEntityTable[id] = nil
	end

	entity:Destroy()
end

return Server
