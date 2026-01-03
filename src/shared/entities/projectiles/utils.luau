local assets = require("@engine/assets")
local types = require("./types")

type CustomPhysicalProperties = types.CustomPhysicalProperties
type ProjectileModelDefinition = types.ProjectileModelDefinition
type ProjectileDefinition = types.ProjectileDefinition

local STAGING_CFRAME = CFrame.new(1e5, 1e5, 1e5)

local utils = {}

function utils.apply_physical_properties(part: BasePart, properties: CustomPhysicalProperties)
	local props = PhysicalProperties.new(
		properties.density or part.CurrentPhysicalProperties.Density,
		properties.friction,
		properties.elasticity,
		properties.friction_weight,
		properties.elasticity_weight
	)

	part.CustomPhysicalProperties = props
end

function utils.set_vector_force(part: BasePart, force_name: string, force: Vector3): VectorForce
	local vector_force = part:FindFirstChild(force_name) :: VectorForce

	if not vector_force then
		vector_force = Instance.new("VectorForce")
		vector_force.Attachment0 = part:FindFirstChildWhichIsA("Attachment")
		vector_force.ApplyAtCenterOfMass = true
		vector_force.RelativeTo = Enum.ActuatorRelativeTo.World
		vector_force.Name = force_name
		vector_force.Enabled = true
		vector_force.Parent = part
	end

	vector_force.Force = force

	return vector_force
end

function utils.set_gravity_scale(part: BasePart, scale: number)
	local force = Vector3.new(0, workspace.Gravity * scale, 0) * part.AssemblyMass
	utils.set_vector_force(part, "gravity_scale", force)
end

-- Scales density of each part
function utils.set_mass(model: Model, desired_mass: number)
	local primary_part = model.PrimaryPart :: BasePart
	local total_mass = primary_part.AssemblyMass

	local density_scale_factor = desired_mass / total_mass

	for i, part in model:GetDescendants() do
		if not part:IsA("BasePart") then
			continue
		end

		if part.Massless then
			continue
		end

		local physical_properties = part.CurrentPhysicalProperties
		part.CustomPhysicalProperties = PhysicalProperties.new(
			physical_properties.Density * density_scale_factor,
			physical_properties.Friction,
			physical_properties.Elasticity
		)
	end
end

function utils.apply_definition_to_model(definition: ProjectileDefinition, model_alias: string, model: Model)
	local model_definition = definition.models[model_alias]
	if type(model_definition) == "string" then
		return
	end

	local model_asset = assets.model(model_definition.name)

	if model_definition.size then
		model:ScaleTo((model_definition.size / model_asset.extents_size).Magnitude)
	end

	if model_definition.scale then
		model:ScaleTo(model:GetScale() * model_definition.scale)
	end

	if definition.mass then
		utils.set_mass(model, definition.mass)
	end

	local primary_part = model.PrimaryPart :: BasePart

	local com_attachment = Instance.new("Attachment")
	com_attachment.Name = "com_attachment"
	com_attachment.Parent = primary_part

	primary_part.Anchored = true
	primary_part.CollisionGroup = definition.collision_group or "projectile"
	model:PivotTo(STAGING_CFRAME)

	if definition.fluid_forces then
		primary_part.EnableFluidForces = definition.fluid_forces
	end

	if definition.custom_physical_properties then
		utils.apply_physical_properties(primary_part, definition.custom_physical_properties)
	end

	if definition.gravity_scale then
		utils.set_gravity_scale(primary_part, definition.gravity_scale)
	end
end

return utils
