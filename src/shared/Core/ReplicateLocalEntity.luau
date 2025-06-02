local RunService = game:GetService("RunService")

local IS_SERVER = RunService:IsServer()

local Entity = require("@Core/Simulation/Entity")
local Network = require("@Network/Network")
local Simulation = require("@Core/Simulation/Simulation")

local localEntityEvent = Network.Event("LocalEntity")

localEntityEvent:Connect(function(data: any)
	local serialized = data.Buffer

	local b = {
		Buffer = serialized,
		Cursor = 0,
	}

	local className = Entity.IdToClassName[buffer.readu16(b.Buffer, b.Cursor)]
	b.Cursor += 2

	local classMetatable = Entity.ClassNameToMetatable[className]
	local protocol = classMetatable.Protocol

	local entity = protocol.Deserialize(b)
	setmetatable(entity, classMetatable)

	if classMetatable.Init then
		classMetatable.Init(entity)
	end

	Simulation.Insert(entity)
end)

local ReplicateLocalEntity = {}

function ReplicateLocalEntity.SendAll(entity: any)
	if not IS_SERVER then
		return
	end

	local b = {
		Buffer = buffer.create(250),
		Cursor = 0,
	}

	buffer.writeu16(b.Buffer, b.Cursor, Entity.ClassNameToId[entity.ClassName])
	b.Cursor += 2

	entity.Protocol.Serialize(b, entity)

	localEntityEvent:FireAll({
		Buffer = b.Buffer,
	})
end

return ReplicateLocalEntity
