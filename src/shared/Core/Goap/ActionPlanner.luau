local Charm = require("@Packages/Charm")

type Atom<T> = Charm.Atom<T>

export type StateDict = { [string]: any }

export type Blackboard = {
	[string]: Atom<any>,
}

export type Action = {
	IsValid: (blackboard: Blackboard) -> boolean, -- Should this be considered?
	GetCost: (blackboard: Blackboard) -> number,
	GetPreconditions: (blackboard: Blackboard) -> StateDict, -- Action requirements
	GetEffects: (blackboard: Blackboard) -> StateDict, -- Conditions this action will satisfy
	Perform: (actor: any) -> boolean, -- The agent actually doing the action. Returns true if it successfully completed the action and can move on
}

export type Goal = {
	IsValid: (blackboard: Blackboard) -> boolean,
	Priority: (blackboard: Blackboard) -> number,
	GetDesiredState: (blackboard: Blackboard) -> StateDict,
}

type RootNode = {
	Type: "Goal",
	Goal: Goal,
	State: StateDict,
	Children: { ActionNode },
}

type ActionNode = {
	Type: "Action",
	Action: Action,
	State: StateDict,
	Children: { ActionNode },
}

type Node = RootNode | ActionNode

type Plan = {
	Actions: { Action },
	Cost: number,
}

local function copyStateDict(state: StateDict): StateDict
	return table.clone(state)
end

local function getCheapestPlan(plans: { Plan }): { Action }
	local cheapestPlan = plans[#plans]

	for i, plan in plans do
		if cheapestPlan.Cost > plan.Cost then
			cheapestPlan = plan
		end
	end

	return cheapestPlan.Actions
end

local function generatePlan(node: Node, blackboard: Blackboard): { Plan }
	local plans = {}

	if #node.Children == 0 and node.Type == "Action" then
		table.insert(plans, {
			Actions = { node.Action },
			Cost = node.Action.GetCost(blackboard),
		})
	end

	for i, childNode in node.Children do
		for j, childPlan in generatePlan(childNode, blackboard) do
			if node.Type == "Action" then
				table.insert(childPlan.Actions, node.Action)
				childPlan.Cost += node.Action.GetCost(blackboard) -- Add to total cost
			end

			table.insert(plans, childPlan)
		end
	end

	return plans
end

local ActionPlanner = {}
ActionPlanner.__index = ActionPlanner

type Fields = {
	Actions: { Action },
	Goals: { Goal },
	Actor: any,

	CurrentPlanStep: number,
	CurrentGoal: Goal?,
	CurrentPlan: { Action },
}

export type ActionPlanner = setmetatable<Fields, { __index: typeof(ActionPlanner) }>

function ActionPlanner.BuildPlans(self: ActionPlanner, root: Node, blackboard: Blackboard): boolean
	local hasFollowup = false

	local desiredState = copyStateDict(root.State)

	-- Check if blackboard satisfies current state
	for stateName, value in desiredState do
		if blackboard[stateName]() == value then
			desiredState[stateName] = nil
		end
	end

	for i, action in self.Actions do
		if not action.IsValid(blackboard) then
			continue
		end

		local shouldUseAction = false
		local effects = action.GetEffects(blackboard)
		local desiredStateCopy = copyStateDict(desiredState)

		for stateName, value in desiredStateCopy do
			if effects[stateName] == value then
				desiredStateCopy[stateName] = nil
				shouldUseAction = true
			end
		end

		if not shouldUseAction then
			continue
		end

		local preconditions = action.GetPreconditions(blackboard)

		-- Add preconditions
		for name, value in preconditions do
			desiredStateCopy[name] = value
		end

		local node = {
			Type = "Action",
			Action = action,
			State = desiredStateCopy,
			Children = {},
		}

		-- Empty desired state means this action will satisfy end conditions
		if next(desiredStateCopy) == nil or self:BuildPlans(node, blackboard) then
			table.insert(root.Children, node)
			hasFollowup = true
		end
	end

	return hasFollowup
end

function ActionPlanner.FindBestPlan(
	self: ActionPlanner,
	goal: Goal,
	blackboard: Blackboard,
	desiredState: StateDict
): { Action }
	local root = {
		Type = "Goal",
		Goal = goal,
		State = desiredState,
		Children = {},
	}

	-- BuildPlans populates root with children
	if self:BuildPlans(root, blackboard) then
		local plans = generatePlan(root, blackboard)
		return getCheapestPlan(plans)
	end

	return {}
end

function ActionPlanner.GetPlan(self: ActionPlanner, goal: Goal, blackboard: Blackboard): { Action }
	local desiredState = goal.GetDesiredState(blackboard)

	if next(desiredState) == nil then
		return {}
	end

	return self:FindBestPlan(goal, blackboard, desiredState)
end

function ActionPlanner.GetBestGoal(self: ActionPlanner, blackboard: Blackboard): Goal
	local highestPriorityGoal = self.Goals[#self.Goals]

	for i, goal in self.Goals do
		if goal.IsValid(blackboard) and goal.Priority(blackboard) > highestPriorityGoal.Priority(blackboard) then
			highestPriorityGoal = goal
		end
	end

	return highestPriorityGoal
end

function ActionPlanner.FollowPlan(self: ActionPlanner): ()
	if #self.CurrentPlan == 0 then
		return
	end

	local completed = self.CurrentPlan[self.CurrentPlanStep].Perform(self.Actor)
	if completed and self.CurrentPlanStep < #self.CurrentPlan then
		self.CurrentPlanStep += 1
	end
end

function ActionPlanner.Update(self: ActionPlanner, blackboard: Blackboard)
	local goal = self:GetBestGoal(blackboard)

	if self.CurrentGoal == nil or goal ~= self.CurrentGoal then
		self.CurrentGoal = goal
		self.CurrentPlan = self:GetPlan(goal, blackboard)
		self.CurrentPlanStep = 0
	else
		self:FollowPlan()
	end
end

local function new(actor: any, actions: { Action }, goals: { Goal }): ActionPlanner
	local self = {
		Actions = actions,
		Goals = goals,
		Actor = actor,

		CurrentPlanStep = 1,
		CurrentGoal = nil,
		CurrentPlan = {},
	} :: Fields
	setmetatable(self, ActionPlanner)

	return self
end

return {
	new = new,
}
