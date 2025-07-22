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

local clientOwnedEntities = {} :: { Entity }

local localEntityTable = {}
local localEntityIds = Shared.IdAllocator(Globals.MAX_LOCAL_ENTITIES)

local localPlayerRecord = PlayerRecord.new(Players.LocalPlayer)
local playerRecords = { [localPlayerRecord.PlayerId] = localPlayerRecord } -- For compatability with shared Simulation

-- This is dumb (true false)
local function clientUpdate(): ()
	for entityId, entity in networkedEntityTable do
		if entity.Updated then
			continue
		end

		if entity.ClientUpdate then
			entity:ClientUpdate()
		end

		entity.Updated = true :: false
	end

	-- Essentially the post update step
	for entityId, entity in networkedEntityTable do
		entity.Updated = false
	end
end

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

			-- Construct the entity
			if entityCopy.Init then
				entityCopy:Init()
			end

			Shared.TagEntityInstances(entityCopy)

			networkedEntityTable[entityId] = entityCopy

			if entityCopy.Proxy then
				entityCopy.Proxy.Receive(entity, entityCopy, playerId)
			end
		else -- Just copy over the fields
			updateEntity(previousClientSideEntity, entity, playerId)
		end
	end

	for entityId, entity in networkedEntityTable do
		-- Check entities that we own
		if entity.PlayerId then
			if not clientOwnedEntities[entityId] and entity.PlayerId == localPlayerRecord.PlayerId then
				clientOwnedEntities[entityId] = networkedEntityTable[entityId]
			elseif clientOwnedEntities[entityId] and entity.PlayerId ~= localPlayerRecord.PlayerId then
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

	local ticksAhead = math.floor((currentTime - Client.NextTickTime) / Globals.DELTA_TIME) + 1
	Client.NextTickTime += ticksAhead * Globals.DELTA_TIME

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

	localPlayerRecord:GenerateCommmand(localInputState:GetStates(), Client.CurrentTick, latestSnapshot.Tick)

	Shared.Update(localEntityTable)
	updateReplicatedWorldModels()
	clientUpdate()

	localInputState:Update() -- Update input after everything else

	networkedEntitySnapshotBuffer:RemoveExpired()

	localPlayerRecord:SendCommandsToServer()

	Shared.PostUpdate(localEntityTable)
end

local function setWorldModel(instance: Instance) end

function Client.Init(): ()
	SimulationEvent.OnClientEvent:Connect(receiveServerSnapshot)
	RunService.PostSimulation:Connect(main)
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
