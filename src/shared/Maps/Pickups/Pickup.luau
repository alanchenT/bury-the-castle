local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Entity = require("@Core/Simulation/Entity")
local Timer = require("@Utilities/Timer")
local ModelUtilities = require("@Utilities/ModelUtilities")
local Simulation = require("@Core/Simulation/Simulation")
local Character = require("@Shared/Character/Character")
local Definitions = require("./Definitions") :: { [PickupType]: { [PickupSize]: PickupDefinition } }

local p = require("@Network/Protocol")

local Assets = ReplicatedStorage:WaitForChild("Assets") :: Folder
local Models = Assets:WaitForChild("Models") :: Folder

type Timer = Timer.Timer
type TimerStatus = Timer.TimerStatus
type Character = Character.Character

export type PickupDefinition = {
	WorldModel: {
		Name: string,
	},

	Values: { [string]: number },
	OnPickup: (self: Pickup) -> ()?,
}

export type PickupConstructorParams = {
	Type: PickupType,
	Size: PickupSize,

	RespawnTime: number?,
	IsRespawning: boolean?,

	OnPickup: (self: Pickup) -> ()?,
}

local DEFAULT_RESPAWN_TIME = 10

local pickupTypes = {
	Health = 1,
	Charge = 2,
	Cleanse = 3,
}
export type PickupType = keyof<typeof(pickupTypes)>

local pickupSizes = {
	Small = 1,
	Medium = 2,
	Large = 3,
}
export type PickupSize = keyof<typeof(pickupSizes)>

local protocol = p.build(p.table({
	Type = p.keys(pickupTypes),
	Size = p.keys(pickupSizes),
	CFrame = p.cframe,
	IsActive = p.boolean,
}))

local Pickup = {
	ClassName = "Pickup",
	IsLocal = false,

	Protocol = protocol,

	InstanceKeys = {
		WorldModel = true,
	},
}
Pickup.__index = Pickup

type Fields = {
	Type: PickupType,
	Size: PickupSize,

	CFrame: CFrame,
	WorldModel: Model,
	IsActive: boolean,

	IsRespawning: boolean,
	RespawnTimer: Timer,

	BoundingBoxSize: Vector3,

	VisualRotation: CFrame,
}

export type Pickup = setmetatable<Fields, typeof({ __index = Pickup })>

function Pickup.OnPickup(self: Pickup, character: Character): boolean
	local definition = Definitions[self.Type][self.Size]

	if self.Type == "Health" then
		local health = character.Values.Health.Value
		local maxHealth = character.Values.MaxHealth.Value

		if not health or not maxHealth then
			return false
		end

		if health <= 0 or health >= maxHealth then
			return false
		end

		character.Values.Health:SetBaseValue(
			math.min(health + definition.Values.MaxHealthPercent * maxHealth, maxHealth)
		)

		return true
	elseif self.Type == "Cleanse" then
	elseif self.Type == "Charge" then
	end

	return false
end

function Pickup.SetPosition(self: Pickup, position: Vector3): ()
	position = Vector3.new(position.X, position.Y + 2, position.Z)
	self.CFrame = CFrame.new(position)
end

function Pickup.SetActive(self: Pickup, state: boolean): ()
	local primaryPart = self.WorldModel.PrimaryPart :: BasePart

	primaryPart.CanTouch = state
	self.IsActive = state
end

function Pickup.Init(self: Pickup): ()
	self.VisualRotation = CFrame.new()

	local definition = Definitions[self.Type][self.Size]
	local worldModelName = definition.WorldModel.Name

	local model = Models:FindFirstChild(worldModelName, true) :: Model?
	if not model then
		return
	end

	self.WorldModel = model:Clone()
	self.WorldModel.Parent = Entity.EntityModelsFolder

	self.BoundingBoxSize = self.WorldModel:GetExtentsSize() * 1.25
end

-- Rotate and bob!
function Pickup.ClientUpdate(self: Pickup): ()
	self.WorldModel:PivotTo(self.CFrame * self.VisualRotation)

	if not self.IsActive then
		ModelUtilities.SetTransparency(self.WorldModel, 1)
		return
	end

	ModelUtilities.SetTransparency(self.WorldModel, 0)

	-- TODO: Client can configure whether they want this to happen or not
	self.VisualRotation *= CFrame.Angles(0, math.rad(1), 0)
end

function Pickup.Update(self: Pickup): ()
	self.WorldModel:PivotTo(self.CFrame)

	local isRespawning = not self.IsActive and self.IsRespawning and self.RespawnTimer.IsActive
	if isRespawning then
		self.RespawnTimer:Update()
		return
	end

	local parts = workspace:GetPartBoundsInBox(self.CFrame, self.BoundingBoxSize)
	local entities = Simulation.GetEntityIdsFromPartList(parts)

	for entityId in entities do
		local entity = Simulation.FromId(entityId)

		if entity.ClassName == "Character" then
			local character = entity :: Character
			local success = self:OnPickup(character)

			if success then
				self:SetActive(false)
				self.RespawnTimer:Start()
				break
			end
		end
	end
end

function Pickup.PostUpdate(self: Pickup): ()
	-- One-time use pickup
	if not self.IsActive and not self.IsRespawning then
		Simulation.Remove(self)
	end
end

function Pickup.Destroy(self: Pickup): ()
	self.WorldModel:Destroy()
	self.RespawnTimer:Pause()
end

Entity.RegisterClass(Pickup)

local function new(params: PickupConstructorParams): Pickup
	local self = {
		Type = params.Type,
		Size = params.Size,
		CFrame = CFrame.new(),
		IsActive = true,

		IsRespawning = if params.IsRespawning ~= nil then params.IsRespawning else true,
		RespawnTimer = Timer.new(params.RespawnTime or DEFAULT_RESPAWN_TIME),
	} :: Fields
	setmetatable(self, Pickup)

	self:Init()
	self:SetActive(true)

	self.RespawnTimer.Ended:Connect(function(status: TimerStatus, t: number)
		if status == "COMPLETED" then
			self:SetActive(true)
		end
	end)

	return self
end

return {
	new = new,
}
