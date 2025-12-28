local inputs = require("./inputs")
local signal = require("@utils/signal")

type Signal<T> = signal.Identity<T>
export type Input = inputs.Input

export type InputEventState = "pressed" | "holding" | "released"

export type InputEvent = {
	name: Input,
	state: InputEventState,
	pressed_time: number,
}

local NEXT_UPDATE = 0
local UPDATE_NOW = -1

local MOUSE_DELTA_EPSILON = 1e-3

local input_state = {}
input_state.__index = input_state

export type Identity = setmetatable<
	{
		active_inputs: { [Input]: InputEvent },

		-- Input name to transition timestamp
		transitioning_to_hold: { [Input]: number },
		transitioning_to_release: { [Input]: number },

		mouse_delta: Vector2,
		current_mouse_position: Vector2,
		is_mouse_locked: boolean,

		on_input: Signal<InputEvent>,
	},
	typeof(input_state)
>

function input_state.new(): Identity
	local self = {
		active_inputs = {},
		transitioning_to_hold = {},
		transitioning_to_release = {},

		mouse_delta = Vector2.new(),
		current_mouse_position = Vector2.new(),
		is_mouse_locked = false,

		on_input = signal(),
	}
	setmetatable(self, input_state)

	return self
end

-- Use to also normalize the delta
function input_state.set_mouse_delta(self: Identity, mouse_delta: Vector2)
	if mouse_delta.Magnitude < MOUSE_DELTA_EPSILON then
		self.mouse_delta = Vector2.new()
	else
		self.mouse_delta = mouse_delta.Unit
	end
end

function input_state.set_inputs(self: Identity, input_table: { [Input]: true })
	for input_name, event in self.active_inputs do
		if not input_table[input_name] and event.state ~= "released" then
			self:release(input_name)
		end
	end

	for input_name in input_table do
		if not self.active_inputs[input_name] then
			self:hold(input_name)
		end
	end
end

function input_state.hold(self: Identity, input: Input): InputEvent
	local input_event = self.active_inputs[input]
	if input_event then
		return input_event
	end

	input_event = {
		name = input,
		state = "pressed",
		pressed_time = workspace:GetServerTimeNow(),
	}

	self.active_inputs[input] = input_event
	self.transitioning_to_hold[input] = NEXT_UPDATE

	return input_event
end

function input_state.press_for(self: Identity, input: Input, time_until_release: number): InputEvent
	local input_event = self:hold(input)
	self.transitioning_to_release[input] = input_event.pressed_time + time_until_release

	return input_event
end

-- Ensures the key will be released the next update
-- This is mainly for simulating bot controls
function input_state.press(self: Identity, input: Input): InputEvent
	local input_event = self:hold(input)
	self.transitioning_to_release[input] = NEXT_UPDATE

	return input_event
end

function input_state.release(self: Identity, input: Input)
	if not self.active_inputs[input] then
		return
	end

	self.transitioning_to_release[input] = NEXT_UPDATE
end

function input_state.cancel_release(self: Identity, input: Input)
	self.transitioning_to_release[input] = nil
end

-- This is awful. What was I thinking???
function input_state.update(self: Identity)
	local current_time = workspace:GetServerTimeNow()

	for input_name, input_event in self.active_inputs do
		if self.transitioning_to_hold[input_name] then
			if self.transitioning_to_hold[input_name] == UPDATE_NOW then
				self.transitioning_to_hold[input_name] = nil
				input_event.state = "holding"

				self.on_input:fire(input_event) -- Fire holding
			else
				self.transitioning_to_hold[input_name] = UPDATE_NOW
				self.on_input:fire(input_event) -- Fire pressed
			end
		elseif input_event.state == "released" then
			self.active_inputs[input_name] = nil -- Remove from active inputs
		end
	end

	for input_name, time_to_release in self.transitioning_to_release do
		if current_time >= time_to_release or time_to_release == UPDATE_NOW then
			self.active_inputs[input_name].state = "released"
			self.on_input:fire(self.active_inputs[input_name]) -- Fire released

			self.transitioning_to_release[input_name] = nil
		elseif time_to_release == NEXT_UPDATE then
			self.transitioning_to_release[input_name] = UPDATE_NOW
		end
	end
end

return input_state
