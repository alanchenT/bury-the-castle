--!native

--[[
    Structure for each serialized entity:

    2 bytes: metadata
    - 16th bit: whether the entity under the ID is removed
    - 15th bit: whether this is a full snapshot of the entity
    - Rest: entity ID

    If 15th bit is true, 2 bytes will follow the metadata to encode the entity's class
    If the class is different, effectively the old entity under that ID was destroyed and replaced with a new one
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Types = require("@Types")
local Globals = require("@Shared/Globals")
local RunContext = require("@Shared/RunContext")
local TableUtilities = require("@Utilities/TableUtilities")
local isClose = require("@Utilities/IsClose")

local p = require("@Network/Protocol")

local Models = ReplicatedStorage:WaitForChild("Assets"):WaitForChild("Models") :: Folder

-- Private entity models
local EntityModels = Instance.new("Folder")
EntityModels.Name = "EntityModels"

if RunContext.IsServer then
	EntityModels.Parent = workspace.CurrentCamera
else
	EntityModels.Parent = workspace
end

-- For entity models that I'm too lazy to interpolate (i.e. characters)
local ReplicatedEntityModels

if RunContext.IsServer then
	ReplicatedEntityModels = Instance.new("Folder")
	ReplicatedEntityModels.Name = "ReplicatedEntityModels"
	ReplicatedEntityModels.Parent = workspace
else
	ReplicatedEntityModels = workspace:WaitForChild("ReplicatedEntityModels")
end

type Buffer = Types.Buffer
export type Entity = Types.Entity
export type EntityMetatable = Types.EntityMetatable
type Protocol<T = any> = Types.Protocol<T>

-- Shallow property merge
-- export type function Merge(input: type, overrideProperties: type)
-- 	if not input:is("table") then
-- 		error("Input must be a table")
-- 	end

-- 	if not overrideProperties:is("table") then
-- 		error("Override properties must be a table")
-- 	end

-- 	for key, value in overrideProperties:properties() do
-- 		local readValue, writeValue = value.read, value.write

-- 		if readValue == writeValue then
-- 			input:setproperty(key, readValue)
-- 		else
-- 			input:setreadproperty(key, readValue)
-- 			input:setwriteproperty(key, writeValue)
-- 		end
-- 	end

-- 	return input
-- end

local NEW_ENTITY = 2 ^ 14
local DELETE_ENTITY = 2 ^ 15

local entityBuffer = {
	Buffer = buffer.create(800), -- Yeah, we can't handle that much per entity
	Cursor = 0,
}

local classNameToId = {}
local idToClassName = {}
local classNameToMetatable = {} :: { [string]: EntityMetatable }

-- How to handle collisions? Uh, I have no idea
local function generateId(className: string)
	local n = 0

	for i = 1, string.len(className) do
		n += utf8.codepoint(className, i, i)
	end

	return n
end

local function clearBuffer(): ()
	buffer.fill(entityBuffer.Buffer, 0, 0, entityBuffer.Cursor)
	entityBuffer.Cursor = 0
end

local Entity = {
	ClassNameToId = classNameToId,
	IdToClassName = idToClassName,
	ClassNameToMetatable = classNameToMetatable,

	ErrorModel = Models:WaitForChild("Error") :: Model,
	EntityModelsFolder = EntityModels,
	ReplicatedEntityModelsFolder = ReplicatedEntityModels,
}

-- Used to fill in functions that are still required to satisfy the typechecker
-- This is dumb, really dumb
local function DUMMY_FUNCTION<T>(self: T): ()
	return
end

-- Associates an Instance with an entity
function Entity.TagInstance(entity: any, instance: Instance): ()
	instance:SetAttribute("EntityId", entity.Id)
end

-- This is dumb (metatables are v2's kryptonite)
function Entity.RegisterClass(metatable: any): ()
	local classId = generateId(metatable.ClassName)

	idToClassName[classId] = metatable.ClassName
	classNameToId[metatable.ClassName] = classId

	classNameToMetatable[metatable.ClassName] = metatable

	if metatable.Classes == nil then
		metatable.Classes = {} :: any
	end

	metatable.Classes[metatable.ClassName] = true

	-- SUPER DUMB!!!
	metatable.Update = metatable.Update or DUMMY_FUNCTION
	metatable.PostUpdate = metatable.PostUpdate or DUMMY_FUNCTION
	metatable.Destroy = metatable.Destroy or DUMMY_FUNCTION
end

-- For inheritance
function Entity.RegisterChildClass(parentClassName: string, childMetatable: any): any
	local newMetatable = {} :: any

	local parentMetatable = classNameToMetatable[parentClassName] :: any
	for key, value in parentMetatable do
		if key == "__index" then
			continue
		end

		if key == "Protocol" then
			newMetatable.Protocol = value
		elseif type(value) == "table" then
			newMetatable[key] = TableUtilities.DeepCopy(value)
		else
			newMetatable[key] = value
		end
	end

	for key, value in childMetatable do
		if key == "Protocol" then -- Compose the protocols
			newMetatable.Protocol = p.compose(newMetatable.Protocol, value)
		elseif type(value) == "table" then
			newMetatable[key] = TableUtilities.DeepMerge(newMetatable[key], value)
		else
			newMetatable[key] = value
		end
	end

	newMetatable.__index = newMetatable
	Entity.RegisterClass(newMetatable)

	return newMetatable
end

function Entity.GenerateFullSendData(entity: any): any
	local protocol = entity.Protocol
	local fields = protocol.Fields

	local data = {}

	for fieldName in fields do
		local field = entity[fieldName]

		data[fieldName] = field
	end

	data.Id = entity.Id -- Copy over entity ID

	setmetatable(data, getmetatable(entity))
	return data
end

function Entity.SerializeFull(entity: Entity): buffer?
	local protocol = entity.Protocol

	if not protocol then
		return nil
	end

	clearBuffer()

	local id = entity.Id + NEW_ENTITY

	protocol.Serialize(entityBuffer, entity)

	local finalBuffer = buffer.create(entityBuffer.Cursor + 4)
	buffer.writeu16(finalBuffer, 0, id)
	buffer.writeu16(finalBuffer, 2, classNameToId[entity.ClassName])
	buffer.copy(finalBuffer, 4, entityBuffer.Buffer, 0, entityBuffer.Cursor)

	return finalBuffer
end

function Entity.ApplyDeltas(previousEntity: any, deltas: any, tableProtocol: Protocol): any
	for key, value in deltas do
		if type(value) == "table" then
			local field = tableProtocol.Fields[key]
			if field and field.DeserializeDeltas then -- Should we read this table as a patch or a complete change?
				previousEntity[key] = Entity.ApplyDeltas(previousEntity[key], value, field :: any)
			else
				previousEntity[key] = value
			end
		else
			previousEntity[key] = value
		end
	end

	return previousEntity
end

function Entity.GenerateDeltaSendData(past: any, current: any, tableProtocol: Protocol): any
	if not past then
		return current
	end

	local deltaTable = {}

	if not current then
		return deltaTable
	end

	local fields = tableProtocol.Fields
	if not fields then
		return deltaTable
	end

	for key, data in current do
		if fields[key] == nil then -- This value isn't replicated
			continue
		end

		local oldData = (past :: any)[key]

		if oldData == nil then
			deltaTable[key] = data
			continue
		end

		if type(data) == "table" then
			if fields[key].Fields then -- Another table field: recurse
				local innerDeltas = Entity.GenerateDeltaSendData(oldData, data, fields[key] :: any)
				if next(innerDeltas) then
					deltaTable[key] = innerDeltas
				end
			else -- Just some table
				local innerDeltas, innerChanges = TableUtilities.GenerateDeltas(oldData, data)

				if innerChanges > 0 then
					deltaTable[key] = innerDeltas
				end
			end
		elseif not isClose(oldData, data) then
			deltaTable[key] = data
		end
	end

	return deltaTable
end

function Entity.SerializeDelta(entity: Entity, deltas: any): buffer?
	local protocol = entity.Protocol

	if not protocol then
		return nil
	end

	if deltas == nil then
		local finalBuffer = buffer.create(2)
		buffer.writeu16(finalBuffer, 0, entity.Id + DELETE_ENTITY)
		return finalBuffer
	elseif deltas.ClassName then
		return Entity.SerializeFull(entity)
	end

	clearBuffer()

	if protocol.SerializeDeltas then
		protocol.SerializeDeltas(entityBuffer, deltas)
	end

	local finalBuffer = buffer.create(entityBuffer.Cursor + 2)
	buffer.writeu16(finalBuffer, 0, entity.Id)
	buffer.copy(finalBuffer, 2, entityBuffer.Buffer, 0, entityBuffer.Cursor)

	return finalBuffer
end

function Entity.DeserializeEntityId(b: Buffer): (number, boolean, boolean)
	local entityId = buffer.readu16(b.Buffer, b.Cursor)
	b.Cursor += 2

	local isFullSnapshot = bit32.band(entityId, NEW_ENTITY) == NEW_ENTITY
	if isFullSnapshot then
		entityId -= NEW_ENTITY
	end

	local isDeletion = bit32.band(entityId, DELETE_ENTITY) == DELETE_ENTITY
	if isDeletion then
		entityId -= DELETE_ENTITY
	end

	return entityId, isFullSnapshot, isDeletion
end

function Entity.OnWorldModelActivated(entity: any, callback: () -> ()): ()
	local worldModel = entity.WorldModel
	if not worldModel then
		return
	end

	local primaryPart = worldModel.PrimaryPart :: BasePart

	local connection: RBXScriptConnection
	connection = primaryPart:GetPropertyChangedSignal("CFrame"):Connect(function()
		if worldModel:GetPivot().Position:FuzzyEq(Globals.MODEL_INIT_CFRAME.Position, 1) then
			return
		end

		callback()
		connection:Disconnect()
	end)
end

function Entity.PlayerProxy(player: Player, entity: any): boolean
	local owner = entity.PlayerId
	local playerId = player:GetAttribute("PlayerId") :: number

	return owner == playerId
end

function Entity.ValueChangedSignal() end

return Entity
