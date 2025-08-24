local Players = game:GetService("Players")
local Lighting = game:GetService("Lighting")

local Types = require("@Types")
local RunContext = require("@Shared/RunContext")
local InputState = require("@Shared/Input/InputState")
local ItemSchema = require("@Shared/Items/ItemSchema")
local Entity = require("@Core/Simulation/Entity")
local Simulation = require("@Core/Simulation/Simulation")
local PlayerClass = require("./Definitions/PlayerClass")
local BaseItem = require("@Shared/Items/BaseItem")
local Inventory = require("./Inventory")
local MovementController = require("./MovementController")
local Input = require("@Client/Input")
local Signal = require("@Utilities/Signal")
local TableUtilities = require("@Utilities/TableUtilities")

local Charm = require("@Packages/Charm")

local atom = Charm.atom
local subscribe = Charm.subscribe

local p = require("@Network/Protocol")
local proxy = require("@Network/Proxy")
local i = require("@Core/Simulation/Interpolator")

type Atom<T> = Charm.Atom<T>
type Team = Types.Team
type InputInfo = InputState.InputInfo
type InputState = InputState.InputState
type PlayerRecord = Simulation.PlayerRecord
type PlayerClass = PlayerClass.PlayerClass
type Inventory = Inventory.Inventory
type BaseItem = BaseItem.BaseItem
type Signal<T...> = Signal.Signal<T...>
type MovementController = MovementController.MovementController

type PlayerClassDefinition = {
	Values: { [string]: number },
	Inventory: { [string]: InputState.Input }?,
}

local BOUNDING_BOX_COLLISION_GROUP = "BoundingBox"
local LOCK_PARENT = Lighting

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

		Values = p.partial({
			Health = p.u32,
			MaxHealth = p.u32,
		}),
	}))
end

local proxyTable = proxy.table({
	Fields = {
		Values = proxy.atomTable(),
		PlayerClass = proxy.atom(),
	},
})
--[[
local interpolator = i.build({
	Position = i.lerp,
}, {
	WorldModel = true,
})
    ]]

local function getModelBoundingBoxSize(model: Model): Vector3
	local size = model:GetExtentsSize()
	local diameter = math.max(size.X, size.Z) + 1
	return Vector3.new(size.Y + 1, diameter, diameter)
end

local function createBoundingBox(model: Model): BasePart
	local primaryPart = model.PrimaryPart :: BasePart

	local boundingBox = Instance.new("Part")
	boundingBox.Name = "BoundingBox"
	boundingBox.Shape = Enum.PartType.Cylinder
	boundingBox.CollisionGroup = BOUNDING_BOX_COLLISION_GROUP
	boundingBox.Orientation = Vector3.new(0, 0, -90)
	boundingBox.Size = getModelBoundingBoxSize(model)
	boundingBox.Transparency = 1
	boundingBox.Position = primaryPart.Position
	boundingBox.Parent = model

	local weld = Instance.new("WeldConstraint")
	weld.Name = "BoundingBoxWeld"
	weld.Part0 = primaryPart
	weld.Part1 = boundingBox
	weld.Parent = primaryPart

	return boundingBox
end

local function setModelChildrenCollision(model: Model): ()
	for i, part in model:GetChildren() do
		if not part:IsA("BasePart") then
			continue
		end

		if part.Name == "BoundingBox" then
			continue
		end

		part.CollisionGroup = "NonSolid"
	end
end

local function createCollider(model: Model): BasePart
	local primaryPart = model.PrimaryPart :: BasePart

	-- vector.max
	local colliderDimension = math.max(primaryPart.Size.X, primaryPart.Size.Y, primaryPart.Size.Z)

	local collider = Instance.new("Part")
	collider.Name = "Collider"
	collider.Shape = Enum.PartType.Ball
	collider.Size = Vector3.new(colliderDimension, colliderDimension, colliderDimension)
	collider.Transparency = 1
	collider.Position = primaryPart.Position
	collider.Parent = primaryPart

	local weld = Instance.new("WeldConstraint")
	weld.Name = "ColliderWeld"
	weld.Part0 = primaryPart
	weld.Part1 = collider
	weld.Parent = primaryPart

	return collider
end

local Character = {
	ClassName = "Character",
	IsLocal = false,

	Protocol = protocol,
	Proxy = proxyTable,
	--Interpolator = interpolator,

	InstanceKeys = {
		WorldModel = true,

		ServerGhost = true,
	},
}
Character.__index = Character

