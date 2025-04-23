local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local IS_SERVER = RunService:IsServer()

local Assets = ReplicatedStorage:WaitForChild("Assets") :: Folder
local Models = Assets:WaitForChild("Models") :: Folder

local Types = require("@Types")
local Entity = require("@Core/Simulation/Entity")

type CustomPhysicalProperties = Types.CustomPhysicalProperties
type ProjectileDefinition = Types.ProjectileDefinition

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

local function setupBoundingBox() end

local Projectile = {}

function Projectile.InitModel(definition: ProjectileDefinition): Model
	local modelDefinition = definition.WorldModel

	local model = Models:WaitForChild(modelDefinition.Name):Clone() :: Model

	if modelDefinition.Scale then
		model:ScaleTo(modelDefinition.Scale)
	end

	local primaryPart = model.PrimaryPart :: BasePart

	if definition.CustomPhysicalProperties then
		applyPhysicalProperties(primaryPart, definition.CustomPhysicalProperties)
	end

	if definition.MaxTorque then
		Projectile.SetMaxTorque(primaryPart, definition.MaxTorque)
	end

	if definition.GravityScale then
		Projectile.SetGravityScale(primaryPart, definition.GravityScale)
	end

	model.Parent = Entity.EntityModelsFolder

	if IS_SERVER then
		primaryPart:SetNetworkOwner()
	end

	return model
end

function Projectile.SetVectorForce(primaryPart: BasePart, forceName: string, force: Vector3): ()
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

function Projectile.SetGravityScale(primaryPart: BasePart, scale: number): ()
	local force = Vector3.new(0, workspace.Gravity * scale, 0) * primaryPart.AssemblyMass
	Projectile.SetVectorForce(primaryPart, "GravityScale", force)
end

function Projectile.SetMaxTorque(primaryPart: BasePart, maxTorque: number): ()
	local angularVelocity = primaryPart:FindFirstChild("AngularVelocity") :: AngularVelocity

	if not angularVelocity then
		angularVelocity = Instance.new("AngularVelocity")
		angularVelocity.Attachment0 = primaryPart:FindFirstChildWhichIsA("Attachment")
		angularVelocity.RelativeTo = Enum.ActuatorRelativeTo.World
		angularVelocity.Name = "MaxTorque"
		angularVelocity.Enabled = true
		angularVelocity.Parent = primaryPart
	end

	angularVelocity.MaxTorque = maxTorque
end

function Projectile.ApplyImpulse(
	primaryPart: BasePart,
	direction: Vector3,
	velocity: number,
	multiplyByMass: boolean?
): ()
	local velocityVector = direction * velocity

	if multiplyByMass == true then
		velocityVector *= primaryPart.AssemblyMass
	end

	primaryPart:ApplyImpulse(velocityVector)
end

function Projectile.GetTouchingParts(primaryPart: BasePart): { BasePart }
	local overlapParams = OverlapParams.new()
	overlapParams.FilterType = Enum.RaycastFilterType.Exclude
	overlapParams.CollisionGroup = primaryPart.CollisionGroup

	overlapParams:AddToFilter(primaryPart.Parent :: Instance)

	local parts = workspace:GetPartBoundsInBox(primaryPart.CFrame, primaryPart.Size, overlapParams)

	return parts
end

return Projectile
