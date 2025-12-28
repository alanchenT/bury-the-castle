local model_utils = {}

function model_utils.create_no_collision_constraints(model: Model, part: BasePart): { NoCollisionConstraint }
	local constraints = {}

	for i, descendant in model:GetDescendants() do
		if descendant:IsA("BasePart") and descendant.CanCollide then
			local constraint = Instance.new("NoCollisionConstraint")
			constraint.Part0 = descendant
			constraint.Part1 = part
			constraint.Parent = descendant

			table.insert(constraints, constraint)
		end
	end

	return constraints
end

function model_utils.toggle_effects(model: Model, state: boolean): ()
	for i, descendant in model:GetDescendants() do
		if descendant:IsA("ParticleEmitter") or descendant:IsA("Trail") or descendant:IsA("Beam") then
			descendant.Enabled = state
		end
	end
end

function model_utils.set_collision_group(model: Model, collision_group: string): ()
	for i, descendant in model:GetDescendants() do
		if not descendant:IsA("BasePart") then
			continue
		end

		descendant.CollisionGroup = collision_group
	end
end

function model_utils.set_interactable(model: Model, state: boolean)
	for i, descendant in model:GetDescendants() do
		if not descendant:IsA("BasePart") then
			continue
		end

		descendant.CanCollide = state
		descendant.CanTouch = state
		descendant.CanQuery = state
	end
end

--- Unlike world_model's set_transparency, this does not care about any attributes
function model_utils.set_transparency(model: Model, transparency: number)
	for i, descendant in model:GetDescendants() do
		if descendant:IsA("BasePart") then
			descendant.Transparency = transparency
		end
	end
end

return model_utils
