local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Types = require("@Types")
local Globals = require("@Shared/Globals")
local SnapshotBuffer = require("./SnapshotBuffer")
local Shared = require("./Shared")
local PlayerRecord = require("./PlayerRecord")
local NetworkReceive = require("./NetworkReceive")

local SimulationEvent = ReplicatedStorage:WaitForChild("SimulationEvent") :: UnreliableRemoteEvent

type Entity = Types.Entity

-- Server only entities
local networkedEntityTable = {}
local networkedEntitySnapshotBuffer = SnapshotBuffer.new()

local localEntityTable = {}

local localPlayerRecord = PlayerRecord.new(Players.LocalPlayer)

local Client = {
	CurrentTick = 0,
	PreviousTickTime = -1,
	NextTickTime = workspace:GetServerTimeNow(),

	NetworkedEntities = networkedEntityTable,
	NetworkedEntitiesSnapshotBuffer = networkedEntitySnapshotBuffer,

	LocalEntities = localEntityTable,
}

SimulationEvent.OnClientEvent:Connect(function(b: buffer)
	local metadata, serverState = NetworkReceive.Build(b, networkedEntitySnapshotBuffer)

	if not serverState then
		return
	end

	local serverSnapshot = {
		CreationTime = metadata.ServerTime,
		Tick = metadata.ServerTick,
		State = serverState,
		ReceiveTime = workspace:GetServerTimeNow(),
	}

	networkedEntitySnapshotBuffer:Insert(serverSnapshot)
end)

RunService.PostSimulation:Connect(function(deltaTime: number)
	local currentTime = workspace:GetServerTimeNow()
	if currentTime < Client.NextTickTime then
		return
	end

	Client.PreviousTickTime = Client.NextTickTime

	local ticksAhead = math.floor((currentTime - Client.NextTickTime) / Globals.DELTA_TIME) + 1
	Client.NextTickTime += ticksAhead * Globals.DELTA_TIME

	if ticksAhead > 5 then
		warn(`Client lag: {ticksAhead}`)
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

	localPlayerRecord:GenerateCommmand(Client.CurrentTick, latestSnapshot.Tick)

	Shared.Update(localEntityTable)

	networkedEntitySnapshotBuffer:RemoveExpired()

	localPlayerRecord:SendCommandsToServer()

	Shared.PostUpdate(localEntityTable)
end)

function Client.Insert(entity: Entity) end

function Client.Remove(entity: Entity) end

return Client
