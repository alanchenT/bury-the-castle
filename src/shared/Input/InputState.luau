local Inputs = require("@Core/Inputs")
local Signal = require("@Utilities/Signal")

type Signal<T...> = Signal.Signal<T...>

export type Input = keyof<typeof(Inputs)>

export type InputInfoState = "BEGIN" | "HOLD" | "END"

export type InputInfo = {
	Name: Input,
	State: InputInfoState,
}

export type InputTable = { [Input]: true }

local InputState = {}
InputState.__index = InputState

type Fields = {
	HeldInputs: InputTable,
	JustReleasedInputs: InputTable,
	JustHeldInputs: InputTable,

	LatestInputTime: number,

	OnInput: Signal<InputInfo>,
}

type Metatable = {
	__index: typeof(InputState),
}

export type InputState = setmetatable<Fields, Metatable>

function InputState.TriggerInput(self: InputState, inputName: Input, state: InputInfoState): ()
	self.OnInput:Fire({ Name = inputName, State = state })
end

function InputState.JustHeld(self: InputState, input: Input): boolean
	return self.JustHeldInputs[input] ~= nil
end

function InputState.IsHeld(self: InputState, input: Input): boolean
	return self.HeldInputs[input] ~= nil
end

function InputState.JustReleased(self: InputState, input: Input): boolean
	return self.JustReleasedInputs[input] ~= nil
end

-- This is dumb
function InputState.Hold(self: InputState, input: Input): ()
	local isHeld = self:IsHeld(input)
	if isHeld then
		return
	end

	self.JustHeldInputs[input] = true
end

function InputState.SetStates(self: InputState, states: InputTable): ()
	for inputName, state in self.HeldInputs do
		if not states[inputName] then
			self:Release(inputName)
		end
	end

	for inputName, state in states do
		if not self.HeldInputs[inputName] then
			self:Hold(inputName)
		end
	end
end

function InputState.GetStates(self: InputState): InputTable
	local states = {}

	for inputName, state in self.HeldInputs do
		states[inputName] = true
	end

	for inputName, state in self.JustHeldInputs do
		states[inputName] = true
	end

	-- Just in case?
	for inputName, state in self.JustReleasedInputs do
		states[inputName] = nil
	end

	return states
end

function InputState.Update(self: InputState): ()
	-- Handle the immediate input events first so we don't fire "BEGIN" and "HOLD" at the same update
	for input in self.JustHeldInputs do
		self:TriggerInput(input, "BEGIN")
		self.JustHeldInputs[input] = nil
		self.HeldInputs[input] = true
	end

	for input in self.JustReleasedInputs do
		self:TriggerInput(input, "END")
		self.JustReleasedInputs[input] = nil
		self.HeldInputs[input] = nil
	end

	-- Fire "Change" for held inputs
	for input in self.HeldInputs do
		self:TriggerInput(input, "HOLD")
	end
end

-- This is dumb
function InputState.Release(self: InputState, input: Input): ()
	local isHeld = self:IsHeld(input)
	if not isHeld then
		return
	end

	self.JustReleasedInputs[input] = true
end

function InputState.Press(self: InputState, input: Input, timeUntilRelease: number?): ()
	self:Hold(input)
	task.delay(timeUntilRelease or 0, self.Release, self, input)
end

local function new(): InputState
	local self = {
		HeldInputs = {},
		JustReleasedInputs = {},
		JustHeldInputs = {},

		LatestInputTime = 0,

		OnInput = Signal.new(),
	}
	setmetatable(self, InputState)

	return self
end

return {
	new = new,
}
