local Types = require("@Types")
local BaseItem = require("../BaseItem")

type InputInfo = Types.InputInfo
type BaseItem = BaseItem.BaseItem

return function(self: BaseItem): BaseItem
	self.Values.Count = 1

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

	return self
end
