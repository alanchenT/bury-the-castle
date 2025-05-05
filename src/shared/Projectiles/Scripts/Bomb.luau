local RunService = game:GetService("RunService")

local IS_SERVER = RunService:IsServer()

local Projectile = require("../Projectile")
local Simulation = require("@Core/Simulation/Simulation")
local Network = require("@Network/Network")
local Globals = require("@Shared/Globals")
local DamageEvent = require("@Core/Game/DamageEvent")

local VisualDebug = require("@Utilities/VisualDebug")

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

local function isPointInPart(point: Vector3, part: BasePart)
	local p = part.CFrame:PointToObjectSpace(point)
	local s = part.Size / 2
	return (p.X >= -s.X and p.X <= s.X) and (p.Y >= -s.Y and p.Y <= s.Y) and (p.Z >= -s.Z and p.Z <= s.Z)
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

	local results = workspace:GetPartBoundsInRadius(position, definition.BlastRadius, overlapParams)

	-- VisualDebug.Sphere(position, definition.BlastRadius)

	local raycastParams = RaycastParams.new()
	raycastParams.FilterType = Enum.RaycastFilterType.Exclude

	local hitEntities = {}
	for i, hitPart in results do
		local entityId = Simulation.GetEntityIdFromPart(hitPart)

		if not entityId then
			continue
		end

		if hitEntities[entityId] then
			continue
		end

		hitEntities[entityId] = true
		local entity = Simulation.FromId(entityId)

		local distanceToEntity: number? = nil
		if isPointInPart(position, hitPart) then
			distanceToEntity = 0
		elseif entity.WorldModel then
			local direction = (entity.WorldModel:GetPivot().Position - position).Unit
			local raycastResult = workspace:Raycast(position, direction * definition.BlastRadius, raycastParams)

			if not raycastResult then -- It's not actually there?
				continue
			else
				-- Not an entity / wrong entity
				if Simulation.GetEntityIdFromPart(raycastResult.Instance :: BasePart) ~= entityId then
					continue
				end

				-- Use this as the distance for damage calculations instead
				distanceToEntity = raycastResult.Distance
			end
		end

		local damageParams = {
			Target = entity,
			Inflictor = self,
			Attacker = Simulation.FromId(self.OwnerId),

			Distance = distanceToEntity,
			DamageOrigin = position,

			DamageProperties = definition.ExplosionDamageProperties,
			KnockbackProperties = definition.KnockbackProperties,
		} :: DamageEventParams

		local damageEvent = DamageEvent.new(damageParams)
		local damageResults = damageEvent:DealDamage()
		print(distanceToEntity, damageResults)

		-- if entity.ClassName == "Projectile" then
		-- 	local projectile = entity :: Projectile
		-- elseif entity.ClassName == "Character" then
		-- end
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
