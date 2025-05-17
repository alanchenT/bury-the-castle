local Types = require("@Types")
local BaseItem = require("../BaseItem")
local Timer = require("@Shared/Utilities/Timer")
local HeldItem = require("./HeldItem")
local PrimerCharge = require("@Shared/Projectiles/Scripts/PrimerCharge")

type InputInfo = Types.InputInfo
type BaseItem = BaseItem.BaseItem
type Timer = Timer.Timer
type TimerStatus = Timer.TimerStatus

local function new(self: BaseItem): BaseItem
	self.Values.Params = {
		Mode = 1,
	}

	self.OnInput:Connect(function(inputInfo: InputInfo)
		if not self.IsActive then
			return
		end

		if inputInfo.State ~= "BEGIN" then
			return
		end

		local slot = HeldItem.GetSlot(self)
		if not slot then
			return
		end

		if inputInfo.Name == slot.Input then
			local newMode = self.Values.Params.Mode
			newMode += 1

			if newMode > #PrimerCharge.FuseSettings then
				newMode = 1
			end

			self.Values.Params.Mode = newMode
		end
	end)

	HeldItem.new(self)

	return self
end

return {
	new = new,
}
