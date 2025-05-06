local RunService = game:GetService("RunService")

local IS_SERVER = RunService:IsServer()

local Projectile = require("../Projectile")
local Simulation = require("@Core/Simulation/Simulation")
local Network = require("@Network/Network")
local Globals = require("@Shared/Globals")
local DamageEvent = require("@Core/Game/DamageEvent")
local AreaOfEffect = require("@Core/AreaOfEffect")

local effectEvent = Network.Event("Effect")

type Projectile = Projectile.Projectile
type KnockbackProperties = DamageEvent.KnockbackProperties
type DamageProperties = DamageEvent.DamageProperties
type DamageEventParams = DamageEvent.DamageEventParams

export type BombDefinition = Projectile.ProjectileDefinition & {
	Fuse: number,
	BlastRadius: number,

	KnockbackProperties: KnockbackProperties,
	ExplosionDamageProperties: DamageProperties,
}

local DEFAULT_BLAST_RADIUS = 11
local DEFAULT_EXPLOSION_SCALE = 2.5

local function scaleExplosion(blastRadius: number): number
	return DEFAULT_EXPLOSION_SCALE + (blastRadius - DEFAULT_BLAST_RADIUS) / DEFAULT_EXPLOSION_SCALE
end

local function dealDamage(self: Projectile, entity: any, distance: number, hitParts: { BasePart }): ()
	local position = self.CFrame.Position
	local definition = self.Definition :: BombDefinition

	local damageParams = {
		Target = entity,
		Inflictor = self,
		Attacker = Simulation.FromId(self.OwnerId),

		Distance = distance,
		DamageOrigin = position,

		DamageProperties = definition.ExplosionDamageProperties,
		KnockbackProperties = definition.KnockbackProperties,
	} :: DamageEventParams

	local damageEvent = DamageEvent.new(damageParams)
	local damageResults = damageEvent:DealDamage()
	print(distance, damageResults)
end

local function explode(self: Projectile): ()
	local position = self.CFrame.Position
	local definition = self.Definition :: BombDefinition

	effectEvent:FireAll({
		Name = "Explosion",
		EffectData = {
			CFrame = CFrame.new(position, position + self:GetVelocity().Unit),
			Scale = scaleExplosion(definition.BlastRadius),
		},
	})

	local overlapParams = OverlapParams.new()
	overlapParams:AddToFilter(self.WorldModel)
	overlapParams.FilterType = Enum.RaycastFilterType.Exclude

	AreaOfEffect.Sphere(
		position,
		definition.BlastRadius,
		overlapParams,
		function(entity: any, distance: number, hitParts: { BasePart })
			dealDamage(self, entity, distance, hitParts)
		end
	)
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
			-- Don't immediately explode on our creator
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