type Fields = {
	WorldModel: Model?,

	InputState: InputState,
	PlayerId: number,
	PlayerRecord: PlayerRecord,
	PlayerClass: Atom<PlayerClass>,

	Team: Team,

	Inventory: Inventory,
	MovementController: MovementController,
	ItemMap: { [string]: string }, -- Map of items we are actively using. Cleared out when we die

	Position: Vector3,

	Values: { [string]: Atom<number> },
	ValueOverrides: { [string]: number },

	Died: Signal<>,

	Id: number,
}

type Metatable = {
	__index: typeof(Character),
}

export type Character = setmetatable<Fields, Metatable>

-- Items will be created when the character spawns
function Character.SetItems(self: Character, items: { [string]: string }): ()
	for slotName, itemName in items do
		local slot = self.Inventory.Slots[slotName]
		if not slot then
			warn(`No slot "{slotName}" in inventory`)
			continue
		end

		slot.ItemName = itemName
	end
end

function Character.ResetInventory(self: Character): ()
	self.Inventory:ClearItems()
	self.Inventory:ClearSlots()
end

function Character.LockWorldModel(self: Character, state: boolean): ()
	if not self.WorldModel then
		return
	end

	local primaryPart = self.WorldModel.PrimaryPart :: BasePart
	primaryPart.Anchored = state

	if state then
		self.WorldModel.Parent = LOCK_PARENT
	else
		self.WorldModel.Parent = Entity.ReplicatedEntityModelsFolder
	end
end

function Character.CreateItems(self: Character): ()
	for slotName, slot in self.Inventory.Slots do
		local itemName = slot.ItemName
		if not itemName then
			continue
		end

		local item = BaseItem.new(ItemSchema.Definitions[itemName])
		self:AddItem(item, slotName)
	end
end

function Character.SetValues(self: Character, values: { [string]: number }): ()
	values = TableUtilities.Reconcile(self.ValueOverrides, values) :: { [string]: number }

	for valueName, initialValue in values do
		local value = self.Values[valueName]

		if not value then
			self.Values[valueName] = atom(initialValue)
		else
			self.Values[valueName](initialValue)
		end
	end
end

function Character.GetName(self: Character): string
	if self.PlayerRecord and self.PlayerRecord.Player then -- TODO
		return self.PlayerRecord.Player.Name
	end

	if not self.WorldModel then
		return self.ClassName
	end

	return self.WorldModel.Name
end

function Character.SetPlayerClass(self: Character, class: PlayerClass): ()
	self.PlayerClass(class)
end

function Character.SetTeam(self: Character, team: Team): () end

function Character.SetWorldModel(self: Character, model: Model?): ()
	if model == self.WorldModel then
		return
	end

	self.WorldModel = model

	if model then
		Entity.TagInstance(self, model)

		if RunContext.IsServer then
			setModelChildrenCollision(model)
			createBoundingBox(model)
		end

		if RunContext.IsClient then
			model.Archivable = true
		end

		self.PlayerRecord.CharacterModel = model
		model.Parent = Entity.ReplicatedEntityModelsFolder
	end

	for i, item in self.Inventory:GetItems() do
		item:SetOwner(self, model)
	end

	if model == nil then
		self.MovementController:SetHumanoid()
	else
		self.MovementController:SetHumanoid(model:FindFirstChild("Humanoid") :: Humanoid)
	end
end

function Character.ApplyImpulse(self: Character, force: Vector3): ()
	self.MovementController:ApplyImpulse(force)
end

function Character.Spawn(self: Character, cFrame: CFrame?): ()
	-- Fill in item map
	for slotName, slot in self.Inventory.Slots do
		local itemName = slot.ItemName

		if itemName == nil then
			continue
		end

		self.ItemMap[slotName] = itemName
	end

	self:SetValues((PlayerClass :: { [PlayerClass]: PlayerClassDefinition })[self.PlayerClass()].Values)

	local worldModel = self.WorldModel
	if worldModel then
		self:LockWorldModel(false)

		local primaryPart = worldModel.PrimaryPart :: BasePart

		if self.PlayerRecord.Player then
			primaryPart:SetNetworkOwner()
		end

		local spawnCFrame = cFrame or CFrame.new(30, 20, -40)
		worldModel:PivotTo(spawnCFrame) -- TODO: DETERMINE SPAWN POSITION
	end

	self:CreateItems()
end

function Character.Respawn(self: Character): ()
	self:Spawn()
end

function Character.IsDead(self: Character): boolean
	return self.Values.Health() <= 0
end

