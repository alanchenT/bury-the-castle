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

export type BoostPadConstructorParams = {
	CFrame: CFrame,
}

local protocol = p.build(p.table({
	CFrame = p.cframe,
	IsActive = p.boolean,
}))

local BoostPad = {
	ClassName = "BoostPad",
	IsLocal = false,

	Protocol = protocol,

	InstanceKeys = {
		WorldModel = true,
	},
}
BoostPad.__index = BoostPad

type Fields = {
	CFrame: CFrame,
	WorldModel: Model,
	IsActive: boolean,

	BoundingBoxSize: Vector3,
}

export type BoostPad = setmetatable<Fields, typeof({ __index = BoostPad })>

function BoostPad.OnEntityEntered() end

Entity.RegisterClass(BoostPad)

local function new(params: BoostPadConstructorParams)
	local self = {
		CFrame = params.CFrame,
	}
	setmetatable(self, BoostPad)

	return self
end

return {
	new = new,
}
