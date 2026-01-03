local engine = require("@engine")
local dt = require("@engine/dt")
local types = require("../types")
local schema = require("../../characters")

type Input = engine.Input
type InputEvent = engine.InputEvent
type Entity = engine.Entity
type ItemActivationEvent = types.ItemActivationEvent
type Character = types.Identity
type Item = types.Item
type SlotName = types.SlotName
type Inventory = types.Inventory

local inventory = {}

--[[
	Converts {[slot_name]: inventory_slot} to {[slot_name]: item_id} for serialization
]]
inventory.inventory_field = dt.transform(dt.map(schema.inventory_slot_name_field, dt.entity_id), {
	transform = function(value: Inventory)
		local result = {}

		for slot_name, slot in value do
			local item = slot.item :: Entity?
			if item then
				result[slot_name] = item.id
			end
		end

		return result :: { [SlotName]: number }
	end,
	reconcile = function(value: { [SlotName]: number }, target: Character, field_name: string?)
		for slot_name, entity_id in value do
			local item = engine.from_net_id(entity_id)

			-- New inventory slot
			if not target.inventory[slot_name] then
				inventory.new_slot(target, slot_name)
			end

			target.inventory[slot_name].item = item :: Item
		end

		-- Delete slots
		for slot_name in target.inventory do
			if not value[slot_name] then
				target.inventory[slot_name] = nil
			end
		end
	end,
})

function inventory.init(self: Character)
	for slot_name, slot in self.inventory do
		local item = slot.item

		if item == nil then
			continue
		end

		-- TODO: Entity cast
		engine.insert(item)
	end
end

function inventory.new_slot(self: Character, slot_name: SlotName)
	local inventory_slots_definition = schema.player_class_definitions[self.player_class()].inventory_slots

	-- DUMB: Stringleton cast
	self.inventory[slot_name] = {
		name = slot_name,
		input = inventory_slots_definition[slot_name] or "invalid" :: "invalid",
		item = nil,
	}
end

function inventory.apply_inventory_slots_definition(self: Character, slots: { [SlotName]: Input })
	for slot_name, input in slots do
		local existing_slot = self.inventory[slot_name]
		if existing_slot then
			existing_slot.input = input
			continue
		end

		self.inventory[slot_name] = {
			name = slot_name,
			input = input,
			item = nil,
		}
	end
end

-- Ignores any slot restrictions
function inventory.add_item_to_slot(self: Character, item: Item, slot_name: SlotName)
	local slot = self.inventory[slot_name]
	assert(slot, `Tried to add item to non-existent slot {slot_name}`)
	engine.insert(item)
	slot.item = item
end

function inventory.add_item(self: Character, item: Item): SlotName
	local slot_name = schema.get_slot_for_item(item, self.player_class())
	self.inventory[slot_name].item = item
	engine.insert(item)
	return slot_name
end

function inventory.set_slot_active(self: Character, slot_name: SlotName, input_event: InputEvent)
	local slot = self.inventory[slot_name]
	if not slot then
		return
	end

	local item = slot.item
	if not item then
		return
	end

	-- If the item is already active, treat this as a typical input
	local is_active = item.is_active
	if is_active then
		item.on_input:fire(input_event)
		return
	end

	-- Only the pressed state will trigger item activations
	if input_event.state ~= "pressed" then
		return
	end

	local activation_event = {
		item = item,
		input_event = input_event,
		is_active = not item.is_active,
	} :: ItemActivationEvent

	for other_slot_name, other_slot in self.inventory do
		if other_slot == slot then
			continue
		end

		if not other_slot.item then
			continue
		end

		-- FIXME: Fires too many times!
		other_slot.item.on_other_item_set_active:fire(activation_event)
	end

	item.on_set_active:fire(activation_event)
end

function inventory.on_input(self: Character, input_event: InputEvent)
	local slot_to_set_active: SlotName? = nil

	local items = {}

	for slot_name, slot in self.inventory do
		local item = slot.item

		if item == nil then
			continue
		end

		if slot.input == input_event.name then
			slot_to_set_active = slot_name
			break
		end

		table.insert(items, item)
	end

	if slot_to_set_active ~= nil then
		inventory.set_slot_active(self, slot_to_set_active, input_event)
	else
		for i, item in items do
			item.on_input:fire(input_event)
		end
	end
end

function inventory.reset(self: Character)
	for slot_name, slot in self.inventory do
		if slot.item then
			engine.destroy(slot.item :: Entity)
		end
	end

	table.clear(self.inventory)
end

return inventory
