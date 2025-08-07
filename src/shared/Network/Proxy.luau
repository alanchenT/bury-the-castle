local NumberValue = require("@Utilities/NumberValue")
local TableUtilities = require("@Utilities/TableUtilities")

local Charm = require("@Packages/Charm")
local atom = Charm.atom

type Atom<T> = Charm.Atom<T>

export type PlayerFilter = (playerId: number) -> boolean
export type SendProxy = (sendData: any) -> any
export type ReceiveProxy = (recvData: any, target: any) -> any

export type Proxy = {
	Fields: { [string]: Proxy }?,
	Send: (sendData: any, playerId: number?) -> any?,
	Receive: (recvData: any, target: any, playerId: number?) -> any?,
}

export type ProxyParams = {
	PlayerFilter: PlayerFilter?,
	Send: SendProxy,
	Receive: ReceiveProxy,
}

export type ProxyTableParams = {
	Fields: { [string]: Proxy }?,
	PlayerFilter: PlayerFilter?,
}

local function copySendData(sendData: any, fields: { [string]: Proxy }?): any
	local copy = {}

	for key, value in sendData do
		if fields and fields[key] then
			copy[key] = value -- Copy straight over so the send proxy can work on it
		else
			if type(value) == "table" then
				copy[key] = TableUtilities.DeepCopy(value)
			else
				copy[key] = value
			end
		end
	end

	setmetatable(copy, getmetatable(sendData))

	return copy
end

local Proxy = {}

function Proxy.field(params: ProxyParams): Proxy
	local playerFilter = params.PlayerFilter or function(playerId: number)
		return true
	end

	local send, receive = params.Send, params.Receive

	return {
		Send = function(sendData: any, playerId: number?)
			if playerId and not playerFilter(playerId) then
				return nil
			end

			return send(sendData)
		end,

		Receive = function(recvData: any, target: any, playerId: number?)
			if playerId and not playerFilter(playerId) then
				return
			end

			return receive(recvData, target)
		end,
	}
end

function Proxy.table(params: ProxyTableParams): Proxy
	local playerFilter = params.PlayerFilter or function(playerId: number)
		return true
	end

	local fields = params.Fields

	return {
		Fields = fields,

		Send = function(sendData: any, playerId: number?)
			if playerId and not playerFilter(playerId) then
				return nil
			end

			-- We don't need to make a copy if we're not planning on modifying anything
			if not fields then
				return sendData
			end

			local data = copySendData(sendData, fields)

			for fieldName, proxy in fields do
				if data[fieldName] == nil then
					continue
				end

				data[fieldName] = proxy.Send(data[fieldName], playerId)
			end

			return data
		end,

		Receive = function(recvData: any, target: any, playerId: number?)
			if playerId and not playerFilter(playerId) then
				return
			end

			-- Don't need to do anything
			if not fields then
				return
			end

			for fieldName, proxy in fields do
				if recvData[fieldName] == nil then
					continue
				end

				local ret = proxy.Receive(recvData[fieldName], target[fieldName], playerId)
				if ret ~= nil then -- For primitives
					target[fieldName] = ret
				end
			end
		end,
	}
end

function Proxy.atom(): Proxy
	return {
		Send = function(sendData: Atom<any>)
			return sendData()
		end,

		Receive = function(recvData: any, target: Atom<any>?)
			if not target then -- Need to create an atom
				return atom(recvData) :: any -- Bruh
			else
				target(recvData)
			end

			return
		end,
	}
end

function Proxy.atomTable(): Proxy
	return {
		Send = function(sendData: any)
			local values = {}

			for key, source in sendData do
				values[key] = source()
			end

			return values
		end,

		Receive = function(recvData: any, target: any)
			for key, value in recvData do
				local source = target[key]
				if not source then
					target[key] = atom(value)
				else
					source(value)
				end
			end
		end,
	}
end

-- Game-specific
function Proxy.timerTable()
	return {
		Send = function(sendData: any)
			local values = {}

			for key, timer in sendData do
				values[key] = timer:GetProgress()
			end

			return values
		end,

		Receive = function(recvData: any, target: any)
			for key, value in recvData do
				local timer = target[key]
				if not timer then
					target[key] = atom(value)
				else
					timer.Progress = value
				end
			end
		end,
	}
end

function Proxy.numberValueTable(): Proxy
	return {
		Send = function(sendData: any)
			local values = {}

			for key, numberValue in sendData do
				values[key] = numberValue.Value
			end

			return values
		end,

		Receive = function(recvData: any, target: any)
			for key, value in recvData do
				local numberValue = target[key]
				if not numberValue then
					target[key] = NumberValue.new(value)
				else
					numberValue:SetBaseValue(value)
				end
			end
		end,
	}
end

function Proxy.entity()
	return {
		Send = function(sendData: any)
			return sendData.Id
		end,

		Receive = function(recvData: any, target: any) end,
	}
end

return Proxy
