local RunService = game:GetService("RunService")
local Players = game:GetService("Players")

local IS_CLIENT = RunService:IsClient()

local Types = require("@Types")
local InputState = require("@Shared/Input/InputState")
local ItemSchema = require("@Shared/Items/ItemSchema")
local Entity = require("@Core/Simulation/Entity")
local Simulation = require("@Core/Simulation/Simulation")
local PlayerClass = require("./Definitions/PlayerClass")
local BaseItem = require("@Shared/Items/BaseItem")
local Inventory = require("./Inventory")
local Input = require("@Client/Input")

local p = require("@Network/Protocol")
local i = require("@Core/Simulation/Interpolator")

type InputInfo = InputState.InputInfo
type InputState = InputState.InputState
type PlayerRecord = Simulation.PlayerRecord
type PlayerClass = PlayerClass.PlayerClass
type Inventory = Inventory.Inventory
type BaseItem = BaseItem.BaseItem

local protocol
do
	-- I pray to God there be better ways
	local allPossibleItemSlotNames = {}
	for class, classDefinition in PlayerClass :: { [string]: any } do
		local inventory = classDefinition.Inventory

		if not inventory then
			continue
		end

		for slotName in inventory do
			if not allPossibleItemSlotNames[slotName] then
				allPossibleItemSlotNames[slotName] = true
			end
		end
	end

	protocol = p.build(p.table({
		PlayerId = p.u8,
		PlayerClass = p.keys(PlayerClass),

		ItemMap = p.map(p.keys(allPossibleItemSlotNames), p.keys(ItemSchema.Definitions)),
	}))
end

--[[
local interpolator = i.build({
	Position = i.lerp,
}, {
	WorldModel = true,
})
    ]]

local Character = {
	ClassName = "Character",
	IsLocal = false,

	Protocol = protocol,
	--Interpolator = interpolator,
}
Character.__index = Character

type Fields = {
	WorldModel: Model?,
	InputState: InputState,
	PlayerId: number,
	PlayerRecord: PlayerRecord?,
	PlayerClass: PlayerClass,

	Inventory: Inventory,

	Position: Vector3,

	ItemMap: { [string]: string },
}

type Metatable = {
	__index: typeof(Character),
}

export type Character = setmetatable<Fields, Metatable>

function Character.SetPlayerClass(self: Character, class: PlayerClass): ()
	-- This is dumb
	local classInformation = (PlayerClass :: { [PlayerClass]: any })[class]

	self.PlayerClass = class
	self.Inventory:ApplySlotsDefinition(classInformation.Inventory)
end

function Character.SetWorldModel(self: Character, model: Model?): ()
	if model == self.WorldModel then
		return
	end

	self.WorldModel = model

	if model then
		Entity.TagInstance(self, model)
	end

	for i, item in self.Inventory:GetItems() do
		item:SetCharacterOwner(model)
	end
end

function Character.AddItem(self: Character, item: BaseItem): ()
	item:SetCharacterOwner(self.WorldModel)

	local slotName = self.Inventory:AddItem(item, self.PlayerClass)
	self.ItemMap[slotName] = item.Name
	Simulation.Insert(item)
end

function Character.Init(self: Character): ()
	self.InputState = InputState.new()
	self.Inventory = Inventory.new()

	if IS_CLIENT and Simulation.IsOwnedByPlayer(self) then
		self.PlayerRecord = Simulation.GetPlayerRecord()
		self.InputState = Input.InputState
	end

	self.InputState.OnInput:Connect(function(inputInfo: InputInfo)
		self.Inventory:OnInput(inputInfo)
	end)
end

function Character.ClientUpdate(self: Character): ()
	-- We do not update the input state here. Client simulation does that for us.
	if Simulation.IsOwnedByPlayer(self) then
		self:SetPlayerClass(self.PlayerClass)
		self:SetWorldModel(Players.LocalPlayer.Character)

		-- Create items locally
		for slotName, itemName in self.ItemMap do
			local currentSlot = self.Inventory.Slots[slotName]

			if not currentSlot then
				continue
			end

			local item = currentSlot.Item
			if item and item.Name == itemName then
				continue
			end

			local newItem = BaseItem.new(ItemSchema.Definitions[itemName])
			newItem:SetCharacterOwner(self.WorldModel)
			self.Inventory:AddItemToSlot(newItem, slotName)
			Simulation.Insert(newItem)
		end
	end
end

function Character.Update(self: Character): ()
	-- Apply commands
	local playerRecord = self.PlayerRecord
	if playerRecord then
		for i, command in playerRecord.CommandQueue do
			-- Apply inputs
			self.InputState:SetStates(command.Inputs)
		end
	end

	self.InputState:Update()
end

function Character.PostUpdate(self: Character): ()
	return
end

function Character.Destroy(self: Character): ()
	if self.WorldModel then
		self.WorldModel:Destroy()
	end

	return
end

Entity.RegisterClass(Character)

local function new(player: Player?): Character
	local playerRecord = if player then Simulation.GetPlayerRecord(player) else nil

	local self = {
		InputState = InputState.new(),
		PlayerId = if playerRecord then playerRecord.PlayerId else -1,
		PlayerRecord = playerRecord,
		PlayerClass = "None",

		Position = Vector3.zero,

		ItemMap = {},
	} :: Fields
	setmetatable(self, Character)

	self:Init()

	return self
end

return {
	new = new,
}
