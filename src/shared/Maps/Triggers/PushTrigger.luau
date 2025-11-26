local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Entity = require("@Core/Simulation/Entity")
local Timer = require("@Utilities/Timer")
local Simulation = require("@Core/Simulation/Simulation")
local Character = require("@Shared/Character/Character")
local Projectile = require("@Shared/Projectiles/Projectile")
local Trigger = require("./Trigger")

local p = require("@Network/Protocol")

type Timer = Timer.Timer
type TimerStatus = Timer.TimerStatus
type Character = Character.Character

export type PushTriggerConstructorParams = {
	CFrame: CFrame,
	Position: Vector3?, -- A point on the map to push towards
	Direction: Vector3?, -- A direction that the force will be applied
	PushForce: number,
	MultiplyByMass: true?,
	UpdateInterval: number?,
	Filter: (entity: any) -> boolean,
}

local DEFAULT_UPDATE_INTERVAL = 1 / 20

local protocol = p.build(p.table({
	CFrame = p.cframe,
	IsActive = p.boolean,
}))

local PushTrigger = {
	ClassName = "PushTrigger",
	IsLocal = false,

	Protocol = protocol,

	InstanceKeys = {
		WorldModel = true,
	},
}
PushTrigger.__index = PushTrigger

type Fields = {
	CFrame: CFrame,
	WorldModel: Model,
	IsActive: boolean,

	BoundingBoxSize: Vector3,
}

export type PushTrigger = setmetatable<Fields, typeof({ __index = PushTrigger })>

function PushTrigger.OnEntityEntered() end

Entity.RegisterClass(PushTrigger)

local function new(params: PushTriggerConstructorParams)
	local self = {
		CFrame = params.CFrame,
	}
	setmetatable(self, PushTrigger)

	return self
end

return {
	new = new,
}
