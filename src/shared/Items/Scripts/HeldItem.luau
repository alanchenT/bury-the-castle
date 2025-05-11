local Types = require("@Types")
local BaseItem = require("../BaseItem")
local Timer = require("@Shared/Utilities/Timer")

type InputInfo = Types.InputInfo
type BaseItem = BaseItem.BaseItem
type Timer = Timer.Timer
type TimerStatus = Timer.TimerStatus

return function(self: BaseItem): BaseItem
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
		if otherItem.Definition.Module == "HeldItem" and state then
			self:Unequip()
		end
	end)

	self.OnInput:Connect(function(inputInfo: InputInfo)
		if not self.IsActive then
			return
		end
	end)

	return self
end
