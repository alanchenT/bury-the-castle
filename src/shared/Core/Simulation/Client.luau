local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Types = require("@Types")
local Input = require("@Client/Input")
local Globals = require("@Shared/Globals")
local SnapshotBuffer = require("./SnapshotBuffer")
local Shared = require("./Shared")
local PlayerRecord = require("./PlayerRecord")
local NetworkReceive = require("./NetworkReceive")
local TableUtilities = require("@Utilities/TableUtilities")

local SimulationEvent = ReplicatedStorage:WaitForChild("SimulationEvent") :: UnreliableRemoteEvent
local ReplicatedEntityModels = workspace:WaitForChild("ReplicatedEntityModels") :: Folder

type Entity = Types.Entity
type PlayerRecord = PlayerRecord.PlayerRecord

local localInputState = Input.InputState

-- Server only entities
local networkedEntityTable = {} :: { Entity }
local networkedEntitySnapshotBuffer = SnapshotBuffer.new() -- For interpolation
local persistentNetworkedEntitySnapshotBuffer = SnapshotBuffer.new() -- For keeping track of new/deleted entities

local predictedEntityTable = {} :: { Entity }
local predictedEntitySnapshotBuffer = SnapshotBuffer.new()

local clientOwnedEntities = {} :: { Entity }

local localEntityTable = {}
local localEntityIds = Shared.IdAllocator(Globals.MAX_LOCAL_ENTITIES)

local localPlayerRecord = PlayerRecord.new(Players.LocalPlayer)
local playerRecords = { [localPlayerRecord.PlayerId] = localPlayerRecord } -- For compatability with shared Simulation

local isResimulating = false

local function updateEntity(old: any, new: any, playerId: number): ()
	local proxy = old.Proxy
	if proxy then
		proxy.Receive(new, old, playerId)
	end

	for key, value in new do
		if proxy and proxy.Fields[key] then
			continue
		end

		old[key] = value
	end
end

local function checkMisprediction(predicted: Entity, serverEntity: Entity): boolean
	local predictionData = predicted.PredictionData

	if not predictionData then
		return false
	end

	return predictionData.Compare(predicted, serverEntity)
end

