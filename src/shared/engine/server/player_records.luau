local Players = game:GetService("Players")

local types = require("../types")
local command = require("../command")
local constants = require("../constants")
local signal = require("@utils/signal")

export type PlayerId = types.PlayerId
type Command = command.Command

local PLAYER_ID_ATTRIBUTE_NAME = "id"

-- So that player IDs can be serialized with a u8
local MAX_PLAYERS = 255

local player_ids = table.create(MAX_PLAYERS) :: { PlayerId }
for i = MAX_PLAYERS, 0, -1 do
	table.insert(player_ids, i)
end

local player_record = {}
player_record.__index = player_record

export type Identity = setmetatable<
	{
		is_bot: boolean,
		is_loaded: boolean,

		player_instance: Player?,
		id: PlayerId,

		processed_commands: { Command },
		command_buffer: { Command },
		has_command_deficit: boolean,
		current_command_id: number,

		-- The tick the client has latest acknowledged to receive
		-- The world will be serialized using this tick as reference for delta compression
		-- If -1, the client has not yet confirmed a full snapshot
		latest_acknowledged_update_tick: number,

		latest_applied_command_id: number,

		-- The value of workspace:GetServerTimeNow() when we inserted a new command to the command buffer
		latest_command_receive_time: number,

		next_update_time: number,

		-- TODO: These might be able to change
		update_rate: number,
		interpolation_delay: number,

		completed_handshake: boolean,
	},
	{ __index: typeof(player_record) }
>

function player_record.new(player_instance: Player?): Identity
	local is_bot = player_instance == nil

	local self = {
		is_bot = is_bot,
		is_loaded = false,

		player_instance = player_instance,
		id = table.remove(player_ids) :: PlayerId,

		processed_commands = {},
		command_buffer = {},
		has_command_deficit = false,
		current_command_id = -1,

		latest_acknowledged_update_tick = -1,
		latest_applied_command_id = -1,
		latest_command_receive_time = -1,

		next_update_time = -1,

		update_rate = constants.NETWORK_UPDATE_RATE,
		interpolation_delay = constants.INTERPOLATION_DELAY,

		-- Bots don't have to complete the handshake
		completed_handshake = is_bot,
	}
	setmetatable(self, player_record)

	if player_instance then
		player_instance:SetAttribute(PLAYER_ID_ATTRIBUTE_NAME, self.id)
	end

	return self
end

function player_record.destroy(self: Identity)
	table.insert(player_ids, self.id)
end

function player_record.should_send_update(self: Identity, current_time: number): boolean
	if self.is_bot or not self.completed_handshake then
		return false
	end

	if self.next_update_time <= current_time then
		local update_interval = 1 / self.update_rate

		local ticks_ahead = math.floor((current_time - self.next_update_time) / update_interval) + 1
		self.next_update_time += update_interval * ticks_ahead

		return true
	end

	return false
end

@native
function player_record.deserialize_commands(self: Identity, received_buffer: buffer)
	local reader = {
		buff = received_buffer,
		pos = 0,
	}

	self.latest_acknowledged_update_tick = buffer.readu32(received_buffer, reader.pos)
	reader.pos += 4

	local commands_received = 0
	while reader.pos < buffer.len(received_buffer) do
		local new_command = command.serdes.read(reader)

		-- This is dumb
		table.insert(self.command_buffer, new_command :: Command)
		commands_received += 1
	end

	if commands_received > 0 then
		self.latest_command_receive_time = workspace:GetServerTimeNow()
	end
end

function player_record.process_commands(self: Identity)
	table.clear(self.processed_commands)

	local command_buffer = self.command_buffer

	local latest_command = command_buffer[#command_buffer]
	if not latest_command then
		return
	end

	local new_id = latest_command.id
		+ math.floor(
			(workspace:GetServerTimeNow() - self.latest_command_receive_time - constants.INTERPOLATION_DELAY)
				/ constants.DELTA_TIME
		)
	if self.current_command_id < new_id then
		self.current_command_id = new_id
	elseif self.current_command_id == new_id then
		self.current_command_id += 1
	end

	local earliest_command = command_buffer[1]
	if not earliest_command then
		self.has_command_deficit = true
		return
	end

	self.has_command_deficit = false

	-- We have commands to run
	for i = 1, 10 do
		if earliest_command and earliest_command.id <= self.current_command_id then
			if (self.current_command_id - earliest_command.id) < 4 then -- Don't run too many commands if there's been a backlog
				table.insert(self.processed_commands, earliest_command)
			end

			self.latest_applied_command_id = earliest_command.id

			table.remove(command_buffer, 1)
			earliest_command = command_buffer[1]
		else
			break
		end
	end
end

function player_record.look_vector(self: Identity): Vector3
	local latest_command = self.processed_commands[#self.processed_commands]
	if latest_command == nil then
		return Vector3.yAxis
	end

	local pitch, yaw = latest_command.pitch, latest_command.yaw
	return CFrame.fromEulerAnglesYXZ(pitch, yaw, 0).LookVector
end

local player_registry = {} :: { [PlayerId]: Identity }
local player_connected = signal()
local player_disconnected = signal()

Players.PlayerAdded:Connect(function(player: Player)
	local new_record = player_record.new(player)
	player_registry[new_record.id] = new_record

	player_connected:fire(new_record)
end)

Players.PlayerRemoving:Connect(function(player: Player)
	local player_id = player:GetAttribute(PLAYER_ID_ATTRIBUTE_NAME) :: number
	player_registry[player_id]:destroy()
	player_registry[player_id] = nil

	player_disconnected:fire(player_id)
end)

local player_records = {
	player_registry = player_registry,
	player_connected = player_connected,
	player_disconnected = player_disconnected,
}

function player_records.get_player_id(player: Player): number
	return player:GetAttribute(PLAYER_ID_ATTRIBUTE_NAME) :: number
end

function player_records.get_player_record(player: Player): Identity
	return player_registry[player_records.get_player_id(player)]
end

function player_records.from_player_id(player_id: PlayerId): Identity
	return player_registry[player_id]
end

return player_records
