local RunService = game:GetService("RunService")
local Players = game:GetService("Players")

local RunContext = require("@Shared/RunContext")
local DamageEvent = require("@Core/Game/DamageEvent")
local Simulation = require("@Core/Simulation/Simulation")
local Network = require("@Network/Network")
local Signal = require("@Utilities/Signal")

export type DamageEventParams = DamageEvent.DamageEventParams
export type DamageEventResults = DamageEvent.DamageEventResults
export type DamageEvent = DamageEvent.DamageEvent

type Signal<T...> = Signal.Signal<T...>

export type EventType = "Damage"

type EventSummary = {
	Tick: number,
	Summary: any,
}

local UPDATE_RATE = 1 / 30
local EXPIRED_TICKS = 60 * 5

local nextUpdateTime = 0
local eventQueue: {
	[number]: {
		[EventType]: { EventSummary },
	},
} = {} -- Stuff happening to entities

local replicationQueue: {
	[Player]: {
		[string]: { -- Network event name
			[number]: any, -- Entity ID to payload
		},
	},
} =
	{}

local signals = {
	EntityKilled = Signal.new() :: Signal<number, number>,
	DamageDealt = Signal.new() :: Signal<DamageEvent>,
}

-- Mutates "past"
local function mergePayload(eventName: string, past: any, new: any): ()
	if eventName == "EntityIndicator" then
		for typeName in new.Type do
			past.Type[typeName] = true
		end

		local params = past.Params
		for paramName, value in new.Params do
			if params[paramName] == nil then
				params[paramName] = value
				continue
			end

			if type(value) == "number" then
				params[paramName] += value
			end
		end
	end
end

local function pushEventQueue(entityId: number, type: EventType, eventSummary: any): ()
	local entityQueue = eventQueue[entityId]
	if not entityQueue then
		entityQueue = {}
		eventQueue[entityId] = entityQueue
	end

	local summaries = entityQueue[type]
	if not summaries then
		summaries = {}
		entityQueue[type] = summaries
	end

	local summary = {
		Tick = Simulation.CurrentTick(),
		Summary = eventSummary,
	}

	table.insert(summaries, summary)
end

local function clearEventQueue(): ()
	local currentTick = Simulation.CurrentTick()

	for entityId, entityQueue in eventQueue do
		for eventName, summaries in entityQueue do
			while true do
				local oldest = summaries[1]

				if oldest and (currentTick - oldest.Tick) > EXPIRED_TICKS then
					table.remove(summaries, 1)
				else
					break
				end
			end
		end
	end
end

-- TOOD: All this is doing is delaying damage indicators...
local function pushReplicationQueue(player: Player, entityId: number, netEvent: string, payload: any): ()
	local playerQueue = replicationQueue[player]
	if not playerQueue then
		playerQueue = {}
		replicationQueue[player] = playerQueue
	end

	local netEventQueue = playerQueue[netEvent]
	if not netEventQueue then
		netEventQueue = {}
		playerQueue[netEvent] = netEventQueue
	end

	local entityPayload = netEventQueue[entityId]
	if not entityPayload then
		netEventQueue[entityId] = payload
	else -- Batch them (for things like frag bomb explosion)
		mergePayload(netEvent, entityPayload, payload)
	end
end

local function pushReplicationQueueAll(entityId: number, netEvent: string, payload: any): ()
	for i, player in Players:GetPlayers() do
		pushReplicationQueue(player, entityId, netEvent, payload)
	end
end

local function replicateImmediateAll(netEvent: string, payload: any): ()
	Network.Event(netEvent :: any):FireAll(payload)
end

local GameEventTracker = {}

function GameEventTracker.GetSignal(signalName: keyof<typeof(signals)>)
	return signals[signalName]
end

function GameEventTracker.Damage(event: DamageEventParams | DamageEvent): DamageEventResults?
	local results: DamageEventResults?
	local damageEvent: DamageEvent

	if getmetatable(event) == nil then
		damageEvent = DamageEvent.new(event)
		results = damageEvent:DealDamage()
	else
		damageEvent = event :: DamageEvent
		results = damageEvent.Results
	end

	if not results then
		return nil
	end

	local targetId = damageEvent.Target.Id

	local summary = damageEvent:GetEventSummary()
	pushEventQueue(targetId, "Damage", summary)

	local recipient = damageEvent:ShouldNetwork() :: Player? -- This is dumb

	if recipient then
		local payload = {
			Type = {
				Damage = true,
			},
			EntityId = targetId,
			Params = {
				Damage = results.FinalDamage,
			},
		}

		if results.Killed then
			payload.Type.Killed = true
		end

		pushReplicationQueue(recipient, targetId, "EntityIndicator", payload)
	end

	if results.Killed then
		if damageEvent.Target.Classes.Character then
			-- Send kill feed if we killed another player
			replicateImmediateAll("KillFeed", {
				TargetId = targetId,
				KillerId = if damageEvent.Attacker then damageEvent.Attacker.Id else nil,
				AssistId = nil,
				KillTypes = damageEvent.KillTypes,
			})

			-- Tell clients to spawn ragdoll as well
			replicateImmediateAll("DeathEffect", {
				Type = damageEvent.DeathEffectName or "Ragdoll",
				EntityId = targetId,
				Params = {
					Velocity = results.KnockbackVector,
				},
			})
		end
	end

	return results
end

if RunContext.IsServer then
	RunService.PostSimulation:Connect(function(deltaTime: number)
		if os.clock() < nextUpdateTime then
			return
		end
		nextUpdateTime += UPDATE_RATE

		for player, playerQueue in replicationQueue do
			for netEventName, entityQueue in playerQueue do
				local netEvent = Network.Event(netEventName :: any)

				for entityId, payload in entityQueue do
					netEvent:Fire(payload, player)
				end
			end

			table.clear(playerQueue)
		end

		clearEventQueue()
	end)

	Players.PlayerAdded:Connect(function(player: Player)
		replicationQueue[player] = {}
	end)

	Players.PlayerRemoving:Connect(function(player: Player)
		replicationQueue[player] = nil
	end)
end

return GameEventTracker
