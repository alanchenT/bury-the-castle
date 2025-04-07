local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local IS_CLIENT = RunService:IsClient()
local IS_SERVER = RunService:IsServer()

local Types = require("@Types")
local Globals = require("@Shared/Globals")
local Definitions = require("./Definitions")
local Entity = require("@Core/Simulation/Entity")

local p = require("@Network/Protocol")
local i = require("@Core/Simulation/Interpolator")

local Assets = ReplicatedStorage:WaitForChild("Assets") :: Folder
local Models = Assets:WaitForChild("Models") :: Folder

local protocol = p.build(p.table({
	Name = p.keys(Definitions),
	Fuse = p.f16,
	Position = p.vector3,
}))

local interpolator = i.build({
	Position = i.lerp,
}, {
	Model = true,
})

local Bomb = {
	ClassName = "Bomb",
	IsLocal = false,

	Protocol = protocol,
	Interpolator = interpolator,
}
Bomb.__index = Bomb

type Fields = {
	Id: number,

	Model: Model,

	Name: string,
	Fuse: number,
	Position: Vector3,
}

type Metatable = {
	__index: typeof(Bomb),
}

export type Bomb = setmetatable<Fields, Metatable>

function Bomb.Init(self: Bomb): ()
	warn("hey everyone")

	local model = Models:WaitForChild("Bomb"):Clone() :: Model
	local primaryPart = model.PrimaryPart :: BasePart

	primaryPart.Anchored = false

	model.Parent = Entity.EntityModelsFolder

	self.Model = model
end

function Bomb.ClientUpdate(self: Bomb): () end

function Bomb.Update(self: Bomb): ()
	self.Position = self.Model:GetPivot().Position

	self.Fuse -= Globals.DELTA_TIME
end

function Bomb.PostUpdate(self: Bomb): () end

function Bomb.SetPosition(self: Bomb, position: Vector3): ()
	self.Position = position
	self.Model:PivotTo(CFrame.new(position))
end

function Bomb.Destroy(self: Bomb): () end

Entity.RegisterClass(Bomb)

local function new(): Bomb
	local self = {
		Id = -1,
		Model = Entity.ErrorModel,

		Name = "Bomb",
		Fuse = 4,
		Position = Vector3.zero,
	}
	setmetatable(self, Bomb)

	-- self:Init()

	return self
end

return {
	new = new,
}
