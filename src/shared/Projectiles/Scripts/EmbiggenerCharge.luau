local RunService = game:GetService("RunService")

local IS_SERVER = RunService:IsServer()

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
			if entity.Classes.Projectile then
				embiggen(self, entity, INDIRECT_SCALE_FACTOR)
			end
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

	if not entity.Classes.Projectile then
		return
	end

	-- Don't do balloons
	if entity.Classes.Balloon then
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

	if IS_SERVER then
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
