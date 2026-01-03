local Players = game:GetService("Players")

local engine = require("@engine")
local dt = engine.dt
local schema = require("../characters")
local types = require("./types")
local signal = require("@utils/signal")
local inventory = require("@self/inventory")
local item_schema = require("./items")
local players = engine.players
local player_records = require("@engine/server/player_records")

local charm = require("@pkg/charm")
local atom = charm.atom
local subscribe = charm.subscribe

type PlayerClass = types.PlayerClass
type CharacterDefinition = types.CharacterDefinition
type Item = types.Item
type ModelAttachOption = types.ModelAttachOption
export type Identity = types.Identity

local data_table = dt.new({
	name = schema.character_type_field,
	owned_by = dt.player_id,

	health = dt.atom(dt.f32),
	max_health = dt.atom(dt.f32),
	player_class = dt.atom(schema.player_class_field),

	cframe = dt.filter(dt.cframe, function(context, field_name)
		return if not engine.is_owned_by_player(context.entity) then dt.PASS else dt.FAIL
	end),

	inventory = inventory.inventory_field,

	-- Ensure that the inventory is resolved last
	[dt.FIELD_ORDER] = dt.orders({
		inventory = math.huge,
	}),
})

local character = {
	data_table = data_table,
}

function character.new(): Identity
	local self = {
		name = "none",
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

	return self
end

function character.init(self: Identity)
	self.model:set_entity_id(self)

	if engine.is_owned_by_player(self) then
		-- Player characters will use default Roblox replication
		self.model.is_replicated = true
		self.model.should_interpolate = false
	end

	-- Client sets input state to their own
	if engine.is_owned_locally(self) then
		self.input_state = engine.local_input_state
	end

	character.apply_definition(self)
	character.init_input_state(self)

	subscribe(self.health :: () -> number, function(state: number, prev: number)
		if prev > 0 and state <= 0 then
			self.died:fire()

			self.model:lock(true)
		end
	end)

	if engine.IS_SERVER then
		subscribe(self.player_class :: () -> PlayerClass, function()
			inventory.reset(self)
			character.apply_definition(self)
		end)
	end

	-- If we added any items to the inventory before insertion, make sure they're all inserted as well
	if engine.IS_SERVER then
		inventory.init(self)
	end
end

-- Forward inputs to the character's items
function character.init_input_state(self: Identity)
	self.input_state.on_input:connect(function(input_event)
		if not character.is_dead(self) then
			inventory.on_input(self, input_event)
		end
	end)
end

function character.update(self: Identity)
	self.cframe = self.model:get_pivot()

	if self.player_record then
		for i, command in self.player_record.processed_commands do
			self.input_state:set_inputs(command.inputs)
			self.input_state:update() -- Or is it outside the loop?
		end

		self.look_vector = self.player_record:look_vector()
	end
end

function character.client_update(self: Identity)
	if engine.is_owned_by_player(self) and self.model:is_loaded() then
		self.cframe = self.model:get_pivot()
	else
		self.model:client_update(self.cframe)
	end

	if self.owned_by == engine.local_player_id then
		self.look_vector = workspace.CurrentCamera.CFrame.LookVector
	end
end

function character.destroy(self: Identity)
	-- Destroy all items
	if engine.IS_SERVER then
		inventory.reset(self)
	end

	self.model:destroy()
end

function character.player_instance(self: Identity): Player?
	if not self.player_record then
		return nil
	end

	return self.player_record.player_instance
end

-- Call before engine.insert
function character.set_player(self: Identity, player: Player)
	local player_id = players.get_player_id(player)

	self.owned_by = player_id
	self.player_record = player_records.from_player_id(player_id)

	-- Player characters will use default Roblox replication
	self.model.is_replicated = true
	self.model.should_interpolate = false
end

function character.pivot_to(self: Identity, cframe: CFrame)
	self.model:pivot_to(cframe)
	self.cframe = cframe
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

function character.apply_definition(self: Identity)
	local definition_name = if self.name == "none" then self.player_class() else self.name
	local definition = schema.definitions[definition_name]

	inventory.apply_inventory_slots_definition(self, definition.inventory_slots)

	self.health(definition.health)
	self.max_health(definition.max_health)

	if definition.models then
		if not (engine.IS_CLIENT and self.model.is_replicated) then
			character.load_model(self, schema.models[definition_name].default)
		end
	end

	if engine.IS_SERVER then
		local player_instance = character.player_instance(self)
		if player_instance then
			player_instance.Character = self.model.instance
		end
	end

	if engine.is_owned_locally(self) then
		self.model:set_model(Players.LocalPlayer.Character :: Model)
	end
end

function character.set_items(self: Identity, items: { [string]: string }) end

function character.get_name(self: Identity): string
	if self.model:is_loaded() then
		return self.model.instance.Name
	end

	return "character"
end

function character.load_model(self: Identity, model: Model)
	if self.model:is_loaded() and model.Name == self.model.instance.Name then
		return
	end

	self.model:load_clone_of(model)
end

function character.unload_model(self: Identity) end

function character.bounding_box(self: Identity): BasePart?
	if self.model:is_loaded() then
		return self.model.instance:FindFirstChild("bounding_box") :: BasePart?
	end

	return nil
end

function character.humanoid_description(self: Identity): HumanoidDescription
	return self.model.instance:FindFirstChildOfClass("HumanoidDescription") :: HumanoidDescription
end

function character.prepare_spawn(self: Identity)
	-- Reset values to defaults (as specified by the class definition)
	character.apply_definition(self)

	-- TODO: Determine spawn position
	self.model:pivot_to(CFrame.new(0, 10, 0))
end

function character.spawn(self: Identity)
	character.prepare_spawn(self)

	self.model:lock(false)
end

-- TODO: Don't use recursive FindFirstChild
function character.get_item_grip(self: Identity, option: ModelAttachOption): Motor6D
	return self.model.instance:FindFirstChild(option .. "_grip", true) :: Motor6D
end

function character.add_item(self: Identity, item_name: string, slot_name: string?): Item
	local new_item = item_schema.new_item({
		name = item_name,
		owner = self,
	})

	if slot_name then
		inventory.add_item_to_slot(self, new_item, slot_name)
	else
		inventory.add_item(self, new_item)
	end

	return new_item
end

return character
