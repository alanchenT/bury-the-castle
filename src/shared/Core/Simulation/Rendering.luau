local RunService = game:GetService("RunService")

local Types = require("@Types")
local Client = require("./Client")
local Entity = require("./Entity")
local Globals = require("@Shared/Globals")
local ModelUtilities = require("@Utilities/ModelUtilities")
local SnapshotBuffer = require("./SnapshotBuffer")

local RenderedModels = Instance.new("Folder")
RenderedModels.Name = "RenderedModels"
RenderedModels.Parent = workspace

type Entity = Types.Entity
type Snapshot = SnapshotBuffer.Snapshot

local networkedEntitiesSnapshotBuffer = Client.NetworkedEntitiesSnapshotBuffer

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
		if goalEntity then
			interpolatedEntities[id] = Entity.Interpolate(pastEntity, goalEntity, alpha)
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
		local currentEntityModel = entityModels[id]

		local entityModelData = entity.ModelData

		-- No model data, so remove the current model
		if entityModelData == nil then
			if currentEntityModel ~= nil then
				currentEntityModel:Destroy()
				entityModels[id] = nil
			end

			continue
		end

		local modelName = entityModelData.Name
		-- Changed model name or model name doesn't exist, so create a new one
		if not currentEntityModel or currentEntityModel:GetAttribute("ModelName") ~= modelName then
			local worldModel = EntityUtilities.CloneWorldModel(entity)
			EntityUtilities.SetWorldModelProperties(entity, worldModel)
			ModelUtilities.SetInteractive(worldModel, false)

			worldModel.Parent = RenderedModels
			worldModel.Name = tostring(id)

			entityModels[id] = worldModel

			-- Destroy the old model if it exists
			if currentEntityModel then
				currentEntityModel:Destroy()
			end
		end
	end
end

local function prepareBulkMoveEntityList()
	for id, model in entityModels do
		local entity = interpolatedEntities[id]

		local primaryPart = model.PrimaryPart :: BasePart
		primaryPart.Anchored = true

		table.insert(bulkMovePartList, primaryPart)

		-- TODO: Welds and orientation

		--[[
		local position: Vector3 = if entity.CFrame then entity.CFrame.Position else (entity.Position or Vector3.zero)
		local offset = Vector3.zero

		local modelData = entity.ModelData
		if modelData then
			offset = modelData.Offset
		end

		table.insert(bulkMoveCFrameList, CFrame.new(position + offset))
        ]]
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
