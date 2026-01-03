local constants = require("../constants")
local command = require("../command")
local instances = require("../instances")
local client_input = require("./client_input")

type Command = command.Command

local MAX_COMMANDS = 6
local STARTING_BUFFER_SIZE = 256

local unsent_commands = {} :: { Command }
local next_command_send_time = 0

local function send_commands(latest_server_update_tick: number)
	table.insert(unsent_commands, client_input.latest_command)

	if workspace:GetServerTimeNow() < next_command_send_time then
		return
	end

	next_command_send_time += 1 / constants.NETWORK_UPDATE_RATE

	if #unsent_commands >= MAX_COMMANDS then
		warn(`Queued too many commands to send to the server: {#unsent_commands}`)
		table.clear(unsent_commands)
		return
	end

	local writer = {
		buff = buffer.create(STARTING_BUFFER_SIZE),
		pos = 0,
	}

	-- First write the update tick
	buffer.writeu32(writer.buff, writer.pos, latest_server_update_tick)
	writer.pos += 4

	-- Then each command
	for _, queued_command in unsent_commands do
		command.serdes.write(writer, queued_command)
	end

	local resized = buffer.create(writer.pos)
	buffer.copy(resized, 0, writer.buff, 0, writer.pos)

	instances.command_event:FireServer(resized)
	table.clear(unsent_commands)
end

return send_commands
