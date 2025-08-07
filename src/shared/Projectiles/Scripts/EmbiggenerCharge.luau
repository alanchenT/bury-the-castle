local RunContext = require("@Shared/RunContext")
local Projectile = require("../Projectile")
local Simulation = require("@Core/Simulation/Simulation")
local Network = require("@Network/Network")
local AreaOfEffect = require("@Core/AreaOfEffect")
local EffectVariants = require("@Shared/Effects/EffectVariants")
local DamageEvent = require("@Core/Game/DamageEvent")
local Globals = require("@Shared/Globals")

local effectEvent = Network.Event("Effect")

local BLAST_RADIUS = 10
local INDIRECT_SCALE_FACTOR = 1.25
local SCALE_FACTOR = 2

type Projectile = Projectile.Projectile
type ProjectileDefinition = Projectile.ProjectileDefinition

type ScalableProperties = {
	BlastRadius: number?,
	ExplosionDamageProperties: DamageEvent.DamageProperties?,
}

local function isValidEntity(entity: any): boolean
	if not entity.Classes.Projectile then
		return false
	end

	-- Can't embiggen balloons
	if entity.Classes.Balloon then
		return false
	end

	return true
end

local function embiggen(self: Projectile, entity: any, scaleFactor: number): ()
	local projectile = entity :: Projectile

	local values = projectile.Values
	if not values.ModelScale then
		values.ModelScale = projectile.WorldModel:GetScale()
	end

	effectEvent:FireAll({
		Name = "EntityWorldModelEffect",
		EffectData = {
			EntityId = entity.Id,
			Variant = EffectVariants.EntityWorldModelEffect.FusePrime,
			Scale = scaleFactor,
		},
	})

	values.ModelScale *= SCALE_FACTOR
	local definition = projectile.Definition :: ScalableProperties
	if definition.BlastRadius then
		definition.BlastRadius *= scaleFactor
	end

	local explosionDamageProperties = definition.ExplosionDamageProperties
	if explosionDamageProperties then
		explosionDamageProperties.BaseDamage *= scaleFactor

		local distanceModifiers = explosionDamageProperties.DistanceModifiers
		if distanceModifiers then
			for i, distanceModifier in distanceModifiers do
				distanceModifier.MinDistance *= scaleFactor
				distanceModifier.MaxDistance *= scaleFactor
			end
		end
	end

	Simulation.Remove(self)
end

local function explode(self: Projectile): ()
	local position = self.CFrame.Position

	effectEvent:FireAll({
		Name = "Explosion",
		EffectData = {
			CFrame = CFrame.new(position, position + self:GetVelocity().Unit),
			Scale = 4,
			Variant = EffectVariants.Explosion.PrimerExplosion,
		},
	})

	local overlapParams = OverlapParams.new()
	overlapParams:AddToFilter(self.WorldModel)
	overlapParams.FilterType = Enum.RaycastFilterType.Exclude

	AreaOfEffect.Sphere(
		position,
		BLAST_RADIUS,
		overlapParams,
		function(entity: any, distance: number, hitParts: { BasePart })
			if not isValidEntity(entity) then
				return
			end

			embiggen(self, entity, INDIRECT_SCALE_FACTOR)
		end
	)
end

local function touched(self: Projectile, part: BasePart): ()
	local entityId = Simulation.GetEntityIdFromPart(part)

	if not entityId then
		self.Values.LifetimeActive = true
		return
	end

	local entity = Simulation.FromId(entityId)

	if not isValidEntity(entity) then
		return
	end

	-- Team check

	embiggen(self, entity, SCALE_FACTOR)
end

local function update(self: Projectile): ()
	if self.Values.LifetimeActive then
		self.Values.Lifetime -= Globals.DELTA_TIME
	end

	if self.Values.Lifetime <= 0 then
		explode(self)
		Simulation.Remove(self)
	end
end

local function new(self: Projectile): Projectile
	self.Values.Lifetime = 5
	self.Values.LifetimeActive = false

	if RunContext.IsServer then
		self.OnUpdate:Connect(function()
			update(self)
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
