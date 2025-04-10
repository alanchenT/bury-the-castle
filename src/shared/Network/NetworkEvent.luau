local RunService = game:GetService("RunService")
local Players = game:GetService("Players")

local IS_CLIENT = RunService:IsClient()
local IS_SERVER = RunService:IsServer()

local Types = require("@Types")
local Client = require("./Client")
local Server = require("./Server")
local Signal = require("@Utilities/Signal")

type ReliabilityType = Types.ReliabilityType
type Protocol<T = any> = Types.Protocol<T>
type Signal<T...> = Signal.Signal<T...>
type Buffer = Types.Buffer

export type NetworkEventDefinition = {
	Protocol: Protocol,
	Reliability: ReliabilityType,
}

local currentEventId = 0

local NetworkEvent = {}
NetworkEvent.__index = NetworkEvent

type Fields = {
	Id: number,
	Reliability: ReliabilityType,
	Protocol: Protocol,
	ReceiveSignal: Signal<any, Player>,
}

type Metatable = {
	__index: typeof(NetworkEvent),
}

export type NetworkEvent = setmetatable<Fields, Metatable>

function NetworkEvent.Fire(self: NetworkEvent, data: any, player: Player): ()
	if self.Reliability == "RELIABLE" then
		Server.SendReliable(self.Id, self.Protocol, data, player)
	else
		Server.SendUnreliable(self.Id, self.Protocol, data, player)
	end
end

function NetworkEvent.FireAll(self: NetworkEvent, data: any, player: Player): ()
	if self.Reliability == "RELIABLE" then
		Server.SendAllReliable(self.Id, self.Protocol, data, player)
	else
		Server.SendAllUnreliable(self.Id, self.Protocol, data, player)
	end
end

function NetworkEvent.FireExcept(self: NetworkEvent, data: any, exclude: Player): ()
	for i, player in Players:GetPlayers() do
		if player ~= exclude then
			self:Fire(data, player)
		end
	end
end

function NetworkEvent.FireWithIncludeList(self: NetworkEvent, data: any, includeList: { Player }): ()
	for i, player in includeList do
		self:Fire(data, player)
	end
end

function NetworkEvent.FireWithExcludeList(self: NetworkEvent, data: any, excludeList: { Player }): ()
	for i, player in Players:GetPlayers() do
		if table.find(excludeList, player) == nil then
			self:Fire(data, player)
		end
	end
end

function NetworkEvent.FireServer(self: NetworkEvent, data: any): ()
	if self.Reliability == "RELIABLE" then
		Client.SendReliable(self.Id, self.Protocol, data)
	else
		Client.SendUnreliable(self.Id, self.Protocol, data)
	end
end

function NetworkEvent.Receive(self: NetworkEvent, b: Buffer, player: Player): ()
	local data = self.Protocol.Deserialize(b)

	self.ReceiveSignal:Fire(data, player)
end

function NetworkEvent.Connect(self: NetworkEvent, callback: (...any) -> ()): ()
	self.ReceiveSignal:Connect(callback)
end

local function new(definition: NetworkEventDefinition): NetworkEvent
	local self = {
		Id = currentEventId,
		Reliability = definition.Reliability,
		Protocol = definition.Protocol,
		ReceiveSignal = Signal.new(),
	}
	setmetatable(self, NetworkEvent)

	currentEventId += 1

	return self
end

return {
	new = new,
}
