local engine = require("@engine")
local dt = engine.dt
local signal = require("@utils/signal")

local charm = require("@pkg/charm")
local atom = charm.atom
local computed = charm.computed

type Atom<T> = charm.Atom<T>
type Selector<T> = charm.Selector<T>
type Signal<T> = signal.Identity<T>

export type TimerEndedEvent = {
	state: "paused" | "completed" | "reset",
	ran_for: number,
}

local MAX_PROGRESS = 255

local timer = {}
timer.__index = timer

timer.timer_field = dt.transform(dt.u8, {
	transform = function(value: Identity)
		return value.progress
	end,

	reconcile = function(value: number, target: any, field_name: string?)
		target[field_name].progress = value
	end,
})

timer.mispredict_evaluator = function(predicted: number, actual: number): boolean
	return math.abs(predicted - actual) > 1
end

export type Identity = setmetatable<{
	duration: Selector<number>,
	is_active: boolean,
	progress: number,

	start_time: Atom<number>,
	end_time: Selector<number>,

	ended: Signal<TimerEndedEvent>,
}, typeof(timer)>

function timer.new(duration: number?): Identity
	local duration_atom = atom(duration or 0)
	local start_time_atom = atom(0)

	local self = {
		duration = duration_atom,
		is_active = false,
		progress = 0,

		start_time = start_time_atom,
		end_time = computed(function()
			return start_time_atom() + duration_atom()
		end),

		ended = signal(),
	}
	setmetatable(self, timer)

	return self :: Identity
end

function timer.start(self: Identity)
	self.progress = 0
	self.is_active = true
	self.start_time(workspace:GetServerTimeNow())
end

function timer.update(self: Identity)
	if not self.is_active then
		return
	end

	local increment = (MAX_PROGRESS / self.duration()) * engine.constants.DELTA_TIME

	self.progress = math.clamp(self.progress + increment, 0, MAX_PROGRESS)

	if self.progress == MAX_PROGRESS or workspace:GetServerTimeNow() >= self.end_time() then
		self.progress = MAX_PROGRESS
		self.is_active = false

		self.ended:fire({
			state = "completed",
			ran_for = self.end_time() - self.start_time(),
		})
	end
end

-- Resume with timer.is_active = true
function timer.pause(self: Identity)
	self.is_active = false

	self.ended:fire({
		state = "paused",
		ran_for = workspace:GetServerTimeNow() - self.start_time(),
	})
end

function timer.resume(self: Identity)
	self.is_active = true
end

function timer.reset(self: Identity)
	self.progress = 0
	self.is_active = false

	self.ended:fire({
		state = "reset",
		ran_for = workspace:GetServerTimeNow() - self.start_time(),
	})
end

function timer.progress_ratio(self: Identity): number
	return self.progress / MAX_PROGRESS
end

function timer.set_progress(self: Identity, ratio: number)
	local old_progress = self.progress
	self.progress = math.clamp(ratio * MAX_PROGRESS, 0, MAX_PROGRESS)
end

function timer.set_duration(self: Identity, duration: number)
	self.duration(duration)
end

return timer
