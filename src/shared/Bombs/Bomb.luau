local RunService = game:GetService("RunService")

local IS_CLIENT = RunService:IsClient()
local IS_SERVER = RunService:IsServer()

local Globals = require("@Shared/Globals")
local Definitions = require("./Definitions")
local Entity = require("@Core/Simulation/Entity")
local Projectile = require("@Shared/Projectiles/Projectile")
local Simulation = require("@Core/Simulation/Simulation")
local Network = require("@Network/Network")

local p = require("@Network/Protocol")
local i = require("@Core/Simulation/Interpolator")

type BombType = Definitions.BombType

export type BombConstructorParams = {
	Name: BombType,
	Player: Player?,
}

local effectEvent = Network.Event("Effect")

local protocol = p.build(p.table({
	Name = p.keys(Definitions),
	Fuse = p.f16,
	CFrame = p.cframe,
}))

local interpolator = i.build({
	CFrame = i.cframe,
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
	Model: Model,
	PrimaryPart: BasePart,

	Name: BombType,
	Fuse: number,
	CFrame: CFrame,
}

export type Bomb = setmetatable<Fields, { __index: typeof(Bomb) }>

function Bomb.Explode(self: Bomb): ()
	effectEvent:FireAll({
		Name = "Explosion",
		EffectData = {
			CFrame = self.CFrame,
			Scale = 2,
		},
	})
end

function Bomb.SetPosition(self: Bomb, position: Vector3): ()
	self.CFrame = CFrame.new(position)
	self.Model:PivotTo(self.CFrame)
end

function Bomb.ApplyImpulse(self: Bomb, direction: Vector3, velocity: number): ()
	Projectile.ApplyImpulse(self.PrimaryPart, direction, velocity, true)
end

function Bomb.Init(self: Bomb): ()
	local definition = Definitions[self.Name]
	local model = Projectile.InitModel(definition)

	local primaryPart = model.PrimaryPart :: BasePart
	primaryPart.Anchored = false

	self.Model = model
	self.PrimaryPart = primaryPart
end

function Bomb.ClientUpdate(self: Bomb): ()
	if self.Fuse <= 0 then
	end
end

function Bomb.Update(self: Bomb): ()
	self.CFrame = self.Model:GetPivot()
	self.Fuse -= Globals.DELTA_TIME

	if not self.PrimaryPart then
		return
	end

	local touchingParts = Projectile.GetTouchingParts(self.PrimaryPart)

	if #touchingParts > 0 then
		for i, part in touchingParts do
			local modelAncestor = part:FindFirstAncestorOfClass("Model")
		end
	end
end

function Bomb.PostUpdate(self: Bomb): ()
	if self.Fuse <= 0 then
		self:Explode()
		Simulation.Remove(self)
	end
end

function Bomb.Destroy(self: Bomb): ()
	self.Model:Destroy()
end

Entity.RegisterClass(Bomb)

local function new(params: BombConstructorParams): Bomb
	local properties = Definitions[params.Name]

	local self = {
		Name = params.Name,
		Fuse = properties.Fuse,
		CFrame = CFrame.new(),
	} :: Fields
	setmetatable(self, Bomb)

	self:Init()

	return self
end

return {
	new = new,
}
