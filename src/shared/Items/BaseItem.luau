local Types = require("@Types")
local AssetManager = require("@Shared/Assets/AssetManager")
local AnimationController = require("@Shared/Effects/Animations/AnimationController")
local Simulation = require("@Core/Simulation/Simulation")
local Signal = require("@Utilities/Signal")
local ItemWorldModel = require("./ItemWorldModel")
local Timer = require("@Utilities/Timer")
local TableUtilities = require("@Utilities/TableUtilities")
local ItemSchema = require("./ItemSchema")
local Entity = require("@Core/Simulation/Entity")

local p = require("@Network/Protocol")
local proxy = require("@Network/Proxy")
local prediction = require("@Network/PredictionData")

local ItemScripts = script.Parent.Scripts

type Input = Types.Input
type InputInfo = Types.InputInfo
type PlayerClass = Types.PlayerClass
type AnimationController = AnimationController.AnimationController
type Signal<T...> = Signal.Signal<T...>
type ItemWorldModel = ItemWorldModel.ItemWorldModel
type ItemWorldModelDefinition = ItemWorldModel.ItemWorldModelDefinition
type Timer = Timer.Timer

export type ItemImpl = Types.Impl<BaseItem>

export type ItemDefinition = {
	InheritsFrom: string?,

	Name: string,
	DisplayName: string,
	Module: string?,

	Tags: {
		Equippable: boolean?,
		Unequippable: boolean?,
		AlwaysActive: boolean?,
		HeldItem: boolean?,
	},

	Values: {
		[string]: any,
	}?,

	UsedByClasses: {
		[PlayerClass]: true,
	}?,

	ClassSpecificInventorySlots: {
		[PlayerClass]: string,
	}?,

	DefaultInventorySlot: string,

	WorldModel: ItemWorldModelDefinition?,
	Animations: {
		[string]: {
			Path: string,
			Properties: {
				[string]: any,
			}?,
		},
	}?,
}

local function loadItemAnimations(definition: ItemDefinition, animationController: AnimationController): ()
	local animationData = definition.Animations
	if animationData == nil then
		return
	end

	for alias, animationInfo in animationData do
		local animationObject = AssetManager.GetAnimation(animationInfo.Path)

		local animationInstance = animationController:LoadAnimation(alias, animationObject)

		if animationInfo.Properties ~= nil then
			animationInstance:SetProperties(animationInfo.Properties)
		end
	end
end

local function inheritParentProperties(currentDefinition: ItemDefinition): ItemDefinition
	local parentItem = currentDefinition.InheritsFrom

	if not parentItem then
		return currentDefinition
	end

	local parentDefinition = ItemSchema.Definitions[parentItem]

	if not parentDefinition then
		return currentDefinition
	end

	currentDefinition = TableUtilities.DeepMerge(parentDefinition, currentDefinition)

	return currentDefinition
end

local protocol = p.build(p.table({
	Name = p.string,
	OwnerId = p.u16,
	Values = p.table({}),
	Timers = p.map(p.u8, p.u8),
	IsActive = p.boolean,
}))

local proxyTable = proxy.table({
	Values = proxy.atomTable(),
	Timers = proxy.timerTable(),
})

local predictionData = prediction.table({
	Timers = prediction.any(function(a: Timer, b: Timer)
		return math.abs(a.Progress - b.Progress) > 20
	end),
})

local BaseItem = {
	ClassName = "BaseItem",
	IsLocal = true,

	Protocol = protocol,
	Proxy = proxyTable,
	PredictionData = predictionData,
}
BaseItem.__index = BaseItem

type Fields = {
	Name: string,

	OwnerId: number,
	CharacterOwner: Model?,

	Values: { [string]: any },
	Timers: { [string]: Timer },

	AnimationController: AnimationController,
	IsActive: boolean,
	Definition: ItemDefinition,
	WorldModel: ItemWorldModel?,

	OnOtherItemSetActive: Signal<BaseItem, InputInfo, boolean>,
	OnSetActive: Signal<InputInfo, boolean>,
	OnInput: Signal<InputInfo>,
	OnUpdate: Signal<>,
}

export type BaseItem = setmetatable<Fields, { __index: typeof(BaseItem) }>

function BaseItem.SetOwner(self: BaseItem, owner: any, model: Model?): ()
	self.OwnerId = Simulation.GetId(owner)
	self.CharacterOwner = model

	local worldModel = self.WorldModel

	if not model then -- Remove owner
		if worldModel ~= nil then
			worldModel:Detach()
		end

		self.AnimationController:SetRig(nil)

		-- Always set inactive when there's no characer
		self.OnSetActive:Fire({ Name = "INVALID", State = "END" }, false)
	else
		if worldModel ~= nil then
			worldModel:Attach(model)
		end

		self.AnimationController:SetRig(model :: any)

		-- Forcefully set the item active. Ignore all other items
		local tags = self.Definition.Tags
		if tags and tags.AlwaysActive == true then
			self.OnSetActive:Fire({ Name = "INVALID", State = "END" }, true)
		end
	end
end

function BaseItem.AddTimer(self: BaseItem, timerName: string, duration: number): Timer
	local timer = Timer.new(duration)
	self.Timers[timerName] = timer
	return timer
end

function BaseItem.GetTimer(self: BaseItem, timerName: string): Timer
	return self.Timers[timerName]
end

function BaseItem.ClientUpdate(self: BaseItem): () end

function BaseItem.Update(self: BaseItem): ()
	for timerName, timer in self.Timers do
		timer:Update()
	end

	self.OnUpdate:Fire()
end

function BaseItem.PostUpdate(self: BaseItem): () end

function BaseItem.Equip(self: BaseItem): ()
	self.IsActive = true

	if self.WorldModel then
		self.WorldModel:SetVisible()
	end
end

function BaseItem.Unequip(self: BaseItem): ()
	self.IsActive = false

	if self.WorldModel then
		self.WorldModel:SetInvisible()
	end

	self.AnimationController:StopAll()
end

function BaseItem.Destroy(self: BaseItem): ()
	if self.WorldModel then
		self.WorldModel:Destroy()
	end

	self.AnimationController:StopAll()
	self.AnimationController:Destroy()
end

local function new(definition: ItemDefinition): BaseItem
	definition = inheritParentProperties(definition)

	local self = {
		Name = definition.Name,

		CharacterOwner = nil,

		Values = {},
		Timers = {},

		AnimationController = AnimationController.new(),
		IsActive = false,
		Definition = definition,
		WorldModel = ItemWorldModel.new(definition.WorldModel),

		OnOtherItemSetActive = Signal.new(),
		OnSetActive = Signal.new(),
		OnInput = Signal.new(),
		OnUpdate = Signal.new(),
	} :: Fields
	setmetatable(self, BaseItem)

	loadItemAnimations(definition, self.AnimationController)

	if definition.Values then
		for valueName, startingValue in definition.Values do
			self.Values[valueName] = startingValue
		end
	end

	if definition.Module then
		local implModule = ItemScripts:FindFirstChild(definition.Module, true)
		local impl = require(implModule) :: ItemImpl
		return impl.new(self)
	end

	return self
end

return {
	new = new,
}
