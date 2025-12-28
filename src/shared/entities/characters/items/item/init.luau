local engine = require("@engine")
local dt = engine.dt
local schema = require("../items")
local types = require("./types")
local character_types = require("../types")
local signal = require("@utils/signal")
local item_world_model = require("@self/item_world_model")

type Input = engine.Input
type Character = character_types.Identity
export type ModelMotorOffsetData = types.ModelMotorOffsetData
export type ItemActivationEvent = types.ItemActivationEvent
export type ItemDefinition = types.ItemDefinition
export type Identity = types.Identity

local data_table = dt.new({
	name = schema.item_type_field,
	owner = dt.entity_ref,
})

local item = {
	data_table = data_table,
}

function item.new(name: string?): Identity
	local self = {
		name = name or "",
		owner = nil,
		is_active = false,

		has_model = false,

		model = engine.world_model.new(),
		model_attach = "right_hand",

		on_input = signal(),
		on_other_item_set_active = signal(),
		on_set_active = signal(),
	}

	self.model.should_interpolate = false

	return self :: Identity
end

function item.init(self: Identity)
	item.set_owner(self)
end

function item.update(self: Identity) end

function item.client_update(self: Identity) end

function item.destroy(self: Identity)
	self.model:destroy()
end

function item.definition<T>(self: Identity): T
	return schema.definitions[self.name]
end

function item.load_model(self: Identity, model: Model)
	item_world_model.init(self, model)
end

function item.set_owner(self: Identity, owner: Character?)
	if owner ~= nil then
		self.owner = owner
	end

	if self.owner == nil then
		item.remove_owner(self)
		return
	end

	local definition = schema.definitions[self.name]

	if definition.tags and definition.tags.always_active then
		-- Forcefully set the item active, ignoring all other items
		self.on_set_active:fire({
			is_active = true,
			item = self,
			input_event = {
				name = "invalid",
				state = "released",
				pressed_time = -1,
			},
		})
	end
end

function item.remove_owner(self: Identity)
	self.owner = nil

	-- Always set inactive when there's no characer
	self.on_set_active:fire({
		is_active = false,
		item = self,
		input_event = {
			name = "invalid",
			state = "released",
			pressed_time = -1,
		},
	})
end

function item.on_set_active(self: Identity, event: ItemActivationEvent)
	self.is_active = event.is_active
end

function item.equip(self: Identity)
	self.is_active = true

	self.model:set_transparency(0)
	item_world_model.attach(self)
end

function item.unequip(self: Identity)
	self.is_active = false

	self.model:set_transparency(1)
	item_world_model.detach(self)
	-- Stop animations
end

return item
