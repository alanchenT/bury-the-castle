local Types = require("@Types")
local AssetManager = require("@Shared/Assets/AssetManager")
local AnimationController = require("@Shared/Effects/Animations/AnimationController")
local Signal = require("@Utilities/Signal")
local ItemWorldModel = require("./ItemWorldModel")

type Input = Types.Input
type InputInfo = Types.InputInfo
type PlayerClass = Types.PlayerClass
type AnimationController = AnimationController.AnimationController
type Signal<T...> = Signal.Signal<T...>
type ItemWorldModel = ItemWorldModel.ItemWorldModel
type ItemWorldModelDefinition = ItemWorldModel.ItemWorldModelDefinition

export type ActionEvent = {}

export type ActionDefinition = {
	Name: string,
	Inputs: Input,
	Events: {},
}

export type ItemDefinition = {
	Name: string,
	DisplayName: string,

	Tags: {
		Equippable: boolean?,
		Unequippable: boolean?,
	},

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

local BaseItem = {
	ClassName = "BaseItem",
	IsLocal = true,
}
BaseItem.__index = BaseItem

type Fields = {
	Values: { [string]: number },
	AnimationController: AnimationController,
	IsActive: boolean,
	Definition: ItemDefinition,

	OnOtherItemSetActive: Signal<BaseItem, InputInfo, boolean>,
	OnSetActive: Signal<InputInfo, boolean>,
}

export type BaseItem = setmetatable<Fields, { __index: typeof(BaseItem) }>

function BaseItem.SetOwner(self: BaseItem, owner: any): () end

function BaseItem.AddAction(self: BaseItem, definition: ActionDefinition): () end

function BaseItem.OnInput(self: BaseItem, inputInfo: InputInfo): () end

function BaseItem.Update(self: BaseItem): () end

local function new(definition: ItemDefinition)
	local self = {
		Values = {},
		AnimationController = AnimationController.new(),
		IsActive = false,
		Definition = definition,

		OnOtherItemSetActive = Signal.new(),
		OnSetActive = Signal.new(),
	}
	setmetatable(self, BaseItem)

	loadItemAnimations(definition, self.AnimationController)

	return self
end

return {
	new = new,
}
