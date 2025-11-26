local LOCK_TRANSPARENCY_ATTRIBUTE = "LockTransparency"

local ModelUtilities = {}

function ModelUtilities.CreateNoCollisionConstraints(model: Model, part: BasePart): { NoCollisionConstraint }
	local constraints = {}

	for i, descendant in model:GetDescendants() do
		if descendant:IsA("BasePart") and descendant.CanCollide then
			local noCollision = Instance.new("NoCollisionConstraint")
			noCollision.Part0 = descendant
			noCollision.Part1 = part
			noCollision.Parent = descendant

			table.insert(constraints, noCollision)
		end
	end

	return constraints
end

function ModelUtilities.SetTransparency(model: Model, transparency: number, excludeList: { [string]: true }?): ()
	for i, descendant in model:GetDescendants() do
		if descendant:IsA("BasePart") then
			if descendant:GetAttribute(LOCK_TRANSPARENCY_ATTRIBUTE) then
				continue
			end

			if excludeList and excludeList[descendant.Name] then
				continue
			end

			descendant.Transparency = transparency
		end
	end
end

function ModelUtilities.ToggleParticleEmitters(model: Model, state: boolean): ()
	for i, descendant in model:GetDescendants() do
		if descendant:IsA("ParticleEmitter") then
			descendant.Enabled = state
		end
	end
end

function ModelUtilities.ToggleEffects(model: Model, state: boolean): ()
	for i, descendant in model:GetDescendants() do
		if descendant:IsA("ParticleEmitter") or descendant:IsA("Trail") or descendant:IsA("Beam") then
			descendant.Enabled = state
		end
	end
end

function ModelUtilities.SetCollisionGroup(model: Model, collisionGroup: string): ()
	for i, descendant in model:GetDescendants() do
		if not descendant:IsA("BasePart") then
			continue
		end

		descendant.CollisionGroup = collisionGroup
	end
end

function ModelUtilities.SetInteractive(model: Model, state: boolean): ()
	for i, descendant in model:GetDescendants() do
		if not descendant:IsA("BasePart") then
			continue
		end

		descendant.CanCollide = state
		descendant.CanTouch = state
		descendant.CanQuery = state
	end
end

function ModelUtilities.SetElasticity(model: Model, elasticity: number, weight: number?): ()
	for i, part in model:GetChildren() do
		if not part:IsA("BasePart") then
			continue
		end

		if part.CanCollide == false then
			continue
		end

		local current = part.CurrentPhysicalProperties

		part.CustomPhysicalProperties = PhysicalProperties.new(
			current.Density,
			current.Friction,
			elasticity,
			current.FrictionWeight,
			weight or current.ElasticityWeight
		)
	end
end

function ModelUtilities.GetTotalMass(model: Model): number
	local mass = 0

	for i, child in model:GetChildren() do
		if not child:IsA("BasePart") then
			continue
		end

		if child.Massless then
			continue
		end

		if child.Anchored then
			return math.huge
		end

		mass += child.AssemblyMass
	end

	return mass
end

function ModelUtilities.ResetVelocity(model: Model): ()
	for i, child in model:GetChildren() do
		if not child:IsA("BasePart") then
			continue
		end

		child.AssemblyAngularVelocity = Vector3.zero
		child.AssemblyLinearVelocity = Vector3.zero
	end
end

return ModelUtilities