local function resimulate(): ()
	local clientSnapshots = predictedEntitySnapshotBuffer.Snapshots
	if #clientSnapshots == 0 then
		return
	end

	local latestAppliedCommandId = localPlayerRecord.LatestAppliedCommandId
	if latestAppliedCommandId <= 0 then
		return
	end

	local mispredicted = false
	local snapshotId = -1

	for i, snapshot in clientSnapshots do
		if not snapshot.Command then
			continue
		end

		local commandId = snapshot.Command.Id
		if commandId ~= latestAppliedCommandId then
			continue
		end

		snapshotId = i

		for id, localEntity in snapshot.State do
			local serverCopy = networkedEntityTable[id]
			if not serverCopy then
				continue
			end

			if checkMisprediction(localEntity, serverCopy) then
				mispredicted = true
				break
			end
		end

		break
	end

	if snapshotId < 0 then
		return
	end

	if mispredicted then
		isResimulating = true

		local latestSnapshot = networkedEntitySnapshotBuffer:Latest()
		if not latestSnapshot then
			return
		end

		local latestServerEntities = latestSnapshot.State
		for id, clientEntity in predictedEntityTable do
			local serverEntity = latestServerEntities[id]

			if serverEntity then -- Copy over predicted fields (no smoothing, probably ever)
				updateEntity(clientEntity, serverEntity, localPlayerRecord.PlayerId)
			end
		end

		for i = snapshotId + 1, #clientSnapshots do
			local snapshot = clientSnapshots[i]

			if snapshot.Command then
				localPlayerRecord.LatestCommand = snapshot.Command
			end

			Shared.Update(predictedEntityTable)
			Shared.PostUpdate(predictedEntityTable)

			clientSnapshots[i].State = Shared.CopyEntityStates(predictedEntityTable)
		end

		isResimulating = false
	end

	-- -- Keep at least 10 snapshots around for interpolation
	-- if #clientSnapshots > 10 then
	-- 	for i = 1, math.clamp(snapshotId, 1, #clientSnapshots - 10) do
	-- 		predictedHistoryBuffer.RemoveOldest()
	-- 	end
	-- end
end

local function clientUpdate(): ()
	for entityId, entity in networkedEntityTable do
		if entity.Updated then
			continue
		end

		if entity.ClientUpdate then
			entity:ClientUpdate()
		end

		entity.Updated = true
	end

	-- Essentially the post update step
	for entityId, entity in networkedEntityTable do
		entity.Updated = false
	end
end

local function updateNetworkedEntities(newEntities: { Entity }, comparisonTick: number?): ()
	local playerId = localPlayerRecord.PlayerId

	local comparisonSnapshot = if comparisonTick
		then persistentNetworkedEntitySnapshotBuffer:FromTick(comparisonTick)
		else nil

	local comparisonState = if comparisonSnapshot then comparisonSnapshot.State else nil

	for entityId, clientSideEntity in networkedEntityTable do
		local newEntity = newEntities[entityId] :: Entity?
		local oldEntity = if comparisonState then comparisonState[entityId] else nil

		-- The entity data is now nil or a new entity has taken its place
		if not newEntity or (oldEntity and newEntity ~= oldEntity) then
			clientSideEntity:Destroy()
			networkedEntityTable[entityId] = nil
			predictedEntityTable[entityId] = nil
		end
	end

	for entityId, entity in newEntities do
		local previousClientSideEntity = networkedEntityTable[entityId] :: Entity?

		-- Make a copy to run our client-side functions on
		if not previousClientSideEntity then
			local entityCopy = TableUtilities.DeepCopy(entity)
			entityCopy.Id = entityId -- The copy doesn't come with the ID!
			entityCopy.CreationTime = workspace:GetServerTimeNow()

			setmetatable(entityCopy, getmetatable(entity :: any))

			if entityCopy.Proxy then
				entityCopy.Proxy.Receive(entity, entityCopy, playerId)
			end

			-- Construct the entity
			if entityCopy.Init then
				entityCopy:Init()
			end

			Shared.TagEntityInstances(entityCopy)

			networkedEntityTable[entityId] = entityCopy
		else -- Just copy over the fields
			updateEntity(previousClientSideEntity, entity, playerId)
		end
	end

	for entityId, entity in networkedEntityTable do
		-- Check entities that we own
		if entity.PlayerId then
			if not clientOwnedEntities[entityId] and entity.PlayerId == localPlayerRecord.PlayerId then
				clientOwnedEntities[entityId] = networkedEntityTable[entityId]

				if clientOwnedEntities[entityId].PredictionData then
					predictedEntityTable[entityId] = networkedEntityTable[entityId]
				end
			elseif clientOwnedEntities[entityId] and entity.PlayerId ~= localPlayerRecord.PlayerId then
				if predictedEntityTable[entityId] then -- Locally destroy
					predictedEntityTable[entityId]:Destroy()
					predictedEntityTable[entityId] = nil
				end

				clientOwnedEntities[entityId] = nil
			end
		end
	end
end

local function receiveServerSnapshot(b: buffer): ()
	local metadata, serverState = NetworkReceive.Build(b, persistentNetworkedEntitySnapshotBuffer)

	if not serverState then
		return
	end

	persistentNetworkedEntitySnapshotBuffer:Insert({
		CreationTime = metadata.ServerTime,
		Tick = metadata.ServerTick,
		State = serverState,
		-- ReceiveTime = workspace:GetServerTimeNow(),
	})

	local stateCopy = TableUtilities.DeepCopy(serverState)

	networkedEntitySnapshotBuffer:Insert({
		CreationTime = metadata.ServerTime,
		Tick = metadata.ServerTick,
		State = stateCopy,
	})

	updateNetworkedEntities(serverState, metadata.ComparisonTick)
end

--[[
    For entities with shared world models (i.e. characters (because it's too hard)), we have to check under the ReplicatedEntityModels folder
    to find their model and set the WorldModel field (because I'm not adding Instance as a protocol field)
]]
local function updateReplicatedWorldModels()
	for i, model: Model in ReplicatedEntityModels:GetChildren() do
		local entityId = model:GetAttribute("EntityId") :: number?
		if not entityId then
			continue
		end

		local entity = networkedEntityTable[entityId]

		if not entity then -- It's possible that the model replicates before the entity
			continue
		end

		if not entity.WorldModel then
			entity.WorldModel = model :: any -- This is dumb
		end
	end
end

local Client = {
	CurrentTime = workspace:GetServerTimeNow(),
	CurrentTick = 0,
	PreviousTickTime = -1,
	NextTickTime = workspace:GetServerTimeNow(),

	NetworkedEntities = networkedEntityTable,
	NetworkedEntitiesSnapshotBuffer = networkedEntitySnapshotBuffer,

	ClientOwnedEntities = clientOwnedEntities,

	LocalEntities = localEntityTable,
	PlayerRecords = playerRecords,
}

local function main(): ()
	local currentTime = workspace:GetServerTimeNow()
	Client.CurrentTime = currentTime

	if currentTime < Client.NextTickTime then
		return
	end

	Client.PreviousTickTime = Client.NextTickTime

	local ticksAhead = math.floor((currentTime - Client.NextTickTime) * Globals.UPDATE_RATE) + 1
	Client.NextTickTime += ticksAhead * 1 / Globals.UPDATE_RATE

	if not localPlayerRecord then
		warn("No local player record")
		return
	end

	local latestSnapshot = networkedEntitySnapshotBuffer:Latest()

	if not latestSnapshot then
		return
	end

	local newTick = latestSnapshot.Tick
		+ math.floor(
			(currentTime - latestSnapshot.CreationTime - Globals.VIEW_INTERPOLATION_DELAY) / Globals.DELTA_TIME
		)

	if Client.CurrentTick < newTick then
		Client.CurrentTick = newTick -- Catch up if we're behind
	elseif Client.CurrentTick == newTick then
		Client.CurrentTick += 1 -- We're about even, so keep going
	end

	resimulate()

	localPlayerRecord:GenerateCommmand(localInputState:GetStates(), Client.CurrentTick, latestSnapshot.Tick)

	Shared.Update(localEntityTable)
	updateReplicatedWorldModels()
	clientUpdate()

	Shared.Update(predictedEntityTable)
	Shared.PostUpdate(predictedEntityTable)

	localInputState:Update() -- Update input after everything else

	networkedEntitySnapshotBuffer:RemoveExpired()
	persistentNetworkedEntitySnapshotBuffer:RemoveExpired()

	localPlayerRecord:SendCommandsToServer()

	Shared.PostUpdate(localEntityTable)
end

function Client.Init(): ()
	SimulationEvent.OnClientEvent:Connect(receiveServerSnapshot)

	RunService.PostSimulation:Connect(function(deltaTime: number)
		Globals.DELTA_TIME = deltaTime
		main()
	end)
end

function Client.Insert(entity: Entity): ()
	local isLocal = entity.IsLocal

	if isLocal then
		local id = localEntityIds.Allocate()
		entity.Id = id
		localEntityTable[id] = entity
	end

	Shared.TagEntityInstances(entity)
end

function Client.Remove(entity: Entity): ()
	local id = entity.Id

	if entity.IsLocal then
		localEntityIds.Release(id)
		localEntityTable[id] = nil
	end

	entity:Destroy()
end

function Client.GetOwnedEntityOfClass(className: string): Entity?
	for id, entity in clientOwnedEntities do
		if entity.ClassName == className then
			return entity
		end
	end

	return nil
end

return Client
