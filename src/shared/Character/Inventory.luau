local InputState = require("@Shared/Input/InputState")
local BaseItem = require("@Shared/Items/BaseItem")
local PlayerClass = require("./Definitions/PlayerClass")

type InputState = InputState.InputState
type Input = InputState.Input
type InputInfo = InputState.InputInfo
type BaseItem = BaseItem.BaseItem
type PlayerClass = PlayerClass.PlayerClass

export type InventorySlot = {
	Name: string,
	Input: Input,
	IsActive: boolean,
	Item: BaseItem?,
}

local function getItemSlotName(item: BaseItem, playerClass: PlayerClass?): string
	local itemDefinition = item.Definition
	local overrides = itemDefinition.ClassSpecificInventorySlots

	local slotName = itemDefinition.DefaultInventorySlot

	if playerClass and overrides and overrides[playerClass] then
		slotName = overrides[playerClass]
	end

	return slotName
end

local Inventory = {}
Inventory.__index = Inventory

type Fields = {
	Slots: {
		[string]: InventorySlot,
	},
}

export type Inventory = setmetatable<Fields, { __index: typeof(Inventory) }>

function Inventory.ApplySlotsDefinition(self: Inventory, slots: { [string]: Input }): ()
	for slotName, input in slots do
		self.Slots[slotName] = {
			Name = slotName,
			Input = input,
			Item = nil,
			IsActive = false,
		} :: InventorySlot
	end
end

-- Ignores any slot restrictions
function Inventory.AddItemToSlot(self: Inventory, item: BaseItem, slotName: string): ()
	assert(self.Slots[slotName], `Tried to add item to non-existent slot {slotName}`)

	local slot = self.Slots[slotName]
	slot.Item = item
end

function Inventory.AddItem(self: Inventory, item: BaseItem, playerClass: PlayerClass?): ()
	self:AddItemToSlot(item, getItemSlotName(item, playerClass))
end

function Inventory.GetItems(self: Inventory): { BaseItem }
	local items = {}

	for slotName, slot in self.Slots do
		local item = slot.Item

		if item == nil then
			continue
		end

		table.insert(items, item)
	end

	return items
end

function Inventory.OnInput(self: Inventory, inputInfo: InputInfo)
	local itemToEquip: BaseItem.BaseItem? = nil

	local items = self:GetItems()

	for slotName, slot in self.Slots do
		local item = slot.Item

		if item == nil then
			continue
		end

		if slot.Input == inputInfo.Name then
			itemToEquip = item
			break
		end
	end

	if itemToEquip ~= nil then
		for i, item in items do
			if item == itemToEquip then
				continue
			end

			-- Unequip all other items
			item.OnOtherItemSetActive:Fire(itemToEquip, inputInfo, not itemToEquip.IsActive)
		end

		itemToEquip.OnSetActive:Fire(inputInfo, not itemToEquip.IsActive)
	else
		for i, item in items do
			item:OnInput(inputInfo)
		end
	end
end

function Inventory.ClearSlots(self: Inventory): ()
	for slotName, slot in self do
		self.Slots[slotName] = nil
	end
end

local function new(): Inventory
	local self = {
		Slots = {},
	}
	setmetatable(self, Inventory)

	return self
end

return {
	new = new,
}
