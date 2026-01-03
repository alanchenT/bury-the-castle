local engine = require("@engine")
local types = require("./types")

type CharacterDefinition = types.CharacterDefinition

local BOUNDING_BOX_PART_NAME = "bounding_box"
local BOUNDING_BOX_WELD_NAME = "bounding_box_weld"
local BOUNDING_BOX_COLLISION_GROUP = "bounding_box"
local LIMB_COLLISION_GROUP = "nonsolid"

-- Character bounding boxes are cylinders
local function get_model_bounding_box_size(model: Model): Vector3
	local size = model:GetExtentsSize()
	local diameter = math.max(size.X, size.Z) + 1
	return Vector3.new(size.Y + 1, diameter, diameter)
end

-- Disable name and health bar displays
local function configure_humanoid(model: Model)
	local humanoid = model:FindFirstChildWhichIsA("Humanoid") :: Humanoid
	humanoid.AutoJumpEnabled = false
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None

	-- Unnecessary?
	humanoid.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
end

local function create_bounding_box(model: Model): BasePart
	local primary_part = model.PrimaryPart :: BasePart
	primary_part:SetAttribute(engine.world_model.LOCK_TRANSPARENCY_ATTRIBUTE, true)

	local bounding_box = Instance.new("Part")
	bounding_box.Name = BOUNDING_BOX_PART_NAME
	bounding_box.Shape = Enum.PartType.Cylinder
	bounding_box.CollisionGroup = BOUNDING_BOX_COLLISION_GROUP
	bounding_box.Orientation = Vector3.new(0, 0, -90)
	bounding_box.Size = get_model_bounding_box_size(model)
	bounding_box.Transparency = 1
	bounding_box.Position = primary_part.Position
	bounding_box:SetAttribute(engine.world_model.LOCK_TRANSPARENCY_ATTRIBUTE, true)
	bounding_box.Parent = model

	local weld = Instance.new("WeldConstraint")
	weld.Name = BOUNDING_BOX_WELD_NAME
	weld.Part0 = primary_part
	weld.Part1 = bounding_box
	weld.Parent = primary_part

	return bounding_box
end

local function set_model_children_collision(model: Model)
	for i, part in model:GetChildren() do
		if not part:IsA("BasePart") then
			continue
		end

		if part.Name == BOUNDING_BOX_PART_NAME then
			continue
		end

		part.CollisionGroup = LIMB_COLLISION_GROUP
	end
end

local function create_item_grips(model: Model)
	local torso = model:FindFirstChild("UpperTorso") :: BasePart
	local torso_motor = Instance.new("Motor6D")
	torso_motor.Parent = torso
	torso_motor.Part0 = torso
	torso_motor.Name = "torso_grip"

	local right_hand = model:FindFirstChild("RightHand") :: BasePart
	local right_hand_motor = Instance.new("Motor6D")
	right_hand_motor.Parent = right_hand
	right_hand_motor.Part0 = right_hand
	right_hand_motor.Name = "right_hand_grip"

	local left_hand = model:FindFirstChild("LeftHand") :: BasePart
	local left_hand_motor = Instance.new("Motor6D")
	left_hand_motor.Parent = left_hand
	left_hand_motor.Part0 = left_hand
	left_hand_motor.Name = "left_hand_grip"
end

local function stage_character_model(definition: CharacterDefinition, alias_name: string, model: Model)
	configure_humanoid(model)
	set_model_children_collision(model)
	create_bounding_box(model)
	create_item_grips(model)

	model.Archivable = true
end

return stage_character_model
