local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")

local constants = require("../constants")
local world = require("../world")
local command = require("../command")
local inputs = require("../inputs")
local input_state = require("../input_state")

type Command = command.Command
type CommandId = command.CommandId
type Input = inputs.Input

-- Initialize client input state and input listening
local client_input_state = input_state.new()

local game_input_context = Instance.new("InputContext")
game_input_context.Name = "gameInput"
game_input_context.Parent = Players.LocalPlayer.PlayerGui

for input_name in inputs.inputs do
	local input_action = Instance.new("InputAction")
	input_action.Name = input_name
	input_action.Parent = game_input_context

	input_action.Pressed:Connect(function()
		client_input_state:hold(input_name)
	end)

	input_action.Released:Connect(function()
		client_input_state:release(input_name)
	end)
end

for key_code, input_name in inputs.default_keyboard_bindings do
	local keyboard_binding = Instance.new("InputBinding")
	keyboard_binding.Name = "keyboard"
	keyboard_binding.KeyCode = key_code
	keyboard_binding.Parent = game_input_context:FindFirstChild(input_name)
end

UserInputService.InputChanged:Connect(function(input_object: InputObject, game_processed_event: boolean)
	if game_processed_event then
		return
	end

	if input_object.UserInputType ~= Enum.UserInputType.MouseMovement then
		return
	end

	-- If we're in first person or shift lock
	local is_locked = UserInputService.MouseBehavior == Enum.MouseBehavior.LockCenter
		or UserInputService.MouseBehavior == Enum.MouseBehavior.LockCurrentPosition

	client_input_state.is_mouse_locked = is_locked

	local new_position = UserInputService:GetMouseLocation()

	-- For whatever reason, input_object.Delta is (0, 0) when the mouse is unlocked
	local mouse_direction = if is_locked
		then Vector2.new(input_object.Delta.X, input_object.Delta.Y)
		else new_position - client_input_state.current_mouse_position

	client_input_state.current_mouse_position = new_position
	client_input_state:set_mouse_delta(mouse_direction)
end)

local command_history = {} :: { [CommandId]: Command }
local current_command_id = 0

local input = {
	input_state = client_input_state,
	game_input_context = game_input_context,

	command_history = command_history,
	latest_command = command.DUMMY_COMMAND,
}

function input.generate_command(): Command
	local look_vector = workspace.CurrentCamera.CFrame.LookVector

	local new_command = {
		client_tick = world.tick,
		creation_time = workspace:GetServerTimeNow(),
		id = current_command_id,

		pitch = math.atan(look_vector.Y / math.cos(math.asin(look_vector.Y))),
		yaw = math.atan2(look_vector.Z, -look_vector.X) + math.pi / 2,

		inputs = client_input_state.active_inputs,
	}

	-- Store up to 59 or 60 commands in the history
	if input.latest_command ~= command.DUMMY_COMMAND then
		command_history[input.latest_command.id] = input.latest_command
		command_history[input.latest_command.id - constants.UPDATE_RATE] = nil
	end

	input.latest_command = new_command

	current_command_id += 1

	return new_command
end

return input
