local inputs = require("./inputs")

export type Input = inputs.Input

export type InputInfoState = "pressed" | "holding" | "released"

export type input_info = {
	name: Input,
	state: InputInfoState,
	pressed_time: number,
}

local NEXT_UPDATE = 0
local UPDATE_NOW = -1

local MOUSE_DELTA_EPSILON = 1e-3

local input_state = {}
input_state.__index = input_state

export type Identity = setmetatable<
	{
		active_inputs: { [Input]: input_info },

		-- Input name to transition timestamp
		transitioning_to_hold: { [Input]: number },
		transitioning_to_release: { [Input]: number },

		mouse_delta: Vector2,
		current_mouse_position: Vector2,
		is_mouse_locked: boolean,
	},
	{ __index: typeof(input_state) }
>

function input_state.new(): Identity
	local self = {
		active_inputs = {},
		transitioning_to_hold = {},
		transitioning_to_release = {},

		mouse_delta = Vector2.new(),
		current_mouse_position = Vector2.new(),
		is_mouse_locked = false,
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
	for input_name, state in self.active_inputs do
		if not input_table[input_name] then
			self:release(input_name)
		end
	end

	for input_name, state in input_table do
		if not self.active_inputs[input_name] then
			self:hold(input_name)
		end
	end
end

function input_state.hold(self: Identity, input: Input): input_info
	local input_info = self.active_inputs[input]
	if input_info then
		return input_info
	end

	input_info = {
		name = input,
		state = "pressed",
		pressed_time = workspace:GetServerTimeNow(),
	}

	self.active_inputs[input] = input_info
	self.transitioning_to_hold[input] = NEXT_UPDATE

	return input_info
end

function input_state.press_for(self: Identity, input: Input, timeUntilRelease: number)
	local input_info = self:hold(input)
	self.transitioning_to_release[input] = input_info.pressed_time + timeUntilRelease
end

-- Ensures the key will be released the next update
-- This is mainly for simulating bot controls
function input_state.press(self: Identity, input: Input)
	self:hold(input)
	self.transitioning_to_release[input] = NEXT_UPDATE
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

	for input_name, input_info in self.active_inputs do
		if self.transitioning_to_hold[input_name] then
			if self.transitioning_to_hold[input_name] == UPDATE_NOW then
				self.transitioning_to_hold[input_name] = nil
				input_info.state = "holding"
			else
				self.transitioning_to_hold[input_name] = UPDATE_NOW
			end
		elseif input_info.state == "released" then
			self.active_inputs[input_name] = nil -- Remove from active inputs
		end
	end

	for input_name, time_to_release in self.transitioning_to_release do
		if current_time >= time_to_release or time_to_release == UPDATE_NOW then
			self.transitioning_to_release[input_name] = nil
			self.active_inputs[input_name].state = "released"
		elseif time_to_release == NEXT_UPDATE then
			self.transitioning_to_release[input_name] = UPDATE_NOW
		end
	end
end

return input_state
