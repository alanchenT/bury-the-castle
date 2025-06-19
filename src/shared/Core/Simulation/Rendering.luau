local RunService = game:GetService("RunService")

local Types = require("@Types")
local Client = require("./Client")
local Globals = require("@Shared/Globals")
local ModelUtilities = require("@Utilities/ModelUtilities")
local SnapshotBuffer = require("./SnapshotBuffer")
local BaseEffect = require("@Shared/Effects/BaseEffect")
local Network = require("@Network/Network")

local RenderedModels = Instance.new("Folder")
RenderedModels.Name = "RenderedModels"
RenderedModels.Parent = workspace

type Entity = Types.Entity
type Snapshot = SnapshotBuffer.Snapshot
type EffectDefinition = BaseEffect.EffectDefinition
type BaseEffect = BaseEffect.BaseEffect

local effectEvent = Network.Event("Effect")

local networkedEntitiesSnapshotBuffer = Client.NetworkedEntitiesSnapshotBuffer
local networkedEntities = Client.NetworkedEntities

local interpolatedEntities: { Entity } = {}
local entityModels: { Model } = {}

local bulkMovePartList: { BasePart } = {}
local bulkMoveCFrameList: { CFrame } = {}

local queuedEffects: { EffectDefinition } = {}

local function interpolateServerEntities(pastSnapshot: Snapshot, targetSnapshot: Snapshot, alpha: number): ()
	local pastEntityTable = pastSnapshot.State :: { Entity }

	if not targetSnapshot then
		for id, pastEntity in pastEntityTable do
			interpolatedEntities[id] = pastEntity
		end

		return
	end

	local goalEntityTable = targetSnapshot.State :: { Entity }

	for id, pastEntity in pastEntityTable do
		local goalEntity = goalEntityTable[id] :: Entity?
		if not goalEntity then
			continue
		end

		local interpolator = goalEntity.Interpolator
		if goalEntity and interpolator then
			interpolatedEntities[id] = interpolator.Interpolate(pastEntity, goalEntity, alpha)
		end
	end
end

local function cullEntityModels(): ()
	for id, model in entityModels do
		if not interpolatedEntities[id] then
			model:Destroy()
			interpolatedEntities[id] = nil
			entityModels[id] = nil
		end
	end
end

local function updateEntityModels(): ()
	for id, entity in interpolatedEntities do
		local interpolator = entity.Interpolator

		if not interpolator then
			continue
		end

		local clientEntity = networkedEntities[id]

		if not clientEntity then
			entityModels[id] = nil
			continue
		end

		local modelFields = interpolator.Models

		-- No, this does not support multiple models
		for fieldName in modelFields do
			entityModels[id] = (clientEntity :: any)[fieldName]
		end
	end
end

local function getEntityCFrame(entity: any): CFrame
	local cFrame = entity.CFrame :: CFrame?

	if cFrame then
		return cFrame
	end

	local position = entity.Position :: Vector3?

	if position then
		return CFrame.new(position)
	end

	return CFrame.new()
end

local function getEntityPosition(entity: any): Vector3
	local cFrame = entity.CFrame :: CFrame?

	if cFrame then
		return cFrame.Position
	end

	local position = entity.Position :: Vector3?

	return position or Vector3.zero
end

local function prepareBulkMoveEntityList(): ()
	for id, model in entityModels do
		local entity = interpolatedEntities[id]

		local primaryPart = model.PrimaryPart :: BasePart
		primaryPart.Anchored = true
		primaryPart.CanCollide = false -- I don't know

		table.insert(bulkMovePartList, primaryPart)

		local cFrame = getEntityCFrame(entity)

		table.insert(bulkMoveCFrameList, cFrame)
	end
end

local function bulkMove(): ()
	workspace:BulkMoveTo(bulkMovePartList, bulkMoveCFrameList, Enum.BulkMoveMode.FireCFrameChanged)

	table.clear(bulkMovePartList)
	table.clear(bulkMoveCFrameList)
end

local function playQueuedEffects(): ()
	for i, effectDefinition in queuedEffects do
		BaseEffect.new(effectDefinition)
	end

	table.clear(queuedEffects)
end

effectEvent:Connect(function(effectDefinition: EffectDefinition)
	table.insert(queuedEffects, effectDefinition)
end)

RunService.PreRender:Connect(function(deltaTime: number)
	local timeToRender = workspace:GetServerTimeNow() - Globals.VIEW_INTERPOLATION_DELAY - Globals.NETWORK_DELTA_TIME

	local pastServerSnapshot, goalServerSnapshot = networkedEntitiesSnapshotBuffer:FromTime(timeToRender)

	if pastServerSnapshot == nil or goalServerSnapshot == nil then
		return
	end

	-- local subTickTime = workspace:GetServerTimeNow() - Client.PreviousTickTime

	local alpha = (timeToRender - pastServerSnapshot.CreationTime)
		/ (goalServerSnapshot.CreationTime - pastServerSnapshot.CreationTime)

	interpolateServerEntities(pastServerSnapshot, goalServerSnapshot, alpha)

	cullEntityModels()
	updateEntityModels()

	prepareBulkMoveEntityList()
	bulkMove()

	table.clear(interpolatedEntities)

	playQueuedEffects()
end)

local Rendering = {}

return Rendering
