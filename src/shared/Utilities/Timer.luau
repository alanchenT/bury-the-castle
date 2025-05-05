local Signal = require("@Utilities/Signal")
local NumberValue = require("@Utilities/NumberValue")

type Signal<T...> = Signal.Signal<T...>
type NumberValue = NumberValue.NumberValue

export type TimerStatus = "COMPLETED" | "RESET" | "PAUSED"

local Timer = {}
Timer.__index = Timer

type Fields = {
	EndTime: number,
	StartTime: number,

	IsActive: boolean,

	Ended: Signal<TimerStatus, number>,
	Duration: NumberValue,
}

export type Timer = setmetatable<Fields, { __index: typeof(Timer) }>

function Timer.Start(self: Timer): ()
	self.IsActive = true
	self.StartTime = workspace:GetServerTimeNow()

	self.EndTime = self.StartTime + self.Duration.Value
end

-- This is dumb (false :: true)
function Timer.Update(self: Timer): ()
	if self.IsActive and workspace:GetServerTimeNow() >= self.EndTime then
		self.IsActive = false :: true
		self.Ended:Fire("COMPLETED", self.EndTime - self.StartTime)
	end
end

function Timer.Pause(self: Timer): ()
	self.IsActive = false
	self.Ended:Fire("PAUSED", os.clock() - self.StartTime)
end

function Timer.Reset(self: Timer): ()
	self.IsActive = false
	self.Ended:Fire("RESET", os.clock() - self.StartTime)
end

local function new(duration: number): Timer
	local self = {
		EndTime = -1,
		StartTime = -1,

		IsActive = false,

		Ended = Signal.new(),
		Duration = NumberValue.new(duration),
	}
	setmetatable(self, Timer)

	self.Duration.ValueChangedSignal:Connect(function(old: number, new: number)
		if self.IsActive then
			self.EndTime = self.StartTime + new
		end
	end)

	return self
end

return {
	new = new,
}
