local PhysicsService = game:GetService("PhysicsService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Types = require("@Types")
local RunContext = require("@Shared/RunContext")
local Entity = require("@Core/Simulation/Entity")
local Signal = require("@Utilities/Signal")
local Simulation = require("@Core/Simulation/Simulation")
local ModelUtilities = require("@Utilities/ModelUtilities")
local TableUtilities = require("@Utilities/TableUtilities")
local ProjectileSchema = require("./ProjectileSchema")

local p = require("@Network/Protocol")
local proxy = require("@Network/Proxy")
local i = require("@Core/Simulation/Interpolator")

local Charm = require("@Packages/Charm")
local atom = Charm.atom
local subscribe = Charm.subscribe
local effect = Charm.effect

local Assets = ReplicatedStorage:WaitForChild("Assets") :: Folder
local Models = Assets:WaitForChild("Models") :: Folder

local ProjectileScripts = script.Parent.Scripts

type Team = Types.Team
type Signal<T...> = Signal.Signal<T...>
type Atom<T> = Charm.Atom<T>

type ProjectileConstructorParams = {
	Name: string,
	CreatorId: number?,
}

export type ProjectileImpl = Types.Impl<Projectile>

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
	FluidForces: true?,
	GravityScale: number?,

	MaxTorque: number?,
}

local protocol = p.build(p.table({
	Name = p.keys(ProjectileSchema.Definitions),
	CFrame = p.cframe,
	OwnerId = p.u16,
	ScheduledForCleanup = p.boolean,

	Values = p.table({
		ModelScale = p.f16,
	}),
}))

local proxyTable = proxy.table({
	Fields = {
		OwnerId = proxy.atom(),
		ScheduledForCleanup = proxy.atom(),
	},
})

