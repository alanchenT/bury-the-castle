local Signal = require("@Utilities/Signal")

export type ModifierType = "SetBase" | "ScaleFromBase" | "Set" | "Add" | "Scale" | "MaxClamp" | "MinClamp"

export type ValueModifier = {
	Name: string,
	Value: number,
	Type: ModifierType,
	Priority: number?,
}

--[[
	Modifier types:
	SetBase: Sets BaseValue directly. Only the highest priority value will be applied

	Add: Add to Value
	ScaleFromBase: Adds the scalar * BaseValue to Value (can be negative)
	Scale: Scale Value
	Clamp: Limit Value

	For example: 
	You equip a heavy weapon that sets your walk speed to 10.
	You then get stunned, and your walk speed is set to 0.

	The stun effect's priority is higher than the weapon speed debuff,
	so the new base value will be 0.

	When the stun wears off and the weapon speed debuff is still active,
	the walk speed will be set to the next highest priority Set modifier, which will be 10.
]]

local MODIFIER_TYPE_PRIORITIES: { [ModifierType]: number } = {
	SetBase = 100,
	Set = 50,
	Add = 5,
	ScaleFromBase = 4,
	Scale = 3,
	MaxClamp = 2,
	MinClamp = 1,
}

local function compareModifiers(a: ValueModifier, b: ValueModifier): boolean
	local priorityA = a.Priority or -1
	local priorityB = b.Priority or -1

	-- First, compare priority
	if priorityA == -1 then
		return true
	end

	if priorityB == -1 then
		return false
	end

	if priorityA ~= priorityB then
		return priorityA < priorityB
	end

	-- Next, compare types
	local typeA = a.Type
	local typeB = b.Type

	if typeA ~= typeB then
		return MODIFIER_TYPE_PRIORITIES[typeA] < MODIFIER_TYPE_PRIORITIES[typeB]
	end

	return a.Name < b.Name
end

local NumberValue = {}
NumberValue.__index = NumberValue

type Fields = {
	BaseValue: number,

	Value: number,

	ValueChangedSignal: Signal.Signal<number, number>,

	ModifierMap: { [string]: ValueModifier },

	ModifierPriorityList: { ValueModifier },
}

export type NumberValue = setmetatable<Fields, { __index: typeof(NumberValue) }>

function NumberValue.ComputeValue(self: NumberValue): ()
	local oldValue = self.Value

	local baseValue = self.BaseValue
	local newValue = self.BaseValue

	for i, modifier in self.ModifierPriorityList do
		local modifierType = modifier.Type

		if modifierType == "SetBase" then
			baseValue = modifier.Value
		elseif modifierType == "Set" then
			newValue = modifier.Value
		elseif modifierType == "Add" then
			newValue += modifier.Value
		elseif modifierType == "ScaleFromBase" then
			newValue += modifier.Value * baseValue
		elseif modifierType == "Scale" then
			newValue *= modifier.Value
		elseif modifierType == "MaxClamp" then
			newValue = math.min(newValue, modifier.Value)
		elseif modifierType == "MinClamp" then
			newValue = math.max(newValue, modifier.Value)
		end
	end

	self.Value = newValue
	self.BaseValue = baseValue

	if oldValue ~= newValue then
		self.ValueChangedSignal:Fire(oldValue, newValue)
	end
end

function NumberValue.SetModifierValue(self: NumberValue, name: string, newValue: number): ()
	local modifier = self.ModifierMap[name]

	if not modifier then
		return
	end

	if modifier.Value == newValue then
		return
	end

	modifier.Value = newValue
	self:ComputeValue()
end

function NumberValue.AddModifier(self: NumberValue, modifier: ValueModifier): ()
	if self.ModifierMap[modifier.Name] then
		self:SetModifierValue(modifier.Name, modifier.Value)
		return
	end

	self.ModifierMap[modifier.Name] = modifier

	table.insert(self.ModifierPriorityList, modifier)
	table.sort(self.ModifierPriorityList, compareModifiers)

	self:ComputeValue()
end

function NumberValue.ConnectModifierValue(self: NumberValue, name: string, value: NumberValue): () -> ()
	return value.ValueChangedSignal:Connect(function(old: number, new: number)
		self:SetModifierValue(name, new)
	end)
end

function NumberValue.GetModifier(self: NumberValue, name: string): ValueModifier
	return self.ModifierMap[name]
end

function NumberValue.SetBaseValue(self: NumberValue, newValue: number): ()
	self.BaseValue = newValue

	self:ComputeValue()
end

function NumberValue.RemoveModifier(self: NumberValue, identifier: string | ValueModifier): ()
	local modifierToRemove: ValueModifier

	if type(identifier) == "string" then
		modifierToRemove = self.ModifierMap[identifier]
	else
		modifierToRemove = identifier
	end

	self.ModifierMap[modifierToRemove.Name] = nil

	for i, modifier in self.ModifierPriorityList do
		if modifier == modifierToRemove then
			table.remove(self.ModifierPriorityList, i)
		end
	end
end

local function new(baseValue: number): NumberValue
	local self = {
		BaseValue = baseValue,
		Value = baseValue,
		ValueChangedSignal = Signal.new(),

		ModifierMap = {},
		ModifierPriorityList = {},
	}
	setmetatable(self, NumberValue)

	return self
end

return {
	new = new,
}
