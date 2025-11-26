local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Entity = require("@Core/Simulation/Entity")
local Timer = require("@Utilities/Timer")
local Simulation = require("@Core/Simulation/Simulation")
local Character = require("@Shared/Character/Character")
local Projectile = require("@Shared/Projectiles/Projectile")
local QueryParams = require("@Core/QueryParams")

local p = require("@Network/Protocol")

type Timer = Timer.Timer
type TimerStatus = Timer.TimerStatus
type Character = Character.Character

export type TriggerConstructorParams = {
	CFrame: CFrame,
	WorldModel: WorldModel,
	QueryRate: number?,
	OverlapParams: OverlapParams?,
}

local DEFAULT_QUERY_RATE = 0.05

local protocol = p.build(p.table({
	CFrame = p.cframe,
	IsActive = p.boolean,
}))

local Trigger = {
	ClassName = "Trigger",
	IsLocal = false,

	Protocol = protocol,

	InstanceKeys = {
		WorldModel = true,
	},
}
Trigger.__index = Trigger

type Fields = {
	CFrame: CFrame,
	WorldModel: Model,
	IsActive: boolean,

	OverlapParams: OverlapParams,
	NextQueryTime: number,
	QueryRate: number,

	QueriedEntities: { [number]: true },
}

export type Trigger = setmetatable<Fields, typeof({ __index = Trigger })>

function Trigger.OnEntityEntered(self: Trigger, entityId: number): ()
	return
end

function Trigger.OnEntityLeft(self: Trigger, entityId: number): ()
	return
end

function Trigger.Update(self: Trigger): ()
	local isActive = self.IsActive -- This is dumb
	if not isActive then
		return
	end

	local currentTime = workspace:GetServerTimeNow()
	if currentTime < self.NextQueryTime then
		return
	end

	self.NextQueryTime = currentTime + self.QueryRate

	local primaryPart = self.WorldModel.PrimaryPart :: BasePart

	local results = workspace:GetPartsInPart(primaryPart)
	local entities = Simulation.GetEntityIdsFromPartList(results)

	for entityId in self.QueriedEntities do
		if not entities[entityId] then
			self.QueriedEntities[entityId] = nil
			self:OnEntityLeft(entityId)
		end
	end

	for entityId in entities do
		if not self.QueriedEntities[entityId] then
			self.QueriedEntities[entityId] = true
			self:OnEntityEntered(entityId)
		end
	end
end

function Trigger.SetActive(self: Trigger, state: boolean): ()
	local primaryPart = self.WorldModel.PrimaryPart :: BasePart

	if state ~= self.IsActive then
		table.clear(self.QueriedEntities)
	end

	primaryPart.CanTouch = state
	self.IsActive = state
end

function Trigger.Destroy(self: Trigger): ()
	table.clear(self.QueriedEntities)
	self.WorldModel:Destroy()
end

Entity.RegisterClass(Trigger)

local function new(params: TriggerConstructorParams): Trigger
	local self = {
		CFrame = params.CFrame,
		WorldModel = params.WorldModel,
		IsActive = true,

		OverlapParams = params.OverlapParams or QueryParams.DefaultOverlap,
		NextQueryTime = 0,
		QueryRate = params.QueryRate or DEFAULT_QUERY_RATE,

		QueriedEntities = {},
	} :: Fields
	setmetatable(self, Trigger)

	return self
end

return {
	new = new,
}
