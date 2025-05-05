local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local IS_SERVER = RunService:IsServer()

local Types = require("@Types")
local Entity = require("@Core/Simulation/Entity")
local Signal = require("@Utilities/Signal")
local Simulation = require("@Core/Simulation/Simulation")
local ProjectileSchema = require("./ProjectileSchema")

local p = require("@Network/Protocol")
local i = require("@Core/Simulation/Interpolator")

local Assets = ReplicatedStorage:WaitForChild("Assets") :: Folder
local Models = Assets:WaitForChild("Models") :: Folder

local ProjectileScripts = script.Parent.Scripts

type Team = Types.Team
type Signal<T...> = Signal.Signal<T...>

type ProjectileConstructorParams = {
	Name: string,
	CreatorId: number?,
}

export type ProjectileModelDefinition = {
	Name: string,
	Scale: number?,
}

export type CustomPhysicalProperties = {
	Density: number,
	Elasticity: number,
	ElasticityWeight: number,
	Friction: number,
	FrictionWeight: number,
}

export type ProjectileDefinition = {
	Name: string,
	DisplayName: string,
	Module: string?,

	WorldModel: ProjectileModelDefinition,
	CustomPhysicalProperties: CustomPhysicalProperties?,

	CollisionGroup: string?,
	GravityScale: number?,

	MaxTorque: number?,
}

local protocol = p.build(p.table({
	Name = p.keys(ProjectileSchema.Definitions),
	CFrame = p.cframe,

	Values = p.partial({
		Fuse = p.f16,
		IsFuseActive = p.boolean,
	}),
}))

local interpolator = i.build({
	CFrame = i.cframe,
}, {
	WorldModel = true,
})

local function applyPhysicalProperties(primaryPart: BasePart, properties: CustomPhysicalProperties): ()
	local props = PhysicalProperties.new(
		properties.Density,
		properties.Friction,
		properties.Elasticity,
		properties.FrictionWeight,
		properties.ElasticityWeight
	)

	primaryPart.CustomPhysicalProperties = props
end

local function setVectorForce(primaryPart: BasePart, forceName: string, force: Vector3): ()
	local vectorForce = primaryPart:FindFirstChild(forceName) :: VectorForce

	if not vectorForce then
		vectorForce = Instance.new("VectorForce")
		vectorForce.Attachment0 = primaryPart:FindFirstChildWhichIsA("Attachment")
		vectorForce.ApplyAtCenterOfMass = true
		vectorForce.RelativeTo = Enum.ActuatorRelativeTo.World
		vectorForce.Name = forceName
		vectorForce.Enabled = true
		vectorForce.Parent = primaryPart
	end

	vectorForce.Force = force
end

local function setGravityScale(primaryPart: BasePart, scale: number): ()
	local force = Vector3.new(0, workspace.Gravity * scale, 0) * primaryPart.AssemblyMass
	setVectorForce(primaryPart, "GravityScale", force)
end

local function initModel(definition: ProjectileDefinition): Model
	local modelDefinition = definition.WorldModel

	local model = Models:WaitForChild(modelDefinition.Name):Clone() :: Model

	if modelDefinition.Scale then
		model:ScaleTo(modelDefinition.Scale)
	end

	local primaryPart = model.PrimaryPart :: BasePart

	if definition.CustomPhysicalProperties then
		applyPhysicalProperties(primaryPart, definition.CustomPhysicalProperties)
	end

	-- if definition.MaxTorque then
	-- 	setMaxTorque(primaryPart, definition.MaxTorque)
	-- end

	if definition.GravityScale then
		setGravityScale(primaryPart, definition.GravityScale)
	end

	model.Parent = Entity.EntityModelsFolder

	if IS_SERVER then
		primaryPart:SetNetworkOwner()
	end

	return model
end

local function getTouchingParts(primaryPart: BasePart, customParams: OverlapParams?): { BasePart }
	local overlapParams

	if customParams then
		overlapParams = customParams
	else
		overlapParams = OverlapParams.new()
		overlapParams.FilterType = Enum.RaycastFilterType.Exclude
		overlapParams.CollisionGroup = primaryPart.CollisionGroup
	end

	overlapParams:AddToFilter(primaryPart.Parent)

	local parts = workspace:GetPartBoundsInBox(primaryPart.CFrame, primaryPart.Size, overlapParams)

	return parts
end

local Projectile = {
	ClassName = "Projectile",
	IsLocal = false,

	Protocol = protocol,
	Interpolator = interpolator,

	InstanceKeys = {
		WorldModel = true,
	},
}
Projectile.__index = Projectile

type Fields = {
	Definition: ProjectileDefinition,

	WorldModel: Model,
	PrimaryPart: BasePart,

	Values: { [string]: any },

	Name: string,
	CFrame: CFrame,

	Team: Team,
	CreationTime: number,
	PlayerId: number?,

	CreatorId: number, -- Which entity originally created the projectile
	OwnerId: number, -- Which entity we consider owns the projectile

	OnUpdate: Signal<>,
	OnPostUpdate: Signal<>,
}

export type Projectile = setmetatable<Fields, { __index: typeof(Projectile) }>

function Projectile.ApplyImpulse(self: Projectile, direction: Vector3, velocity: number, multiplyByMass: true?): ()
	local velocityVector = direction * velocity

	if multiplyByMass == true then
		velocityVector *= self.PrimaryPart.AssemblyMass
	end

	self.PrimaryPart:ApplyImpulse(velocityVector)
end

function Projectile.SetPosition(self: Projectile, position: Vector3): ()
	self.CFrame = CFrame.new(position)
	self.WorldModel:PivotTo(self.CFrame)
end

function Projectile.GetVelocity(self: Projectile): Vector3
	return self.PrimaryPart.AssemblyLinearVelocity
end

function Projectile.Init(self: Projectile): ()
	local definition = ProjectileSchema.Definitions[self.Name] :: ProjectileDefinition
	local model = initModel(definition)

	local primaryPart = model.PrimaryPart :: BasePart
	primaryPart.Anchored = false

	self.Definition = definition
	self.WorldModel = model
	self.PrimaryPart = primaryPart

	self.CreationTime = workspace:GetServerTimeNow()

	if definition.Module then
		local implModule = ProjectileScripts:FindFirstChild(definition.Module, true)
		local impl = require(implModule) :: any
		impl(self)
	end
end

function Projectile.Update(self: Projectile): ()
	self.CFrame = self.WorldModel:GetPivot()

	if not self.PrimaryPart or self.PrimaryPart.Parent == nil then
		return
	end

	self.OnUpdate:Fire()
end

function Projectile.PostUpdate(self: Projectile): ()
	self.OnPostUpdate:Fire()
end

function Projectile.Destroy(self: Projectile): ()
	self.WorldModel:Destroy()
end

Entity.RegisterClass(Projectile)

local function new(params: ProjectileConstructorParams): Projectile
	local creatorId = params.CreatorId or -1
	local creatorEntity = Simulation.FromId(creatorId)
	local playerId = if creatorEntity then creatorEntity.PlayerId else nil

	local self = {
		Name = params.Name,

		PlayerId = playerId,

		Values = {},
		CFrame = CFrame.new(),
		Team = "UNASSIGNED",

		CreatorId = creatorId,
		OwnerId = creatorId,

		OnUpdate = Signal.new(),
		OnPostUpdate = Signal.new(),
	} :: Fields
	setmetatable(self, Projectile)

	self:Init()

	return self
end

return {
	new = new,

	GetTouchingParts = getTouchingParts,
}
