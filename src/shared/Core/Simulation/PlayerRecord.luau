local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local RunContext = require("@Shared/RunContext")
local Inputs = require("@Core/Inputs")
local Globals = require("@Shared/Globals")
local InputState = require("@Shared/Input/InputState")

local p = require("@Network/Protocol")

local CommandEvent = ReplicatedStorage:WaitForChild("CommandEvent") :: UnreliableRemoteEvent

type InputState = InputState.InputState
type InputTable = InputState.InputTable

export type Command = {
	ClientTick: number,
	LatestUpdateTick: number,
	CreationTime: number,
	Id: number,

	Position: Vector3, -- For the client's character
	Velocity: Vector3, -- Also for server-side compensation
	Pitch: number,
	Yaw: number,
	Inputs: { [keyof<typeof(Inputs)>]: true },
}

local MAXIMUM_QUEUED_COMMANDS = 6

local DUMMY_COMMAND = {
	ClientTick = -1,
	LatestUpdateTick = 0,
	CreationTime = -1,
	Id = -1,

	Position = Vector3.zero,
	Velocity = Vector3.zero,
	Pitch = 0,
	Yaw = 0,

	Inputs = {},
}

local commandProtocol = p.build(p.table({
	ClientTick = p.u32,
	LatestUpdateTick = p.u32,
	CreationTime = p.f64,
	Id = p.u32,

	Position = p.vector3,
	Velocity = p.vector3,

	Pitch = p.f16,
	Yaw = p.f16,

	Inputs = p.bitfield(Inputs),
}))

local currentCommandId = -1
local currentPlayerId = 0

local function generateCommand(inputs: InputTable, clientTick: number, latestUpdateTick: number?): Command
	local cameraCFrame = workspace.CurrentCamera.CFrame
	local lookVector = cameraCFrame.LookVector
	local localCharacter = Players.LocalPlayer.Character

	currentCommandId += 1

	return {
		ClientTick = clientTick,
		LatestUpdateTick = latestUpdateTick or 0,
		CreationTime = workspace:GetServerTimeNow(),
		Id = currentCommandId,

		Position = if localCharacter then localCharacter:GetPivot().Position else cameraCFrame.Position,
		Velocity = if localCharacter
			then (localCharacter.PrimaryPart :: BasePart).AssemblyLinearVelocity
			else Vector3.zero,

		Pitch = math.atan(lookVector.Y / math.cos(math.asin(lookVector.Y))),
		Yaw = math.atan2(lookVector.Z, -lookVector.X) + math.pi / 2,
		Inputs = inputs,
	}
end

local PlayerRecord = {}
PlayerRecord.__index = PlayerRecord

type Fields = {
	IsBot: boolean,

	Player: Player,
	PlayerId: number,

	CharacterModel: Model?,

	ViewInterpolationDelay: number,
	UpdateRate: number,
	CommandRate: number,

	LatestCommand: Command,

	-- CLIENT ONLY
	NextCommandSendTime: number, -- Client only: when to send next command to server

	-- SERVER ONLY
	LatestAppliedCommandId: number,
	NextUpdateTime: number,
	LastAcknowledgedUpdateTick: number, -- If -1, the client has not confirmed a full snapshot

	CurrentCommandId: number, -- Commands arriving with IDs lower than this will be dropped

	CommandBuffer: { Command }, -- Unprocessed commands
	CommandDeficit: number,

	CommandQueue: { Command }, -- Client: Commands to send; Server: Processed commands to send to character
}

export type PlayerRecord = setmetatable<Fields, { __index: typeof(PlayerRecord) }>

function PlayerRecord.GetLookVector(self: PlayerRecord): Vector3
	if self.IsBot then
		if not self.CharacterModel then
			return Vector3.zero
		end

		return self.CharacterModel:GetPivot().LookVector
	end

	local latestCommand = self.LatestCommand
	local pitch, yaw = latestCommand.Pitch, latestCommand.Yaw
	return CFrame.fromEulerAnglesYXZ(pitch, yaw, 0).LookVector
end

function PlayerRecord.GetPosition(self: PlayerRecord): Vector3
	if self.IsBot then
		if not self.CharacterModel then
			return Vector3.zero
		end

		return self.CharacterModel:GetPivot().Position
	end

	return self.LatestCommand.Position
end

function PlayerRecord.ShouldSendUpdateToClient(self: PlayerRecord, currentTime: number): boolean
	if self.IsBot then
		return false
	end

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

function PlayerRecord.GenerateCommmand(
	self: PlayerRecord,
	inputs: InputTable,
	clientTick: number,
	latestUpdateTick: number?
): ()
	local command = generateCommand(inputs, clientTick, latestUpdateTick)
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

local function new(player: Player?): PlayerRecord
	local self = {
		IsBot = player == nil,

		Player = player,
		PlayerId = currentPlayerId,

		CharacterModel = nil,

		ViewInterpolationDelay = Globals.VIEW_INTERPOLATION_DELAY,
		UpdateRate = Globals.NETWORK_UPDATE_RATE,
		CommandRate = Globals.UPDATE_RATE,

		LatestCommand = DUMMY_COMMAND,
		NextCommandSendTime = workspace:GetServerTimeNow(),
		LatestAppliedCommandId = -1,
		NextUpdateTime = workspace:GetServerTimeNow() + 1, -- Bruh: remote event invocation queue exhausted
		LastAcknowledgedUpdateTick = -1,
		CurrentCommandId = -1,
		CommandBuffer = {},
		CommandDeficit = 0,
		CommandQueue = {},
	} :: Fields
	setmetatable(self, PlayerRecord)

	if player then
		if RunContext.IsClient then
			-- Yes, this looks terrible, but it is absolutely necessary (including the yield) that the client gets their player ID.
			-- Should only really ever be a problem in Studio, where the client joins way quicker than it actually should.
			local id = nil
			repeat
				id = player:GetAttribute("PlayerId")
				task.wait()
			until id ~= nil

			warn(`We are player {id}`)
			self.PlayerId = id :: number
		else
			player:SetAttribute("PlayerId", self.PlayerId) -- Replicate the player id to client with attributes
		end
	end

	currentPlayerId += 1

	return self
end

return {
	new = new,
}
