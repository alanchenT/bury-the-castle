local Types = require("@Types")
local BaseItem = require("../BaseItem")
local Timer = require("@Shared/Utilities/Timer")
local Simulation = require("@Core/Simulation/Simulation")
local Character = require("@Shared/Character/Character")
local Inventory = require("@Shared/Character/Inventory")

type InputInfo = Types.InputInfo
type BaseItem = BaseItem.BaseItem
type Timer = Timer.Timer
type TimerStatus = Timer.TimerStatus
type InventorySlot = Inventory.InventorySlot
type Character = Character.Character

local function getSlot(self: BaseItem): InventorySlot?
	local character = Simulation.FromId(self.OwnerId) :: Character?
	if not character then
		return nil
	end

	local inventory = character.Inventory
	for slotName, slot in inventory.Slots do
		if slot.Item == self then
			return slot
		end
	end

	return nil
end

local function new(self: BaseItem): BaseItem
	self.Values.Count = math.min(self.Values.MaxCount, self.Values.Count)

	local timer = self:AddTimer("Cooldown", self.Values.Cooldown)
	timer.Ended:Connect(function(status: TimerStatus)
		if status ~= "COMPLETED" then
			return
		end

		self.Values.Count += self.Values.CountRestored

		-- Keep restoring until we're full
		if self.Values.Count < self.Values.MaxCount then
			timer:Start()
		end
	end)

	self.OnSetActive:Connect(function(inputInfo: InputInfo, state: boolean)
		if state then
			self:Equip()
		end
	end)

	self.OnOtherItemSetActive:Connect(function(otherItem: BaseItem, inputInfo: InputInfo, state: boolean)
		if otherItem.Definition.Tags.HeldItem and state then
			self:Unequip()
		end
	end)

	return self
end

return {
	new = new,
	GetSlot = getSlot,
}
