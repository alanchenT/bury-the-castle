local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Inputs = require("@Core/Inputs")
local Globals = require("@Shared/Globals")
local p = require("@Network/Protocol")

local CommandEvent = ReplicatedStorage:WaitForChild("CommandEvent") :: UnreliableRemoteEvent

export type Command = {
	ClientTick: number,
	LatestUpdateTick: number,
	Id: number,

	MoveVector: Vector3,
	Pitch: number,
	Yaw: number,
	Inputs: { [keyof<typeof(Inputs)>]: boolean },
}

type Fields = {
	Player: Player,

	ViewInterpolationDelay: number,
	UpdateRate: number,
	CommandRate: number,

	LatestCommand: Command?,

	-- CLIENT ONLY
	NextCommandSendTime: number, -- Client only: when to send next command to server

	-- SERVER ONLY
	LatestAppliedCommandId: number,
	NextUpdateTime: number,
	LastAcknowledgedUpdateTick: number, -- If -1, the client has not confirmed a full snapshot

	CurrentCommandId: number, -- Commands arriving with IDs lower than this will be dropped

	--LastAcknowledgedUpdate: Types.EntitySnapshot?, -- The snapshot the client has last seen and can delta compress against
	--SentSnapshots: { Types.EntitySnapshot },

	CommandBuffer: { Command }, -- Unprocessed commands
	CommandDeficit: number,

	CommandQueue: { Command }, -- Client: Commands to send; Server: Processed commands to send to character
}

type Metatable = {
	__index: Metatable,

	ShouldSendUpdateToClient: (self: PlayerRecord, currentTime: number) -> boolean,
	ReceiveCommandBuffer: (self: PlayerRecord, commandBuffer: buffer) -> (),
	ProcessCommands: (self: PlayerRecord, oldestSavedServerTick: number, currentServerTick: number) -> (),

	ShouldSendUpdateToServer: (self: PlayerRecord) -> boolean,
	GenerateCommmand: (self: PlayerRecord, clientTick: number, latestUpdateTick: number?) -> (),
	SendCommandsToServer: (self: PlayerRecord) -> (),
}

export type PlayerRecord = setmetatable<Fields, Metatable>

local MAXIMUM_QUEUED_COMMANDS = 6

local DUMMY_COMMAND = {
	ClientTick = -1,
	LatestUpdateTick = 0,
	Id = -1,

	MoveVector = Vector3.zero,
	Pitch = 0,
	Yaw = 0,

	Inputs = {},
}

local commandProtocol = p.build(p.table({
	ClientTick = p.u32,
	LatestUpdateTick = p.u32,
	Id = p.u32,

	MoveVector = p.vector3,
	Pitch = p.f16,
	Yaw = p.f16,

	Inputs = p.bitfield(Inputs),
}))

local currentCommandId = -1

local function generateCommand(clientTick: number, latestUpdateTick: number?): Command
	local lookVector = workspace.CurrentCamera.CFrame.LookVector

	currentCommandId += 1

	return {
		ClientTick = clientTick,
		LatestUpdateTick = latestUpdateTick or 0,
		Id = currentCommandId,

		MoveVector = Vector3.zero,
		Pitch = math.atan(lookVector.Y / math.cos(math.asin(lookVector.Y))),
		Yaw = math.atan2(lookVector.Z, -lookVector.X) + math.pi / 2,
		Inputs = {},
	}
end

local PlayerRecord = {}
PlayerRecord.__index = PlayerRecord

function PlayerRecord.ShouldSendUpdateToClient(self: PlayerRecord, currentTime: number): boolean
	if self.NextUpdateTime <= currentTime then
		local updateInterval = 1 / self.UpdateRate

		local ticksAhead = math.floor((currentTime - self.NextUpdateTime) / updateInterval) + 1
		self.NextUpdateTime += updateInterval * ticksAhead

		return true
	end

	return false
end

function PlayerRecord.ReceiveCommandBuffer(self: PlayerRecord, commandBuffer: buffer): ()
	local b = {
		Buffer = commandBuffer,
		Cursor = 0,
	}

	while b.Cursor < buffer.len(commandBuffer) do
		local command = commandProtocol.Deserialize(b)
		table.insert(self.CommandBuffer, command)
	end
