local RunContext = require("@Shared/RunContext")
local Projectile = require("../Projectile")
local Simulation = require("@Core/Simulation/Simulation")
local DamageEvent = require("@Core/Game/DamageEvent")
local Bomb = require("./Bomb")
local FragBombExplosion = require("@Shared/Entities/FragBombExplosion")
local ReplicateLocalEntity = require("@Core/ReplicateLocalEntity")

type Projectile = Projectile.Projectile
type DamageProperties = DamageEvent.DamageProperties

export type FragBombDefinition = Bomb.BombDefinition & {
	Frags: FragBombExplosion.FragBombExplosionDefinition,
}

local function spawnFrags(self: Projectile): ()
	local definition = self.Definition :: FragBombDefinition

	local position = self.CFrame.Position

	local targetPosition = (self.Values.TargetPosition :: Vector3?) or position + self:GetVelocity()
	local spawnPosition = position - targetPosition.Unit -- Spawn them 1 stud back

	local explosion = FragBombExplosion.new({
		Definition = definition.Frags,
		Spawner = self,
		CFrame = CFrame.new(spawnPosition, targetPosition),
	})
	Simulation.Insert(explosion)

	ReplicateLocalEntity.SendAll(explosion)
end

local function getTargetPosition(self: Projectile, hitPart: BasePart): Vector3
	return hitPart:GetClosestPointOnSurface(self.CFrame.Position)
end

-- TODO: I repeated myself a lot
local function touched(self: Projectile, part: BasePart): ()
	local entityId = Simulation.GetEntityIdFromPart(part)

	if not entityId then
		return
	end

	local entity = Simulation.FromId(entityId)

	if entity.Classes.Character then
		if Bomb.IsInvalidCharacterTouch(self, entity) then
			return
		end

		if not self.Values.IsFuseActive then
			self.Values.TargetPosition = getTargetPosition(self, part)
			return
		end
	elseif entity.ClassName == "Base" then
		self.Values.TargetPosition = getTargetPosition(self, part)
		return
	end
end

local function postUpdate(self: Projectile): ()
	if self.Values.Fuse == 0 then
		spawnFrags(self)
	end
end

local function new(self: Projectile): Projectile
	Bomb.new(self)

	self.Values.TargetPosition = nil

	if RunContext.IsServer then
		self.OnPostUpdate:Connect(function()
			postUpdate(self)
		end)

		self.Touched:Connect(function(part: BasePart)
			touched(self, part)
		end)
	end

	return self
end

return {
	new = new,
}