function Character.GetVelocity(self: Character): Vector3
	if not self.WorldModel then
		return Vector3.zero
	end

	local primaryPart = self.WorldModel.PrimaryPart :: BasePart
	return primaryPart.AssemblyLinearVelocity
end

function Character.GetBoundingBox(self: Character): BasePart?
	if not self.WorldModel then
		return nil
	end

	return self.WorldModel:FindFirstChild("BoundingBox") :: BasePart?
end

function Character.AddItem(self: Character, item: BaseItem, slot: string?): ()
	item:SetOwner(self, self.WorldModel)

	if slot then
		self.Inventory:AddItemToSlot(item, slot)
	else
		self.Inventory:AddItem(item, self.PlayerClass())
	end

	Simulation.Insert(item)
end

function Character.Init(self: Character): ()
	self.Values = {
		Health = atom(0),
		MaxHealth = atom(0),
	}

	self.ValueOverrides = {}
	self.PlayerClass = atom("None")

	self.InputState = InputState.new()
	self.Inventory = Inventory.new()

	self.Died = Signal.new()

	local ownedByClient = RunContext.IsClient and Simulation.IsOwnedByPlayer(self)

	if ownedByClient then
		self.PlayerRecord = Simulation.GetPlayerRecord()
		self.InputState = Input.InputState
	end

	self.MovementController = MovementController.new(self.InputState)

	self.InputState.OnInput:Connect(function(inputInfo: InputInfo)
		local shouldNotProcessInput = self:IsDead() -- This is dumb
		if shouldNotProcessInput then
			return
		end

		self.Inventory:OnInput(inputInfo)
	end)

	-- This is dumb
	subscribe(self.Values.Health :: () -> number, function(state: number, prev: number)
		if state <= 0 then
			self.Died:Fire()

			self.Inventory:DestroyItems()
			table.clear(self.ItemMap)

			self:LockWorldModel(true)
		end
	end)

	subscribe(self.PlayerClass :: () -> PlayerClass, function(state: PlayerClass, prev: PlayerClass)
		-- This is dumb
		local classInformation = (PlayerClass :: { [PlayerClass]: PlayerClassDefinition })[state]

		if classInformation.Inventory then
			self:ResetInventory()
			self.Inventory:ApplySlotsDefinition(classInformation.Inventory)
		end

		self:SetValues(classInformation.Values)
	end)
end

function Character.ClientUpdate(self: Character): ()
	-- We do not update the input state here. Client simulation does that for us.
	if Simulation.IsOwnedByPlayer(self) then
		if Players.LocalPlayer.Character ~= nil then
			self:SetWorldModel(Players.LocalPlayer.Character)
		end

		self.MovementController:Update()

		if self:IsDead() then
			if self.WorldModel then
				self.MovementController:SetHumanoid(self.WorldModel:FindFirstChild("Humanoid") :: Humanoid)
			end
		end

		-- Remove items
		for slotName, slot in self.Inventory.Slots do
			local itemName = self.ItemMap[slotName]

			if not itemName or (slot.Item and itemName ~= slot.Item.Name) then
				local item = self.Inventory:RemoveItemFromSlot(slotName)
				if item then
					Simulation.Remove(item)
				end
			end
		end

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
			newItem:SetOwner(self, self.WorldModel)

			self.Inventory:AddItemToSlot(newItem, slotName)
			Simulation.Insert(newItem)
		end
	end
end

function Character.Update(self: Character): ()
	self.InputState.LatestInputTime = workspace:GetServerTimeNow()

	-- Apply commands
	local playerRecord = self.PlayerRecord
	if not playerRecord.IsBot then -- TODO: Make bots generate commands so this isn't necessary
		for i, command in playerRecord.CommandQueue do
			-- Apply inputs
			self.InputState:SetStates(command.Inputs)
			self.InputState.LatestInputTime = command.CreationTime
		end
	end

	self.InputState:Update()

	-- Bots only
	if not self.PlayerRecord.Player then
		self.MovementController:Update()
	end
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
	local playerRecord = if player then Simulation.GetPlayerRecord(player) else Simulation.CreateBotPlayerRecord()

	local self = {
		InputState = InputState.new(),
		PlayerId = if playerRecord then playerRecord.PlayerId else -1,
		PlayerRecord = playerRecord,

		Team = "UNASSIGNED",

		Position = Vector3.zero,

		ItemMap = {},
		ValueOverrides = {},
	} :: Fields
	setmetatable(self, Character)

	self:Init()

	return self
end

return {
	new = new,
}
