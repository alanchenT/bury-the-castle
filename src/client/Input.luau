local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")

local Types = require("@Types")
local InputState = require("@Shared/Input/InputState")

export type Input = Types.Input
export type InputInfo = InputState.InputInfo

local DEFAULT_KEYBINDS: { [EnumItem]: Input } = {
	[Enum.UserInputType.MouseButton1] = "MOUSE1",
	[Enum.UserInputType.MouseButton2] = "MOUSE2",
	[Enum.UserInputType.MouseButton3] = "MOUSE3",
	[Enum.KeyCode.Space] = "SPACE",

	[Enum.KeyCode.R] = "R",
	[Enum.KeyCode.F] = "F",
	[Enum.KeyCode.E] = "E",

	[Enum.KeyCode.Z] = "Z",
	[Enum.KeyCode.X] = "X",
	[Enum.KeyCode.C] = "C",

	[Enum.KeyCode.V] = "V",

	-- UI inputs
	[Enum.KeyCode.M] = "M",
	[Enum.KeyCode.N] = "N",
	[Enum.KeyCode.L] = "L",
	[Enum.KeyCode.Period] = "PERIOD",
	[Enum.KeyCode.Comma] = "COMMA",

	[Enum.KeyCode.W] = "W",
	[Enum.KeyCode.A] = "A",
	[Enum.KeyCode.S] = "S",
	[Enum.KeyCode.D] = "D",

	[Enum.KeyCode.One] = "1",
	[Enum.KeyCode.Two] = "2",
	[Enum.KeyCode.Three] = "3",
	[Enum.KeyCode.Four] = "4",
	[Enum.KeyCode.Five] = "5",
	[Enum.KeyCode.Six] = "6",
	[Enum.KeyCode.Seven] = "7",
	[Enum.KeyCode.Eight] = "8",
	[Enum.KeyCode.Nine] = "9",
	[Enum.KeyCode.Zero] = "0",
}

local lastMousePosition = Vector3.zero
local localInputState = InputState.new()

local clientKeybinds: { [EnumItem]: Input } = DEFAULT_KEYBINDS

local function isMouseInput(inputObject: InputObject): boolean
	local inputType = inputObject.UserInputType
	return inputType == Enum.UserInputType.MouseButton1
		or inputType == Enum.UserInputType.MouseButton2
		or inputType == Enum.UserInputType.MouseButton3
end

local function convertInputObjectToInput(inputObject: InputObject): Input?
	if isMouseInput(inputObject) then
		return clientKeybinds[inputObject.UserInputType]
	else
		return clientKeybinds[inputObject.KeyCode]
	end
end

local Input = {
	InputState = localInputState,
	MouseDelta = lastMousePosition,
}

function Input.GetKeyCodeForInput(input: Input): Enum.KeyCode?
	for keyCode, mappedInput in clientKeybinds do
		if mappedInput == input then
			return keyCode :: any
		end
	end

	return nil
end

UserInputService.InputBegan:Connect(function(inputObject: InputObject, gameProcessedEvent: boolean)
	if gameProcessedEvent then
		return
	end

	local convertedInput = convertInputObjectToInput(inputObject)

	if convertedInput == nil then
		return
	end

	localInputState:Hold(convertedInput)
end)

-- Updates mouse delta
UserInputService.InputChanged:Connect(function(inputObject: InputObject, gameProcessedEvent: boolean)
	if gameProcessedEvent then
		return
	end

	if inputObject.UserInputType ~= Enum.UserInputType.MouseMovement then
		return
	end

	local isLocked = UserInputService.MouseBehavior == Enum.MouseBehavior.LockCenter

	local position2D = UserInputService:GetMouseLocation()
	local currentPosition = Vector3.new(position2D.X, position2D.Y, 0)

	local mouseDirection: Vector3
	if isLocked then
		mouseDirection = inputObject.Delta
	else
		mouseDirection = currentPosition - lastMousePosition
	end

	lastMousePosition = currentPosition

	Input.MouseDelta = mouseDirection.Unit
end)

UserInputService.InputEnded:Connect(function(inputObject: InputObject, gameProcessedEvent: boolean)
	if gameProcessedEvent then
		return
	end

	local convertedInput = convertInputObjectToInput(inputObject)

	if convertedInput == nil then
		return
	end

	localInputState:Release(convertedInput)
end)

return Input
