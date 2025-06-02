local RunService = game:GetService("RunService")

local IS_SERVER = RunService:IsServer()

local ObjectCachesFolder = Instance.new("Folder")
ObjectCachesFolder.Name = "ObjectCaches"

if IS_SERVER then -- Camera trick
	ObjectCachesFolder.Parent = workspace.CurrentCamera
else
	ObjectCachesFolder.Parent = workspace
end

type Cacheable = BasePart | Model

local FAR_AWAY_CFRAME = CFrame.new(2 ^ 24, 2 ^ 24, 2 ^ 24)
local RESIZE_AMOUNT = 25
local DEFAULT_INITIAL_SIZE = 50

local bulkMovePartQueue = table.create(10_000) :: { BasePart }
local bulkMoveCFrameQueue = table.create(10_000) :: { CFrame }

local updateScheduled = false

local function getRootPart(instance: Cacheable): BasePart
	if instance:IsA("Model") then
		return instance.PrimaryPart :: BasePart
	end

	return instance
end

local function getParent(instance: BasePart): Cacheable
	local parent = instance.Parent :: Instance

	if parent.ClassName == "Model" then
		return parent
	end

	return instance
end

local function bulkMove()
	while true do
		workspace:BulkMoveTo(bulkMovePartQueue, bulkMoveCFrameQueue, Enum.BulkMoveMode.FireCFrameChanged)

		table.clear(bulkMovePartQueue)
		table.clear(bulkMoveCFrameQueue)

		updateScheduled = false
		coroutine.yield()
	end
end
local bulkMoveThread = coroutine.create(bulkMove)

local function createCacheContainer(name: string?): Folder
	local container = Instance.new("Folder")
	container.Name = name or "ObjectCache"

	return container
end

local ObjectCache = {}
ObjectCache.__index = ObjectCache

type Fields = {
	Container: Folder,
	Size: number,

	ObjectTemplate: Cacheable,
	FreeObjectMap: { [BasePart]: true }, -- BaseParts or Model PrimaryParts
	FreeObjects: { BasePart }, -- BaseParts or Model PrimaryParts
}

export type ObjectCache = setmetatable<Fields, typeof({ __index = ObjectCache })>

function ObjectCache.Expand(self: ObjectCache, amount: number?): BasePart
	local expandAmount = amount or RESIZE_AMOUNT

	local initialLength = #self.FreeObjects

	local newParts = table.create(expandAmount) :: { BasePart } -- The parts to move
	local newCFrames = table.create(expandAmount, FAR_AWAY_CFRAME)
	local newObjects = table.create(expandAmount) :: { Cacheable } -- Parts / models to add under the container

	for i = initialLength + 1, initialLength + expandAmount do
		local clone = self.ObjectTemplate:Clone()

		local root = getRootPart(clone)
		self.FreeObjects[i] = root

		local offset = i - initialLength
		newParts[offset] = root
		newObjects[offset] = clone
	end

	workspace:BulkMoveTo(newParts, newCFrames, Enum.BulkMoveMode.FireCFrameChanged)

	for i, newObject in newObjects do
		newObject.Parent = self.Container
	end

	return self.FreeObjects[initialLength + expandAmount]
end

function ObjectCache.Get(self: ObjectCache, targetCFrame: CFrame?): BasePart
	local part = table.remove(self.FreeObjects) or self:Expand()

	self.FreeObjectMap[part] = nil
	if targetCFrame then
		table.insert(bulkMovePartQueue, part)
		table.insert(bulkMoveCFrameQueue, targetCFrame)

		if not updateScheduled then
			updateScheduled = true
			task.defer(bulkMoveThread)
		end
	end

	return part
end

function ObjectCache.Return(self: ObjectCache, part: BasePart)
	if self.FreeObjectMap[part] then
		return
	end

	self.FreeObjectMap[part] = true

	table.insert(self.FreeObjects, part)
	table.insert(bulkMovePartQueue, part)
	table.insert(bulkMoveCFrameQueue, FAR_AWAY_CFRAME)

	if not updateScheduled then
		updateScheduled = true
		task.defer(bulkMoveThread)
	end

	local parent = getParent(part)

	-- Remove stuff that's not supposed to be here (possibly redundant)
	for i, child in parent:GetChildren() do
		if not self.ObjectTemplate:FindFirstChild(child.Name) then
			child:Destroy()
		end
	end

	parent.Parent = self.Container
end

function ObjectCache.IsInUse(self: ObjectCache, part: BasePart): boolean
	return self.FreeObjectMap[part] == nil
end

function ObjectCache.Update(self: ObjectCache): ()
	task.spawn(bulkMoveThread)
end

function ObjectCache.Destroy(self: ObjectCache): ()
	self.Container:Destroy()
end

local function new(name: string, template: Cacheable, initialSize: number?): ObjectCache
	local self = {
		Container = createCacheContainer(name),
		Size = initialSize or DEFAULT_INITIAL_SIZE,

		ObjectTemplate = template,
		FreeObjectMap = {},
		FreeObjects = {},
	}
	setmetatable(self, ObjectCache)

	for i = 1, self.Size do
		local clone = template:Clone()
		local root = getRootPart(clone)
		self.FreeObjects[i] = root

		root.CFrame = FAR_AWAY_CFRAME
		clone.Parent = self.Container
	end

	self.Container.Parent = ObjectCachesFolder

	return self
end

return {
	new = new,
}
