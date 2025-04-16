local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ModelUtilities = require("@Utilities/ModelUtilities")

local Assets = ReplicatedStorage:WaitForChild("Assets") :: Folder

type WorldModelMotorOffsetData = {
	Position: Vector3?,
	Orientation: Vector3?,
}

export type ItemModel = Model & {
	Handle: BasePart,
}

export type ItemWorldModelAttachOption = "RightHand" | "LeftHand"
export type ItemWorldModelDefinition = {
	Name: string,
	Attach: ItemWorldModelAttachOption,

	C0: {
		Position: Vector3?,
		Orientation: Vector3?,
	},
	C1: {
		Position: Vector3?,
		Orientation: Vector3?,
	},
}

local ItemWorldModel = {}
ItemWorldModel.__index = ItemWorldModel

type Fields = {
	Model: ItemModel,

	AttachTo: ItemWorldModelAttachOption,

	HandleMotor: Motor6D,

	BaseC0: CFrame,
	BaseC1: CFrame,
}

export type ItemWorldModel = setmetatable<Fields, { __index: typeof(ItemWorldModel) }>

-- Converts the Vector3 pair in the definition to the corresponding CFrame
local function parseMotorOffsets(data: WorldModelMotorOffsetData): CFrame
	local positionCFrame = CFrame.new(data.Position or Vector3.zero)

	local orientationVector = data.Orientation or Vector3.zero

	local x = math.sign(orientationVector.X) * math.rad(math.abs(orientationVector.X))
	local y = math.sign(orientationVector.Y) * math.rad(math.abs(orientationVector.Y))
	local z = math.sign(orientationVector.Z) * math.rad(math.abs(orientationVector.Z))

	local orientationCFrame = CFrame.fromOrientation(x, y, z)

	return positionCFrame * orientationCFrame
end

function ItemWorldModel.GetPosition(self: ItemWorldModel): Vector3
	return self.Model:GetPivot().Position
end

function ItemWorldModel.Attach(self: ItemWorldModel, character: Model): ()
	if self.Model.Parent == character then
		return
	end

	-- Dumb WaitForChild but it's ok
	local bodyPart = character:WaitForChild(self.AttachTo) :: BasePart

	self.Model.Parent = character

	self.HandleMotor.Part0 = bodyPart
	self.HandleMotor.Parent = bodyPart
end

function ItemWorldModel.Detach(self: ItemWorldModel): ()
	self.HandleMotor.Part0 = nil
	self.HandleMotor.Parent = nil

	self.Model.Parent = nil
end

function ItemWorldModel.SetVisible(self: ItemWorldModel): ()
	ModelUtilities.SetTransparency(self.Model, 0)
end

function ItemWorldModel.SetInvisible(self: ItemWorldModel): ()
	ModelUtilities.SetTransparency(self.Model, 1)
end

function ItemWorldModel.Destroy(self: ItemWorldModel): ()
	self.HandleMotor:Destroy()
	self.Model:Destroy()
end

local function new(worldModelDefinition: ItemWorldModelDefinition?): ItemWorldModel?
	if not worldModelDefinition then
		return nil
	end

	local model = Assets:FindFirstChild(worldModelDefinition.Name, true) :: ItemModel?
	if not model then
		return nil
	end

	local modelClone = model:Clone()

	-- Create Motor6D
	local handleMotor = Instance.new("Motor6D")
	handleMotor.Name = "Grip"
	handleMotor.Part1 = modelClone.Handle

	local baseC0 = parseMotorOffsets(worldModelDefinition.C0)
	local baseC1 = parseMotorOffsets(worldModelDefinition.C1)

	handleMotor.C0 = baseC0
	handleMotor.C1 = baseC1

	local self = {
		Model = modelClone,

		AttachTo = worldModelDefinition.Attach,

		HandleMotor = handleMotor,

		BaseC0 = baseC0,
		BaseC1 = baseC1,
	}
	setmetatable(self, ItemWorldModel)

	self:SetInvisible()

	return self
end

return {
	new = new,
}
