local RunService = game:GetService("RunService")

local IS_SERVER = RunService:IsServer()

local Projectile = require("../Projectile")
local Simulation = require("@Core/Simulation/Simulation")
local Bomb = require("./Bomb")

type Projectile = Projectile.Projectile

local function attach(self: Projectile, part: BasePart, projectile: Projectile): ()
	local id = projectile.Id

	if self.Constraints[id] then -- Already attached
		return
	end

	local otherConstraint = projectile.Constraints[self.Id]
	if otherConstraint and otherConstraint.ClassName == "WeldConstraint" then -- They attached to us already
		return
	end

	local raycastParams = RaycastParams.new()
	raycastParams.FilterType = Enum.RaycastFilterType.Include
	raycastParams:AddToFilter(part)

	local result = workspace:Raycast(self.CFrame.Position, (part.Position - self.CFrame.Position), raycastParams)
	if not result then
		return
	end

	self.PrimaryPart.Position = result.Position + result.Normal

	local weldConstraint = Instance.new("WeldConstraint")
	weldConstraint.Part0 = self.PrimaryPart
	weldConstraint.Part1 = part
	weldConstraint.Parent = self.PrimaryPart
	weldConstraint.Name = tostring(id)

	part.Destroying:Connect(function()
		self.Constraints[id] = nil
		weldConstraint:Destroy()
	end)

	self.Constraints[id] = weldConstraint
end

local function destroyWelds(self: Projectile): ()
	for entityId, weldConstraint in self.Constraints do
		weldConstraint:Destroy()
		self.Constraints[entityId] = nil
	end
end

local function postUpdate(self: Projectile): ()
	if self.Values.Fuse == 0 then
		destroyWelds(self)
	end
end

local function touched(self: Projectile, part: BasePart): ()
	local entityId = Simulation.GetEntityIdFromPart(part)

	-- Hit the ground, so light the fuse
	if not entityId then
		return
	end

	local entity = Simulation.FromId(entityId)

	if entity.Classes.Projectile then
		attach(self, part, entity :: Projectile)
	end
end

local function new(self: Projectile): Projectile
	Bomb.new(self)

	if IS_SERVER then
		self.Touched:Connect(function(part: BasePart)
			touched(self, part)
		end)

		self.OnPostUpdate:Connect(function()
			postUpdate(self)
		end)

		self.Destroy = function()
			destroyWelds(self)
			Projectile.Destroy(self)
		end
	end

	return self
end

return {
	new = new,
}
