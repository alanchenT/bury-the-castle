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
	Fuse = p.f32,
	IsFuseActive = p.boolean,
	CFrame = p.cframe,
}))

local interpolator = i.build({
	CFrame = i.cframe,
}, {
	WorldModel = true,
})

local Bomb = {
	ClassName = "Bomb",
	IsLocal = false,

	Protocol = protocol,
	Interpolator = interpolator,

	InstanceKeys = {
		WorldModel = true,
	},
}
Bomb.__index = Bomb

type Fields = {
	WorldModel: Model,
	PrimaryPart: BasePart,

	Name: BombType,
	Fuse: number,
	IsFuseActive: boolean,
	CFrame: CFrame,

	CreationTime: number,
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
	self.WorldModel:PivotTo(self.CFrame)
end

function Bomb.ApplyImpulse(self: Bomb, direction: Vector3, velocity: number): ()
	Projectile.ApplyImpulse(self.PrimaryPart, direction, velocity, true)
end

function Bomb.Init(self: Bomb): ()
	local definition = Definitions[self.Name]
	local model = Projectile.InitModel(definition)

	local primaryPart = model.PrimaryPart :: BasePart
	primaryPart.Anchored = false

	self.WorldModel = model
	self.PrimaryPart = primaryPart

	self.CreationTime = workspace:GetServerTimeNow()
end

function Bomb.ClientUpdate(self: Bomb): ()
	if self.Fuse <= 0 then
	end
end

function Bomb.Update(self: Bomb): ()
	self.CFrame = self.WorldModel:GetPivot()

	if self.IsFuseActive then
		self.Fuse -= Globals.DELTA_TIME
	end

	if not self.PrimaryPart or self.PrimaryPart.Parent == nil then
		return
	end

	local touchingParts = Projectile.GetTouchingParts(self.PrimaryPart)
	local hitEntities = Simulation.GetEntityIdsFromPartList(touchingParts)

	-- Hit the ground, so light the fuse
	if #hitEntities == 0 and #touchingParts > 0 and not self.IsFuseActive then
		self.IsFuseActive = true
		return
	end

	for entityId in hitEntities do
		local entity = Simulation.FromId(entityId)

		if entity.ClassName == "Character" then
			-- Blow up if our fuse isn't lit and we hit a character
			if not self.IsFuseActive then
				self.Fuse = 0
				print("oh shit we just hit some guy")
				break
			end
		elseif entity.ClassName == "Base" then
			warn("we hit the base!")
			self.Fuse = 0
			break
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
	self.WorldModel:Destroy()
end

Entity.RegisterClass(Bomb)

local function new(params: BombConstructorParams): Bomb
	local properties = Definitions[params.Name]

	local self = {
		Name = params.Name,
		Fuse = properties.Fuse,
		IsFuseActive = false,
		CFrame = CFrame.new(),
	} :: Fields
	setmetatable(self, Bomb)

	self:Init()

	return self
end

return {
	new = new,
}
