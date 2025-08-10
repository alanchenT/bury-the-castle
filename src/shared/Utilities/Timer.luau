local Globals = require("@Shared/Globals")
local Signal = require("@Utilities/Signal")
local NumberValue = require("@Utilities/NumberValue")

type Signal<T...> = Signal.Signal<T...>
type NumberValue = NumberValue.NumberValue

export type TimerStatus = "COMPLETED" | "RESET" | "PAUSED"

local MAX = (2 ^ 13) - 1

local Timer = {}
Timer.__index = Timer

type Fields = {
	EndTime: number,
	StartTime: number,

	IsActive: boolean,

	Ended: Signal<TimerStatus, number>,
	Duration: NumberValue,

	Progress: number,
}

export type Timer = setmetatable<Fields, { __index: typeof(Timer) }>

function Timer.GetProgressRatio(self: Timer): number
	return self.Progress / MAX
end

-- For serialization
function Timer.GetProgress(self: Timer): number
	return math.round(self.Progress)
end

function Timer.GetElapsedTime(self: Timer): number
	if not self.IsActive then
		return -1
	end

	return workspace:GetServerTimeNow() - self.StartTime
end

function Timer.Start(self: Timer): ()
	self.Progress = 0

	self.IsActive = true
	self.StartTime = workspace:GetServerTimeNow()

	self.EndTime = self.StartTime + self.Duration.Value
end

function Timer.Update(self: Timer): ()
	if not self.IsActive then
		return
	end

	local increment = (MAX / self.Duration.Value) * Globals.DELTA_TIME

	self.Progress = math.clamp(self.Progress + increment, 0, MAX)

	if self.Progress == MAX or workspace:GetServerTimeNow() >= self.EndTime then
		self.Progress = MAX
		self.IsActive = false
		self.Ended:Fire("COMPLETED", self.EndTime - self.StartTime)
	end
end

function Timer.Pause(self: Timer): ()
	self.IsActive = false
	self.Ended:Fire("PAUSED", os.clock() - self.StartTime)
end

function Timer.Reset(self: Timer): ()
	self.Progress = 0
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

		Progress = 0,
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
