local engine = require("@engine")
local dt = engine.dt
local schema = require("../characters")
local types = require("./types")
local signal = require("@utils/signal")
local inventory = require("@self/inventory")
local item_schema = require("./items")

local charm = require("@pkg/charm")
local atom = charm.atom
local effect = charm.effect
local subscribe = charm.subscribe

type Input = engine.Input
type InputEvent = engine.InputEvent
type InputState = engine.InputState
type PlayerClass = types.PlayerClass
type PlayerClassDefinition = types.PlayerClassDefinition
type Item = types.Item
type ItemActivationEvent = types.ItemActivationEvent
type ModelAttachOption = types.ModelAttachOption
export type Identity = types.Identity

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

local function create_bounding_box(model: Model): BasePart
	local primary_part = model.PrimaryPart :: BasePart

	local bounding_box = Instance.new("Part")
	bounding_box.Name = BOUNDING_BOX_PART_NAME
	bounding_box.Shape = Enum.PartType.Cylinder
	bounding_box.CollisionGroup = BOUNDING_BOX_COLLISION_GROUP
	bounding_box.Orientation = Vector3.new(0, 0, -90)
	bounding_box.Size = get_model_bounding_box_size(model)
	bounding_box.Transparency = 1
	bounding_box.Position = primary_part.Position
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

local data_table = dt.new({
	owned_by = dt.player_id,

	health = dt.atom(dt.f32),
	max_health = dt.atom(dt.f32),
	player_class = dt.atom(schema.player_class_field),

	inventory = inventory.inventory_field,

	-- Inventory should be replicated last
	[dt.FIELD_ORDER] = dt.orders({
		inventory = math.huge,
	}),
})

local character = {
	data_table = data_table,
}

function character.new(): Identity
	local self = {
		owned_by = 0,

		health = atom(0),
		max_health = atom(0),
		player_class = atom("none"),
		died = signal(),

		model = engine.world_model.new(),
		input_state = engine.input_state.new(),

		inventory = {},

		cframe = CFrame.identity,
		look_vector = Vector3.xAxis,
	} :: Identity

	if engine.IS_SERVER then
		effect(function()
			local player_class = self.player_class()
			local player_class_definition = schema.player_class_definitions[player_class]

			inventory.reset(self)
			inventory.apply_inventory_slots_definition(self, player_class_definition.inventory_slots)
			character.apply_player_class_definition(self, player_class_definition)
		end)

		-- The client only listens to inputs for their own character, so only the server sets this up
		character.init_input_state(self)
	end

	return self
end

function character.init(self: Identity)
	subscribe(self.health :: () -> number, function(state: number, prev: number)
		if prev > 0 and state <= 0 then
			self.died:fire()
			self.model:lock(true)
		end
	end)

	-- If we added any items to the inventory before insertion, make sure they're all inserted as well
	if engine.IS_SERVER then
		inventory.init(self)
	end
end

-- Forward inputs to the character's items
function character.init_input_state(self: Identity)
	self.input_state.on_input:connect(function(input_event: InputEvent)
		if not character.is_dead(self) then
			inventory.on_input(self, input_event)
		end
	end)
end

function character.update(self: Identity)
	self.cframe = self.model:get_pivot()
end

function character.client_update(self: Identity)
	if self.model:is_loaded() then
		self.cframe = self.model:get_pivot()
	end
end

function character.destroy(self: Identity)
	-- Destroy all items
	if engine.IS_SERVER then
		inventory.reset(self)
	end

	self.model:destroy()
end

function character.is_dead(self: Identity)
	if not self.model:is_loaded() then
		return true
	end

	-- We're out of play
	if self.model:is_locked() then
		return true
	end

	return self.health() <= 0
end

function character.apply_player_class_definition(self: Identity, definition: PlayerClassDefinition?)
	definition = definition or schema.player_class_definitions[self.player_class()]

	self.health(definition.health)
	self.max_health(definition.max_health)
end

function character.set_items(self: Identity, items: { [string]: string }) end

function character.get_name(self: Identity): string
	if self.model:is_loaded() then
		return self.model.instance.Name
	end

	return "character"
end

function character.load_model(self: Identity, model: Model)
	if model == self.model.instance then
		return
	end

	if engine.IS_SERVER then
		set_model_children_collision(model)
		create_bounding_box(model)
		create_item_grips(model)
	end

	if engine.IS_CLIENT then
		model.Archivable = true
	end

	self.model.instance = model
	self.model.primary_part = model.PrimaryPart
end

function character.unload_model(self: Identity) end

function character.bounding_box(self: Identity): BasePart?
	if self.model:is_loaded() then
		return self.model.instance:FindFirstChild(BOUNDING_BOX_PART_NAME) :: BasePart?
	end

	return nil
end

function character.spawn(self: Identity)
	-- Reset values to defaults (as specified by the class definition)
	character.apply_player_class_definition(self)

	self.model:lock(false)

	-- TODO: Determine spawn position
	self.model:pivot_to(CFrame.new(0, 10, 0))
end

-- TODO: Don't use recursive FindFirstChild
function character.get_item_grip(self: Identity, option: ModelAttachOption): Motor6D
	return self.model.instance:FindFirstChild(option .. "_grip", true) :: Motor6D
end

function character.add_item(self: Identity, item_name: string, slot_name: string?): Item
	local new_item = item_schema.new_item(item_name)
	new_item.owner = self

	if slot_name then
		inventory.add_item_to_slot(self, new_item, slot_name)
	else
		inventory.add_item(self, new_item)
	end

	return new_item
end

return character
