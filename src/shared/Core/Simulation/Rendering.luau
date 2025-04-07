local RunService = game:GetService("RunService")

local Types = require("@Types")
local Client = require("./Client")
local Globals = require("@Shared/Globals")
local ModelUtilities = require("@Utilities/ModelUtilities")
local SnapshotBuffer = require("./SnapshotBuffer")

local RenderedModels = Instance.new("Folder")
RenderedModels.Name = "RenderedModels"
RenderedModels.Parent = workspace

type Entity = Types.Entity
type Snapshot = SnapshotBuffer.Snapshot

local networkedEntitiesSnapshotBuffer = Client.NetworkedEntitiesSnapshotBuffer
local networkedEntities = Client.NetworkedEntities

local interpolatedEntities: { Entity } = {}
local entityModels: { Model } = {}

local bulkMovePartList: { BasePart } = {}
local bulkMoveCFrameList: { CFrame } = {}

local function interpolateServerEntities(pastSnapshot: Snapshot, targetSnapshot: Snapshot, alpha: number)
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

		if goalEntity and goalEntity.Interpolator then
			interpolatedEntities[id] = goalEntity.Interpolator.Interpolate(pastEntity, goalEntity, alpha)
		end
	end

	--[[
	for id, goalEntity in goalEntityTable do
		local pastEntity = pastEntityTable[id] :: Entity?

		if goalEntity.Render and (pastEntity and pastEntity.ClassName == goalEntity.ClassName) and entityModels[id] then
			goalEntity:Render(pastEntity, entityModels[id])
		end
	end
    ]]
end

local function cullEntityModels()
	for id, model in entityModels do
		if not interpolatedEntities[id] then
			model:Destroy()
			interpolatedEntities[id] = nil
			entityModels[id] = nil
		end
	end
end

local function updateEntityModels()
	for id, entity in interpolatedEntities do
		local interpolator = entity.Interpolator

		if not interpolator then
			continue
		end

		local modelFields = interpolator.Models

		for fieldName in modelFields do
			entityModels[id] = (networkedEntities[id] :: any)[fieldName]
		end
	end
end

local function getEntityPosition(entity: any): Vector3
	local cFrame = entity.CFrame :: CFrame?

	if cFrame then
		return cFrame.Position
	end

	local position = entity.Position :: Vector3?

	return position or Vector3.zero
end

local function prepareBulkMoveEntityList()
	for id, model in entityModels do
		local entity = interpolatedEntities[id]

		local primaryPart = model.PrimaryPart :: BasePart
		primaryPart.Anchored = true

		table.insert(bulkMovePartList, primaryPart)

		-- TODO: Welds and orientation

		local position = getEntityPosition(entity)

		-- ??
		local offset = Vector3.zero

		table.insert(bulkMoveCFrameList, CFrame.new(position + offset))
	end
end

local function bulkMove()
	workspace:BulkMoveTo(bulkMovePartList, bulkMoveCFrameList, Enum.BulkMoveMode.FireCFrameChanged)

	table.clear(bulkMovePartList)
	table.clear(bulkMoveCFrameList)
end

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
end)

return nil
