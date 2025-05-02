local RunService = game:GetService("RunService")

local IS_SERVER = RunService:IsServer()

local Projectile = require("../Projectile")
local Simulation = require("@Core/Simulation/Simulation")
local Network = require("@Network/Network")
local Globals = require("@Shared/Globals")

local effectEvent = Network.Event("Effect")

type Projectile = Projectile.Projectile

export type BombDefinition = Projectile.ProjectileDefinition & {
	Fuse: number,
}

local function explode(self: Projectile): ()
	local position = self.CFrame.Position

	effectEvent:FireAll({
		Name = "Explosion",
		EffectData = {
			CFrame = CFrame.new(position, position - self.PrimaryPart.AssemblyLinearVelocity.Unit),
			Scale = 2,
		},
	})

	local overlapParams = OverlapParams.new()
	overlapParams:AddToFilter(self.WorldModel)
	overlapParams.FilterType = Enum.RaycastFilterType.Exclude

	local results = workspace:GetPartBoundsInRadius(position, 10, overlapParams)

	for i, hitPart in results do
		local entityId = Simulation.GetEntityIdFromPart(hitPart)

		if not entityId then
			continue
		end

		local entity = Simulation.FromId(entityId)

		if entity.ClassName == "Projectile" then
			local bomb = entity :: Projectile
			local direction = bomb.CFrame.Position - position
		elseif entity.ClassName == "Character" then
		end
	end
end

local function update(self: Projectile): ()
	if self.Values.IsFuseActive then
		self.Values.Fuse -= Globals.DELTA_TIME
	end

	local touchingParts = Projectile.GetTouchingParts(self.PrimaryPart)
	local hitEntities = Simulation.GetEntityIdsFromPartList(touchingParts)

	-- Hit the ground, so light the fuse
	if #hitEntities == 0 and #touchingParts > 0 and not self.Values.IsFuseActive then
		self.Values.IsFuseActive = true
		return
	end

	for entityId in hitEntities do
		local entity = Simulation.FromId(entityId)

		if entity.ClassName == "Character" then
			-- Don't immediately explode on the creator
			if
				entity.PlayerId
				and self.PlayerId == entity.PlayerId
				and workspace:GetServerTimeNow() - self.CreationTime < 0.15
			then
				continue
			end

			-- Blow up if our fuse isn't lit and we hit a character
			if not self.Values.IsFuseActive then
				self.Values.Fuse = 0
				print("oh shit we just hit some guy")
				break
			end
		elseif entity.ClassName == "Base" then
			warn("we hit the base!")
			self.Values.Fuse = 0
			break
		end
	end
end

local function postUpdate(self: Projectile): ()
	if self.Values.Fuse <= 0 then
		explode(self)
		Simulation.Remove(self)
	end
end

return function(self: Projectile): Projectile
	local definition = self.Definition :: BombDefinition
	self.Values.Fuse = definition.Fuse
	self.Values.IsFuseActive = false

	if IS_SERVER then
		self.OnUpdate:Connect(function()
			update(self)
		end)

		self.OnPostUpdate:Connect(function()
			postUpdate(self)
		end)
	end

	return self
end
