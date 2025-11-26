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
	ItemName: string?,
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
		local existingSlot = self.Slots[slotName]
		if existingSlot then
			existingSlot.Input = input
			continue
		end

		self.Slots[slotName] = {
			Name = slotName,
			Input = input,
			ItemName = nil,
			Item = nil,
		} :: InventorySlot
	end
end

-- Ignores any slot restrictions
function Inventory.AddItemToSlot(self: Inventory, item: BaseItem, slotName: string): ()
	assert(self.Slots[slotName], `Tried to add item to non-existent slot {slotName}`)

	local slot = self.Slots[slotName]
	slot.ItemName = item.Name
	slot.Item = item
end

function Inventory.AddItem(self: Inventory, item: BaseItem, playerClass: PlayerClass?): string
	local slotName = getItemSlotName(item, playerClass)
	self:AddItemToSlot(item, slotName)
	return slotName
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

function Inventory.SetActive(self: Inventory, slotName: string, inputInfo: InputInfo?): ()
	local items = self:GetItems()

	local slot = self.Slots[slotName]
	if not slot then
		return
	end

	local item = slot.Item
	if not item then
		return
	end

	inputInfo = inputInfo or { Name = slot.Input, State = "BEGIN" } :: InputInfo

	-- Already active, so just fire a normal input
	local isActive = item.IsActive
	if isActive then
		item.OnInput:Fire(inputInfo)
		return
	end

	if inputInfo.State ~= "BEGIN" then
		return
	end

	for i, otherItem in items do
		if item == otherItem then
			continue
		end

		-- FIXME: Fires too many times!
		otherItem.OnOtherItemSetActive:Fire(item, inputInfo, not item.IsActive)
	end

	item.OnSetActive:Fire(inputInfo, not item.IsActive)
end

function Inventory.OnInput(self: Inventory, inputInfo: InputInfo)
	local slotToSetActive: string? = nil

	for slotName, slot in self.Slots do
		local item = slot.Item

		if item == nil then
			continue
		end

		if slot.Input == inputInfo.Name then
			slotToSetActive = slotName
			break
		end
	end

	if slotToSetActive ~= nil then
		self:SetActive(slotToSetActive, inputInfo)
	else
		for i, item in self:GetItems() do
			item.OnInput:Fire(inputInfo)
		end
	end
end

function Inventory.RemoveSlot(self: Inventory, slotName: string): BaseItem?
	local existingSlot = self.Slots[slotName]
	if not existingSlot then
		return nil
	end

	self.Slots[slotName] = nil

	return existingSlot.Item
end

function Inventory.RemoveItemFromSlot(self: Inventory, slotName: string): BaseItem?
	local existingSlot = self.Slots[slotName]
	if not existingSlot then
		return nil
	end

	local item = existingSlot.Item
	existingSlot.Item = nil

	return item
end

function Inventory.DestroyItems(self: Inventory): ()
	for slotName, slot in self.Slots do
		if slot.Item then
			slot.Item:Destroy()
		end

		slot.Item = nil
	end
end

function Inventory.ClearItems(self: Inventory): ()
	for slotName, slot in self.Slots do
		if slot.Item then
			slot.Item:Destroy()
		end

		slot.Item = nil
		slot.ItemName = nil
	end
end

function Inventory.ClearSlots(self: Inventory): ()
	for slotName, slot in self.Slots do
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
