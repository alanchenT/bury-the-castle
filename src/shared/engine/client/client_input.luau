local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")

local world = require("../world")
local command = require("../command")
local inputs = require("../inputs")
local input_state = require("../input_state")
local snapshot_buffer = require("../snapshot_buffer")

export type Command = command.Command
export type CommandId = command.CommandId
export type CommandSnapshot = snapshot_buffer.BaseSnapshot & {
	command: Command,
}

export type Input = inputs.Input

-- Initialize client input state and input listening
local client_input_state = input_state.new()

local input_table = {} :: { [Input]: true }

local game_input_context = Instance.new("InputContext")
game_input_context.Name = "game_input"
game_input_context.Parent = Players.LocalPlayer.PlayerGui

for input_name in inputs.inputs do
	local input_action = Instance.new("InputAction")
	input_action.Name = input_name
	input_action.Parent = game_input_context

	input_action.Pressed:Connect(function()
		input_table[input_name] = true
		--client_input_state:hold(input_name)
	end)

	input_action.Released:Connect(function()
		input_table[input_name] = nil
		--client_input_state:release(input_name)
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

local command_history_buffer = snapshot_buffer.new()
local current_command_id = 1

local client_input = {
	input_state = client_input_state,
	game_input_context = game_input_context,

	command_history_buffer = command_history_buffer,
	latest_command = command.DUMMY_COMMAND,
}

function client_input.has_latest_command()
	return client_input.latest_command ~= command.DUMMY_COMMAND
end

function client_input.simulate_command(command: Command)
	local inputs = command.inputs
	client_input_state:set_inputs(inputs)
	client_input_state:update()
end

function client_input.generate_command(): Command
	local look_vector = workspace.CurrentCamera.CFrame.LookVector

	local new_command = {
		client_tick = world.tick,
		creation_time = workspace:GetServerTimeNow(),
		id = current_command_id,

		pitch = math.atan(look_vector.Y / math.cos(math.asin(look_vector.Y))),
		yaw = math.atan2(look_vector.Z, -look_vector.X) + math.pi / 2,

		inputs = table.clone(input_table),
	}

	-- Store up to 59 or 60 commands in the history
	if client_input.latest_command ~= command.DUMMY_COMMAND then
		command_history_buffer:insert({
			tick = client_input.latest_command.client_tick,
			creation_time = client_input.latest_command.creation_time,
			command = client_input.latest_command,
		})
		command_history_buffer:remove_expired()
	end

	client_input.latest_command = new_command

	current_command_id += 1

	return new_command
end

function client_input.update()
	client_input_state:set_inputs(input_table)
	client_input_state:update()
end

-- TODO: Custom keybinds
function client_input.get_key_code_for_input(client_input: Input): Enum.KeyCode?
	for key_code, mapped_input in inputs.default_keyboard_bindings do
		if mapped_input == client_input then
			return key_code :: any
		end
	end

	return nil
end

return client_input
