local RunService = game:GetService("RunService")

local IS_SERVER = RunService:IsServer()

local Types = require("@Types")
local Globals = require("@Shared/Globals")
local Entity = require("@Core/Simulation/Entity")
local Simulation = require("@Core/Simulation/Simulation")
local Network = require("@Network/Network")

local p = require("@Network/Protocol")

type Team = Types.Team

local protocol = p.build(p.table({
	Health = p.f32,
	MaxHealth = p.f32,
	Team = p.keys({
		RED = 0,
		BLUE = 1,
		UNASSIGNED = 2,
	}),
}))

local Base = {
	ClassName = "Base",
	IsLocal = false,

	Protocol = protocol,
	InstanceKeys = {
		WorldModel = true,
	},
}
Base.__index = Base

type Fields = {
	WorldModel: Model,
	BoundingBox: BasePart,
	Team: Team,

	Health: number,
	MaxHealth: number,
}

export type Base = setmetatable<Fields, { __index: typeof(Base) }>

function Base.SetPosition(self: Base): () end

function Base.Update(self: Base): ()
	return
end

function Base.PostUpdate(self: Base): ()
	if self.Health <= 0 then
		warn("im dead!")
	end
end

function Base.Destroy(self: Base): ()
	self.WorldModel:Destroy()
end

Entity.RegisterClass(Base)

local function new(worldModel: Model?): Base
	local self = {
		WorldModel = worldModel,
		Health = 4000,
		MaxHealth = 4000,
		Team = "UNASSIGNED",
	} :: Fields
	setmetatable(self, Base)

	return self
end

return {
	new = new,
}
