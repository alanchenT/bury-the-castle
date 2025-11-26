local ActionPlanner = require("./ActionPlanner")
local Character = require("@Shared/Character/Character")

local Charm = require("@Packages/Charm")
local atom = Charm.atom
local isAtom = Charm.isAtom

type Action = ActionPlanner.Action
type Goal = ActionPlanner.Goal
type Blackboard = ActionPlanner.Blackboard
type ActionPlanner = ActionPlanner.ActionPlanner
type StateDict = ActionPlanner.StateDict
type Character = Character.Character

export type AgentConstructorParams<T> = {
	Entity: T,
	Blackboard: StateDict?,
	Actions: { Action }?,
	Goals: { Goal }?,
}

local moveToTargetCharacterAction: Action = {
	IsValid = function(blackboard: Blackboard)
		return true
	end,

	GetCost = function(blackboard: Blackboard)
		return 1 -- Very cheap to move
	end,

	GetPreconditions = function(blackboard: Blackboard): StateDict
		return {
			IsTargetVisible = true,
			IsTargetAcquired = true,
			IsNearTarget = false,
		}
	end,

	GetEffects = function(blackboard: Blackboard): StateDict
		return {
			IsNearTarget = true,
		}
	end,

	Perform = function(actor: Agent<Character>)
		local target: Character? = actor.Blackboard.Target()

		if not target then
			return false
		end

		return true
	end,
}

local Agent = {}
Agent.__index = Agent

type Fields<T> = {
	Entity: T,
	Blackboard: Blackboard,
	Sensors: { {} }, -- TODO
	ActionPlanner: ActionPlanner,
}

export type Agent<T> = setmetatable<Fields<T>, { __index: typeof(Agent) }>

function Agent.DefineBlackboardStates<T>(self: Agent<T>, states: { [string]: any }): ()
	for stateName, initialValue in states do
		if isAtom(initialValue) then
			self.Blackboard[stateName] = initialValue
		else
			self.Blackboard[stateName] = atom(initialValue)
		end
	end
end

function Agent.SetActions<T>(self: Agent<T>, actions: { Action }): ()
	self.ActionPlanner.Actions = actions
end

function Agent.SetGoals<T>(self: Agent<T>, goals: { Goal }): ()
	self.ActionPlanner.Goals = goals
end

function Agent.Update<T>(self: Agent<T>): ()
	-- TOOD: Sensors
	for i, sensor in self.Sensors do
	end

	self.ActionPlanner:Update(self.Blackboard)
end

local function new<T>(params: AgentConstructorParams<T>): Agent<T>
	local self = {
		Entity = params.Entity,
		Blackboard = params.Blackboard or {},
		Sensors = {},
	} :: Fields<T>
	setmetatable(self, Agent)

	self.ActionPlanner = ActionPlanner.new(self, params.Actions or {}, params.Goals or {})

	return self
end

return {
	new = new,
}
