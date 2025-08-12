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

local TRANSPARENCY_EXCLUDE_LIST = { Handle = true }

local function createHandle(model: Model): ()
	local handle = Instance.new("Part")
	handle.Name = "Handle"
	handle.CanCollide = false
	handle.CanQuery = false
	handle.CanTouch = false
	handle.Anchored = false
	handle.Size = Vector3.new(0.25, 0.25, 0.25)
	handle.Transparency = 1
	handle:SetAttribute("LockTransparency", true)
	handle:PivotTo(model:GetPivot())
	handle.Parent = model

	model.PrimaryPart = handle

	for i, part in model:GetChildren() do
		if part.Name == "Handle" then
			continue
		end

		if not part:IsA("BasePart") then
			continue
		end

		part.Anchored = false
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false

		local weldConstraint = Instance.new("WeldConstraint")
		weldConstraint.Name = part.Name
		weldConstraint.Part0 = part
		weldConstraint.Part1 = handle
		weldConstraint.Parent = handle
	end
end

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

	ModelUtilities.SetInteractive(self.Model, false)
end

function ItemWorldModel.Detach(self: ItemWorldModel): ()
	self.HandleMotor.Part0 = nil
	self.HandleMotor.Parent = nil

	self.Model.Parent = nil
end

function ItemWorldModel.GetPart(self: ItemWorldModel, partName: string): BasePart?
	local part = self.Model:FindFirstChild(partName) :: BasePart?
	if not part then
		return nil
	end

	return part
end

function ItemWorldModel.SetVisible(self: ItemWorldModel): ()
	ModelUtilities.SetTransparency(self.Model, 0, TRANSPARENCY_EXCLUDE_LIST)
	ModelUtilities.ToggleEffects(self.Model, true)
end

function ItemWorldModel.SetInvisible(self: ItemWorldModel): ()
	ModelUtilities.SetTransparency(self.Model, 1, TRANSPARENCY_EXCLUDE_LIST)
	ModelUtilities.ToggleEffects(self.Model, false)
end

function ItemWorldModel.Destroy(self: ItemWorldModel): ()
	self.HandleMotor:Destroy()
	self.Model:Destroy()
end

local function new(worldModelDefinition: ItemWorldModelDefinition?): ItemWorldModel?
	if not worldModelDefinition then
		return nil
	end

	local model = (Assets:FindFirstChild(worldModelDefinition.Name, true) :: any) :: ItemModel

	local modelClone = model:Clone()

	if not modelClone:FindFirstChild("Handle") then
		createHandle(modelClone)
	end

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
	} :: Fields
	setmetatable(self, ItemWorldModel)

	self:SetInvisible()

	return self
end

return {
	new = new,
}