local interpolator = i.build({
	CFrame = i.cframe,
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

local function setVectorForce(primaryPart: BasePart, forceName: string, force: Vector3): VectorForce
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

	return vectorForce
end

local function setGravityScale(primaryPart: BasePart, scale: number): ()
	local force = Vector3.new(0, workspace.Gravity * scale, 0) * primaryPart.AssemblyMass
	setVectorForce(primaryPart, "GravityScale", force)
end

local function initModel(definition: ProjectileDefinition): Model
	local modelDefinition = definition.WorldModel

	local model = Models:FindFirstChild(modelDefinition.Name, true) :: Model?
	assert(model, `Couldn't find model for projectile`)

	model = model:Clone() :: Model

	if modelDefinition.Scale then
		model:ScaleTo(modelDefinition.Scale)
	end

	local primaryPart = model.PrimaryPart :: BasePart

	primaryPart.CollisionGroup = definition.CollisionGroup or "Projectile"

	if definition.FluidForces then
		primaryPart.EnableFluidForces = true
	end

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

	if RunContext.IsServer then
		primaryPart:SetNetworkOwner()
		primaryPart.Anchored = false
	end

	return model
end

local Projectile = {
	ClassName = "Projectile",
	IsLocal = false,

	Protocol = protocol,
	Proxy = proxyTable,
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
	OwnerId: Atom<number>, -- Which entity we consider owns the projectile

	OnUpdate: Signal<>,
	OnPostUpdate: Signal<>,
	Touched: Signal<BasePart>,

	TouchedConnection: RBXScriptConnection,

	Constraints: { [number]: Constraint | WeldConstraint },
	ScheduledForCleanup: Atom<boolean>,

	Id: number,
}

export type Projectile = setmetatable<Fields, { __index: typeof(Projectile) }>

function Projectile.DisableCollisionWithOwner(self: Projectile, duration: number): ()
	local ownerEntity = Simulation.FromId(self.OwnerId())
	local ownerWorldModel = ownerEntity.WorldModel

	if not ownerWorldModel then
		return
	end

	if not ownerEntity.Classes.Character then
		return
	end

	local constraints =
		ModelUtilities.CreateNoCollisionConstraints(self.WorldModel, (ownerEntity :: any):GetBoundingBox())

	task.delay(duration, function()
		for i, constraint in constraints do
			constraint:Destroy()
		end
	end)
end

function Projectile.ApplyImpulse(self: Projectile, direction: Vector3, velocity: number, multiplyByMass: true?): ()
	local velocityVector = direction * velocity

	if multiplyByMass == true then
		velocityVector *= self.PrimaryPart.AssemblyMass
	end

	self.PrimaryPart:ApplyImpulse(velocityVector)
end

function Projectile.MergeDefinition(self: Projectile, definition: any): ()
	self.Definition = TableUtilities.DeepMerge(self.Definition, definition)
end

function Projectile.GetConstraintCount(self: Projectile): number
	return TableUtilities.KeyCount(self.Constraints)
end

function Projectile.GetSize(self: Projectile): Vector3
	return self.WorldModel:GetExtentsSize()
end

-- Preserves the rotation!
function Projectile.SetPosition(self: Projectile, position: Vector3): ()
	self.CFrame = CFrame.new(position) * self.WorldModel:GetPivot().Rotation
	self.WorldModel:PivotTo(self.CFrame)
end

function Projectile.SetCFrame(self: Projectile, position: Vector3, lookVector: Vector3): ()
	local newCFrame = CFrame.new(position, position + lookVector)
	self.CFrame = newCFrame
	self.WorldModel:PivotTo(newCFrame)
end

function Projectile.SetLookAtCFrame(self: Projectile, position: Vector3, lookAt: Vector3): ()
	self.CFrame = CFrame.new(position, lookAt)
	self.WorldModel:PivotTo(self.CFrame)
end

function Projectile.SetInteractive(self: Projectile, state: boolean): ()
	ModelUtilities.SetInteractive(self.WorldModel, state)
end

-- Beware of NaN if normalizing!
function Projectile.GetVelocity(self: Projectile): Vector3
	return self.PrimaryPart.AssemblyLinearVelocity
end

function Projectile.GetVelocityDirection(self: Projectile): Vector3
	local velocity = self.PrimaryPart.AssemblyLinearVelocity

	if velocity.Magnitude > 0.01 then
		return velocity.Unit
	end

	return Vector3.zero
end

function Projectile.GetMainAttachment(self: Projectile): Attachment
	return self.PrimaryPart:FindFirstChild("Attachment") :: Attachment
end

function Projectile.IsAirborne(self: Projectile): boolean
	local raycastParams = RaycastParams.new()
	raycastParams.CollisionGroup = self.Definition.CollisionGroup or "Default"

	local result = workspace:Blockcast(self.CFrame, self.PrimaryPart.Size, -Vector3.yAxis, raycastParams)

	if result then
		return true
	end

	return false
end

function Projectile.Anchor(self: Projectile, state: boolean): ()
	self.PrimaryPart.Anchored = state
end

function Projectile.TriggerTouched(self: Projectile, part: BasePart): ()
	self.Touched:Fire(part)
end

function Projectile.ClientUpdate(self: Projectile): ()
	if self.Values.ModelScale then
		self.WorldModel:ScaleTo(self.Values.ModelScale :: number)
	end
end

function Projectile.Init(self: Projectile): ()
	local definition = TableUtilities.DeepCopy(ProjectileSchema.Definitions[self.Name]) :: ProjectileDefinition
	local model = initModel(definition)

	local primaryPart = model.PrimaryPart :: BasePart
	primaryPart.Anchored = false

	self.Definition = definition
	self.WorldModel = model
	self.PrimaryPart = primaryPart

	self.Values.ModelScale = self.WorldModel:GetScale()

	self.CreationTime = workspace:GetServerTimeNow()

	if definition.Module then
		local implModule = ProjectileScripts:FindFirstChild(definition.Module, true)
		local impl = require(implModule) :: ProjectileImpl
		impl.new(self)
	end

	if RunContext.IsServer then
		self:DisableCollisionWithOwner(0.15)
	end

	if RunContext.IsClient then
		-- It's possible that projectiles are immediately scheduled for cleanup when they're created, so effect runs this immediately
		effect(function()
			local isCleaningUp = self.ScheduledForCleanup()

			if not isCleaningUp then
				return
			end

			self:Anchor(true)
			self:SetInteractive(false)
			ModelUtilities.SetTransparency(self.WorldModel, 1)
		end)
	end
end

function Projectile.Update(self: Projectile): ()
	self.CFrame = self.WorldModel:GetPivot()

	if not self.PrimaryPart or not self.PrimaryPart.Parent then
		return
	end

	self.WorldModel:ScaleTo(self.Values.ModelScale)

	self.OnUpdate:Fire()
end

function Projectile.PostUpdate(self: Projectile): ()
	self.OnPostUpdate:Fire()
end

function Projectile.Destroy(self: Projectile): ()
	if self.WorldModel.Parent then
		self.WorldModel:Destroy()
	end

	if self.TouchedConnection then
		self.TouchedConnection:Disconnect()
	end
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
		OwnerId = atom(creatorId),

		OnUpdate = Signal.new(),
		OnPostUpdate = Signal.new(),
		Touched = Signal.new(),

		Constraints = {},

		ScheduledForCleanup = atom(false),
	} :: Fields
	setmetatable(self, Projectile)

	self:Init()

	self.TouchedConnection = self.PrimaryPart.Touched:Connect(function(otherPart: BasePart)
		-- Don't collide with ourselves or things we aren't supposed to
		if
			not PhysicsService:CollisionGroupsAreCollidable(otherPart.CollisionGroup, self.PrimaryPart.CollisionGroup)
			or otherPart:IsDescendantOf(self.WorldModel)
		then
			return
		end

		self.Touched:Fire(otherPart)
	end)

	return self
end

return {
	new = new,
	Destroy = Projectile.Destroy,
	ClientUpdate = Projectile.ClientUpdate,
	SetVectorForce = setVectorForce,
}
