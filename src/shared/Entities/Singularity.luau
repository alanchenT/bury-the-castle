local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local IS_CLIENT = RunService:IsClient()
local IS_SERVER = RunService:IsServer()

local p = require("@Network/Protocol")

local Simulation = require("@Core/Simulation/Simulation")
local Globals = require("@Shared/Globals")
local AreaOfEffect = require("@Core/AreaOfEffect")
local BaseEffect = require("@Shared/Effects/BaseEffect")
local Network = require("@Network/Network")
local Projectile = require("@Shared/Projectiles/Projectile")

local effectsEvent = Network.Event("Effect")

type BaseEffect = BaseEffect.BaseEffect
type Projectile = Projectile.Projectile

export type SingularityDefinition = {
	Lifetime: number,
	PullStrength: number,
	PullRadius: number,
}

export type SingularityConstructorParams = {
	CFrame: CFrame,
	Definition: SingularityDefinition,
	Spawner: any,
}

local singularityCenter = Instance.new("Part")
singularityCenter.Anchored = true
singularityCenter.Size = Vector3.new(1, 1, 1)
singularityCenter.CanCollide = false
singularityCenter.CanQuery = false
singularityCenter.CanTouch = false

local attachment = Instance.new("Attachment")
attachment.Parent = singularityCenter

local protocol = p.build(p.table({
	CFrame = p.cframe,
	Definition = p.table({
		Lifetime = p.f32,
	}),
}))

local Singularity = {
	ClassName = "Singularity",
	IsLocal = true,

	Protocol = protocol,
}
Singularity.__index = Singularity

type Fields = {
	Lifetime: number,
	CFrame: CFrame,

	Definition: SingularityDefinition,
	Spawner: any,

	WorldModel: typeof(singularityCenter),
	Forces: { [number]: LineForce },
}

export type Singularity = setmetatable<Fields, { __index: typeof(Singularity) }>

local function createForce(self: Singularity, other: Projectile): ()
	local lineForce = Instance.new("LineForce")
	lineForce.Attachment1 = self.WorldModel:FindFirstChildOfClass("Attachment")
	lineForce.Attachment0 = other:GetMainAttachment()
	lineForce.ApplyAtCenterOfMass = true
	lineForce.InverseSquareLaw = true
	lineForce.MaxForce = 10000
	lineForce.Magnitude = self.Definition.PullStrength

	lineForce.Parent = self.WorldModel

	other.PrimaryPart.Destroying:Connect(function()
		self.Forces[other.Id] = nil
		lineForce:Destroy()
	end)

	self.Forces[other.Id] = lineForce
end

function Singularity.Update(self: Singularity): ()
	self.Lifetime -= Globals.DELTA_TIME

	if self.Lifetime <= 0 then
		Simulation.Remove(self)
		return
	end

	local definition = self.Definition
	local entitiesInRange = AreaOfEffect.Sphere(self.CFrame.Position, definition.PullRadius, OverlapParams.new())

	for entityId in entitiesInRange do
		local entity = Simulation.FromId(entityId)
		if not entity.Classes.Projectile then
			continue
		end

		if self.Forces[entityId] then
			continue
		end

		local projectile = entity :: Projectile

		createForce(self, projectile)
	end

	-- Remove things out of range
	for entityId in self.Forces do
		if not entitiesInRange[entityId] then
			local lineForce = self.Forces[entityId]
			lineForce:Destroy()
			self.Forces[entityId] = nil
		end
	end
end

function Singularity.PostUpdate(self: Singularity): () end

function Singularity.Destroy(self: Singularity): ()
	for id, lineForce in self.Forces do
		lineForce:Destroy()
	end
	self.WorldModel:Destroy()
end

local function new(params: SingularityConstructorParams): Singularity
	local self = {
		CFrame = params.CFrame,
		Definition = params.Definition,
		Lifetime = params.Definition.Lifetime,
		WorldModel = singularityCenter:Clone(),
		Forces = {},
	} :: Fields
	setmetatable(self, Singularity)

	self.WorldModel:PivotTo(self.CFrame)
	self.WorldModel.Parent = workspace.CurrentCamera

	effectsEvent:FireAll({
		Name = "Singularity",
		EffectData = {
			CFrame = self.CFrame,
			Lifetime = self.Lifetime,
			Scale = 10,
		},
	})

	return self
end

return {
	new = new,
}
