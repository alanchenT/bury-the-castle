local RunService = game:GetService("RunService")

local IS_SERVER = RunService:IsServer()

local Projectile = require("../Projectile")
local Simulation = require("@Core/Simulation/Simulation")
local Network = require("@Network/Network")
local Globals = require("@Shared/Globals")
local DamageEvent = require("@Core/Game/DamageEvent")
local AreaOfEffect = require("@Core/AreaOfEffect")
local Entity = require("@Core/Simulation/Entity")

local p = require("@Network/Protocol")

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

	ExplosionEffectVariant: number?,
}

local DEFAULT_BLAST_RADIUS = 11
local DEFAULT_EXPLOSION_SCALE = 2.5

local protocol = p.build(p.table({
	Values = p.table({
		Fuse = p.f16,
		IsFuseActive = p.boolean,
	}),
}))

local Bomb = Entity.RegisterChildClass("Projectile", {
	ClassName = "Bomb",
	Protocol = protocol,
})

local function scaleExplosion(blastRadius: number): number
	return DEFAULT_EXPLOSION_SCALE + (blastRadius - DEFAULT_BLAST_RADIUS) / DEFAULT_EXPLOSION_SCALE
end

local function damageBase(self: Projectile, base: any, distance: number): ()
	local position = self.CFrame.Position
	local definition = self.Definition :: BombDefinition

	local damageParams = {
		Target = base,
		Inflictor = self,
		Attacker = Simulation.FromId(self.OwnerId),

		Distance = distance,
		DamageOrigin = position,

		DamageProperties = definition.ExplosionDamageProperties,
		KnockbackProperties = { BaseValue = 0 },
	} :: DamageEventParams

	local damageEvent = DamageEvent.new(damageParams)
	local damageResults = damageEvent:DealDamage()
	warn("hit base", damageResults)
end

local function dealDamage(self: Projectile, entity: any, distance: number, hitParts: { BasePart }): ()
	-- We can't see them
	if distance == math.huge then
		return
	end

	if entity.ClassName == "Base" then
		damageBase(self, entity, distance)
		return
	end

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
	print(distance, entity.ClassName, damageResults)
end

local function explode(self: Projectile): ()
	local position = self.CFrame.Position
	local definition = self.Definition :: BombDefinition

	effectEvent:FireAll({
		Name = "Explosion",
		EffectData = {
			CFrame = CFrame.new(position, position + self:GetVelocity().Unit),
			Scale = scaleExplosion(definition.BlastRadius),
			Variant = definition.ExplosionEffectVariant,
		},
	})

	local overlapParams = OverlapParams.new()
	overlapParams:AddToFilter(self.WorldModel)
	overlapParams.FilterType = Enum.RaycastFilterType.Exclude

	local entitiesHit = AreaOfEffect.Sphere(position, definition.BlastRadius, overlapParams, nil, true)

	local hitBase = false

	for entityId, distance in entitiesHit do
		if distance == math.huge then
			continue
		end

		local entity = Simulation.FromId(entityId)
		if entity.ClassName == "Base" then
			hitBase = true
			break
		end
	end

	-- No knockback explosions if we hit the base
	for entityId, distance in entitiesHit do
		if distance == math.huge then
			continue
		end

		local entity = Simulation.FromId(entityId)

		local damageParams = {
			Target = entity,
			Inflictor = self,
			Attacker = Simulation.FromId(self.OwnerId),

			Distance = distance,
			DamageOrigin = position,

			DamageProperties = definition.ExplosionDamageProperties,
			KnockbackProperties = if hitBase then { BaseValue = 0 } else definition.KnockbackProperties,
		} :: DamageEventParams

		local damageEvent = DamageEvent.new(damageParams)
		local damageResults = damageEvent:DealDamage()

		print(distance, entity.ClassName, damageResults)
	end
end

local function touched(self: Projectile, part: BasePart): ()
	local entityId = Simulation.GetEntityIdFromPart(part)

	-- Hit the ground, so light the fuse
	if not entityId then
		if not self.Values.IsFuseActive then
			self.Values.IsFuseActive = true
		end
		return
	end

	local entity = Simulation.FromId(entityId)

	if entity.ClassName == "Character" then
		-- Don't immediately explode on our creator
		if
			entity.PlayerId
			and self.PlayerId == entity.PlayerId
			and workspace:GetServerTimeNow() - self.CreationTime < 0.15
		then
			return
		end

		-- Blow up if our fuse isn't lit and we hit a character
		if not self.Values.IsFuseActive then
			self.Values.Fuse = 0
			print("oh shit we just hit some guy")
			return
		end
	elseif entity.ClassName == "Base" then
		warn("we hit the base!")
		self.Values.Fuse = 0
		return
	end
end

local function update(self: Projectile): ()
	if self.Values.IsFuseActive and self.Values.Fuse > 0 then
		self.Values.Fuse -= Globals.DELTA_TIME

		if self.Values.Fuse < 0 then
			self.Values.Fuse = 0
		end
	end
end

local function postUpdate(self: Projectile): ()
	if self.Values.Fuse == 0 then
		explode(self)
		Simulation.Remove(self)
	end
end

local function new(self: Projectile): Projectile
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

		self.Touched:Connect(function(part: BasePart)
			touched(self, part)
		end)
	end

	setmetatable(self, Bomb)
	return self
end

return {
	new = new,
	ScaleExplosion = scaleExplosion,
	Explode = explode,
}
