local RunService = game:GetService("RunService")

local DamageEvent = require("@Core/Game/DamageEvent")
local Simulation = require("@Core/Simulation/Simulation")
local Network = require("@Network/Network")
local TableUtilities = require("@Utilities/TableUtilities")

local entityIndicatorEvent = Network.Event("EntityIndicator")

type DamageEventParams = DamageEvent.DamageEventParams
type DamageEventResults = DamageEvent.DamageEventResults
type DamageEvent = DamageEvent.DamageEvent

export type EventType = "DAMAGE"

local eventQueue: {
	[number]: {
		[EventType]: {},
	},
} = {} -- Stuff happening to entities

local replicationQueue: {
	[Player]: {
		[EventType]: {
			[number]: any,
		},
	},
} = {}

local function pushEventQueue(entityId: number, type: EventType, eventInfo: any): ()
	local entityQueue = eventQueue[entityId]
	if not entityQueue then
		entityQueue = {}
		eventQueue[entityId] = entityQueue
	end

	local typeQueue = entityQueue[type]
	if not typeQueue then
		typeQueue = {}
		entityQueue[type] = typeQueue
	end

	local entry = {
		CreationTime = workspace:GetServerTimeNow(),
		EventInfo = eventInfo,
	}
end

local function pushReplicationQueue(player: Player, entityId: number, type: EventType, payload: any): ()
	local playerQueue = replicationQueue[player]
	if not playerQueue then
		playerQueue = {}
		replicationQueue[player] = playerQueue
	end

	local typeQueue = playerQueue[type]
	if not typeQueue then
		typeQueue = {}
		playerQueue[type] = typeQueue
	end

	local entityPayload = typeQueue[entityId]
	if not entityPayload then
		typeQueue[entityId] = payload
	else
		typeQueue[entityId] = TableUtilities.DeepMerge(entityPayload, payload)
	end
end

local GameEventTracker = {}

function GameEventTracker.Damage(event: DamageEventParams | DamageEvent): ()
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
		return
	end

	local targetId = damageEvent.Target.Id

	local summary = damageEvent:GetEventSummary()
	pushEventQueue(targetId, "DAMAGE", summary)

	local recipient = damageEvent:ShouldNetwork() :: Player? -- This is dumb

	if recipient then
		pushReplicationQueue(recipient, targetId, "DAMAGE", {
			Type = {
				Damage = true,
			},
			EntityId = targetId,
			Params = {
				Damage = results.DamageDealt,
			},
		})
	end
end

return GameEventTracker