end

function PlayerRecord.ProcessCommands(self: PlayerRecord, oldestSavedServerTick: number, currentServerTick: number): ()
	local commandBuffer = self.CommandBuffer

	table.clear(self.CommandQueue)

	while true do
		local command = commandBuffer[1]

		-- If we're holding excess commands from when a player first joins, they can build up,
		-- meaning that we're always using commands with execution times falling far too behind, so hitbox rewinding will always fail
		-- So we have to discard them without applying them
		if command and command.ClientTick < oldestSavedServerTick then
			table.remove(commandBuffer, 1)
		else
			break
		end
	end

	if #commandBuffer > ((1 / self.CommandRate) / Globals.DELTA_TIME) + 2 then
		-- Ignore commands if too many are sent at once
		-- warn(`{self.Player.Name}: Command glut! {#commandBuffer}`)
		table.clear(commandBuffer)
	end

	local command: Command? = commandBuffer[1]

	-- The server will accept extra commands from the client if it's missing any
	if not command then
		if self.CommandDeficit < 3 then
			self.CommandDeficit += 1
		end

		return
	end

	while command do
		table.insert(self.CommandQueue, command)

		self.LatestAppliedCommandId = command.Id
		table.remove(commandBuffer, 1)

		-- Why?
		local latestUpdateTick = command.LatestUpdateTick
		if latestUpdateTick ~= 0 then
			self.LastAcknowledgedUpdateTick = latestUpdateTick
		end

		if self.CommandDeficit > 0 then
			self.CommandDeficit -= 1
		end

		if self.CommandDeficit == 0 then
			self.LatestCommand = command
			break
		end

		command = commandBuffer[1]
		if not command and self.CommandDeficit > 3 then
			-- Insert blank command so we don't freeze
			table.insert(self.CommandQueue, DUMMY_COMMAND)
		end
	end
end

function PlayerRecord.ShouldSendUpdateToServer(self: PlayerRecord): boolean
	if workspace:GetServerTimeNow() > self.NextCommandSendTime then
		self.NextCommandSendTime += 1 / self.CommandRate

		return true
	end

	return false
end

function PlayerRecord.GenerateCommmand(self: PlayerRecord, clientTick: number, latestUpdateTick: number?): ()
	local command = generateCommand(clientTick, latestUpdateTick)
	table.insert(self.CommandQueue, command)

	self.LatestCommand = command
end

function PlayerRecord.SendCommandsToServer(self: PlayerRecord): ()
	-- This is dumb
	local shouldUpdate = self:ShouldSendUpdateToServer()
	if not shouldUpdate then
		return
	end

	if #self.CommandQueue > MAXIMUM_QUEUED_COMMANDS then
		warn(`Too many unsent commands built up!`)
		table.clear(self.CommandQueue)
		return
	end

	local b = {
		Buffer = buffer.create(1000),
		Cursor = 0,
	}
	for i, command in self.CommandQueue do
		commandProtocol.Serialize(b, command)
	end

	local finalBuffer = buffer.create(b.Cursor)
	buffer.copy(finalBuffer, 0, b.Buffer, 0, b.Cursor)

	CommandEvent:FireServer(finalBuffer)

	table.clear(self.CommandQueue)
end

local function new(player: Player): PlayerRecord
	local self = {
		Player = player,

		ViewInterpolationDelay = Globals.VIEW_INTERPOLATION_DELAY,
		UpdateRate = Globals.NETWORK_UPDATE_RATE,
		CommandRate = Globals.NETWORK_UPDATE_RATE,

		LatestCommand = nil :: Command?, -- This is dumb

		NextCommandSendTime = workspace:GetServerTimeNow(),
		LatestAppliedCommandId = -1,
		NextUpdateTime = workspace:GetServerTimeNow(),
		LastAcknowledgedUpdateTick = -1,

		CurrentCommandId = -1,

		--LastAcknowledgedUpdate: Types.EntitySnapshot?, -- The snapshot the client has last seen and can delta compress against
		--SentSnapshots: { Types.EntitySnapshot },

		CommandBuffer = {},
		CommandDeficit = 0,

		CommandQueue = {},
	}
	setmetatable(self, PlayerRecord)

	return self
end

return {
	new = new,
}
