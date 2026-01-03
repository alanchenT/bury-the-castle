local engine = require("@engine")
local types = require("../types")
local character = require("../../character")

type Item = types.Identity
type WorldModel = engine.WorldModel

local HANDLE_PART_NAME = "handle" -- The part that'll be attached to the character rig

local function create_handle(world_model: WorldModel): Part
	local model = world_model.instance

	local handle = Instance.new("Part")
	handle.Name = HANDLE_PART_NAME
	handle.CanCollide = false
	handle.CanQuery = false
	handle.CanTouch = false
	handle.Anchored = false
	handle.Size = Vector3.new(0.25, 0.25, 0.25)
	handle.Transparency = 1
	handle:SetAttribute(world_model.LOCK_TRANSPARENCY_ATTRIBUTE, true)
	handle:PivotTo(model:GetPivot())
	handle.Parent = model

	model.PrimaryPart = handle
	world_model.primary_part = handle

	for i, part in model:GetChildren() do
		if part.Name == HANDLE_PART_NAME then
			continue
		end

		if not part:IsA("BasePart") then
			continue
		end

		part.Anchored = false
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false

		local weld_constraint = Instance.new("WeldConstraint")
		weld_constraint.Name = part.Name
		weld_constraint.Part0 = part
		weld_constraint.Part1 = handle
		weld_constraint.Parent = handle
	end

	return handle
end

local item_world_model = {}

-- Loads the model into the item's world_model (so the model will be cloned)
function item_world_model.init(self: Item, model: Model)
	local clone = self.model:load_clone_of(model)

	if not clone:FindFirstChild(HANDLE_PART_NAME) then
		self.model.primary_part = create_handle(self.model)
	end
end

function item_world_model.set_offsets(self: Item) end

function item_world_model.attach(self: Item)
	if self.owner == nil then
		return
	end

	local grip = character.get_item_grip(self.owner, self.model_attach)
	grip.Part1 = self.model.primary_part

	self.model:set_anchored(false)
end

function item_world_model.detach(self: Item)
	if self.owner == nil then
		return
	end

	-- We don't have to set the grip's Part1 to nil, I guess
	self.model:set_anchored(true)
end

return item_world_model
