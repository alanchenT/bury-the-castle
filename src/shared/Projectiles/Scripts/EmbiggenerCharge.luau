local RunService = game:GetService("RunService")

local IS_SERVER = RunService:IsServer()

local Projectile = require("../Projectile")
local Simulation = require("@Core/Simulation/Simulation")
local Network = require("@Network/Network")
local AreaOfEffect = require("@Core/AreaOfEffect")
local EffectVariants = require("@Shared/Effects/EffectVariants")
local DamageEvent = require("@Core/Game/DamageEvent")

local effectEvent = Network.Event("Effect")

local BLAST_RADIUS = 20
local SCALE_FACTOR = 2

type Projectile = Projectile.Projectile
type ProjectileDefinition = Projectile.ProjectileDefinition

type ScalableProperties = {
	BlastRadius: number?,
	ExplosionDamageProperties: DamageEvent.DamageProperties?,
}

local function embiggen(self: Projectile, entity: any): ()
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
			Scale = SCALE_FACTOR,
		},
	})

	values.ModelScale *= SCALE_FACTOR
	local definition = projectile.Definition :: ScalableProperties
	if definition.BlastRadius then
		definition.BlastRadius *= SCALE_FACTOR
	end

	local explosionDamageProperties = definition.ExplosionDamageProperties
	if explosionDamageProperties then
		explosionDamageProperties.BaseDamage *= SCALE_FACTOR

		local distanceModifiers = explosionDamageProperties.DistanceModifiers
		if distanceModifiers then
			for i, distanceModifier in distanceModifiers do
				distanceModifier.MinDistance *= SCALE_FACTOR
				distanceModifier.MaxDistance *= SCALE_FACTOR
			end
		end
	end

	-- local total = values.ModelScale * (SCALE_FACTOR - 1)
	-- local increment = 0.025 * total
	-- local current = 0

	-- local disconnect: () -> ()
	-- disconnect = projectile.OnUpdate:Connect(function()
	-- 	-- The projectile got destroyed
	-- 	if not projectile.PrimaryPart or not projectile.WorldModel.Parent then
	-- 		disconnect()
	-- 		return
	-- 	end

	-- 	-- Done growing
	-- 	if current >= total then
	-- 		disconnect()
	-- 		return
	-- 	end

	-- 	current += increment
	-- 	values.ModelScale += increment
	-- end)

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
			embiggen(self, entity, distance, hitParts)
		end
	)
end

local function touched(self: Projectile, part: BasePart): ()
	local entityId = Simulation.GetEntityIdFromPart(part)

	if not entityId then
		return
	end

	local entity = Simulation.FromId(entityId)

	if not entity.Classes.Projectile then
		return
	end

	-- Team check

	embiggen(self, entity)
end

local function new(self: Projectile): Projectile
	if IS_SERVER then
		self.Touched:Connect(function(part: BasePart)
			touched(self, part)
		end)
	end

	return self
end

return {
	new = new,
}
