local RunContext = require("@Shared/RunContext")
local Projectile = require("../Projectile")
local Simulation = require("@Core/Simulation/Simulation")
local Network = require("@Network/Network")
local DamageEvent = require("@Core/Game/DamageEvent")
local GameEventTracker = require("@Core/Game/GameEventTracker")
local Entity = require("@Core/Simulation/Entity")
local VisualDebug = require("@Utilities/VisualDebug")
local Globals = require("@Shared/Globals")
local EffectVariants = require("@Shared/Effects/EffectVariants")
local QueryParams = require("@Core/QueryParams")

local p = require("@Network/Protocol")

local Charm = require("@Packages/Charm")
local subscribe = Charm.subscribe

local effectEvent = Network.Event("Effect")

type Entity = Entity.Entity
type Projectile = Projectile.Projectile
type KnockbackProperties = DamageEvent.KnockbackProperties
type DamageProperties = DamageEvent.DamageProperties
type DamageEventParams = DamageEvent.DamageEventParams

export type ArrowDefinition = Projectile.ProjectileDefinition & {
	CanHeadshot: boolean?,

	PenetrationCount: number,

	KnockbackProperties: KnockbackProperties,
	DamageProperties: DamageProperties,
}

local Arrow = Entity.RegisterChildClass("Projectile", {
	ClassName = "Arrow",
})

local function setTrailEnabled(self: Projectile, state: boolean): ()
	local worldModel = self.WorldModel
	local trail = worldModel:FindFirstChild("Trail") :: Trail?

	if not trail then
		return
	end

	trail.Enabled = state
end

local function getHitPart(self: Projectile, worldModel: Model?): RaycastResult?
	if not worldModel then
		return nil
	end

	local stepForwardLength = self:GetSize().Z / 2

	local raycastParams = RaycastParams.new()
	raycastParams.FilterType = Enum.RaycastFilterType.Include
	raycastParams:AddToFilter(worldModel)

	-- 1) Raycast forwards with current velocity
	local raycastResult = workspace:Raycast(
		self.CFrame.Position - self.CFrame.LookVector * stepForwardLength,
		self:GetVelocity(),
		raycastParams
	)

	if raycastResult then
		return raycastResult
	end

	-- 2) Check distance to all limbs
	local testPosition = self.CFrame.Position + self:GetVelocityDirection() * stepForwardLength
	local closestDistance = math.huge
	local closest = nil

	for i, hitbox in worldModel:GetChildren() do
		if not hitbox:IsA("BasePart") then
			continue
		end

		local result = workspace:Raycast(testPosition, hitbox.Position - testPosition, raycastParams)
		if not result then
			continue
		end

		local currentDistance = result.Distance
		if currentDistance < closestDistance then
			closest = result
			closestDistance = currentDistance
		end
	end

	return closest
end

local function isHeadshot(target: Model?, hitPart: BasePart): boolean
	if not target then
		return false
	end

	local head = target:FindFirstChild("Head") :: BasePart?
	if not head then
		return false
	end

	return hitPart == head
end

local function playHitEffect(cFrame: CFrame)
	if RunContext.IsServer then
		effectEvent:FireAll({
			Name = "Explosion",
			EffectData = {
				CFrame = cFrame,
				Variant = EffectVariants.Explosion.Hit,
				Scale = 3,
			},
		})
	end
end

local function damage(self: Projectile, entity: Entity): ()
	local definition = self.Definition :: ArrowDefinition
	local position = self.CFrame.Position

	local damageParams = {
		Target = entity,
		Inflictor = self,
		Attacker = Simulation.FromId(self.OwnerId()),

		DamageOrigin = position,

		DamageProperties = definition.DamageProperties,
		KnockbackProperties = definition.KnockbackProperties,

		KillTypes = { self.Name },
	} :: DamageEventParams

	local hitResult = getHitPart(self, entity.WorldModel)
	if hitResult then
		if isHeadshot(entity.WorldModel, hitResult.Instance) then
			-- TODO: Critical damage
			damageParams.DamageProperties.BaseDamage *= 3

			if damageParams.KnockbackProperties then
				damageParams.KnockbackProperties.BaseValue *= 3
			end

			table.insert(damageParams.KillTypes, "Headshot")
		end

		playHitEffect(CFrame.new(hitResult.Position, hitResult.Position + hitResult.Normal))
	end

	-- Extra knockback to projectiles
	if entity.Classes.Projectile then
		if damageParams.KnockbackProperties then
			damageParams.KnockbackProperties.BaseValue *= 3
		end
	end

	local damageEvent = DamageEvent.new(damageParams)
	local damageResults = damageEvent:DealDamage()

	GameEventTracker.Damage(damageEvent)

	print("ARROW HIT", entity.ClassName, damageResults)
end

-- Don't immediately hit our creator
local function isInvalidCharacterTouch(self: Projectile, entity: Entity): boolean
	return entity.PlayerId ~= nil
		and self.PlayerId == entity.PlayerId
		and workspace:GetServerTimeNow() - self.CreationTime < 0.15
end

--[[
    Resolves the case in which we hug a wall and fire away from it, 
    and the arrow model initially registers a collision with the wall because it spawns intersecting it.
]]
local function checkGeometryTouch(self: Projectile, part: BasePart): boolean
	if workspace:GetServerTimeNow() - self.CreationTime > 0.05 then
		return false
	end

	local surfacePosition = part:GetClosestPointOnSurface(self.CFrame.Position)

	local directionToGeometry = (self.CFrame.Position - surfacePosition).Unit
	local lookVector = self.CFrame.LookVector

	return lookVector:Dot(directionToGeometry) > 0
end

local function touched(self: Projectile, part: BasePart): ()
	local entityId = Simulation.GetEntityIdFromPart(part)

	if not entityId then
		if checkGeometryTouch(self, part) then
			return
		end

		playHitEffect(CFrame.new(self.CFrame.Position + self:GetVelocityDirection() * self:GetSize().Z / 2))
		self.ScheduledForCleanup(true)
		return
	end

	local entity = Simulation.FromId(entityId)

	if entity.Classes.Character then
		if isInvalidCharacterTouch(self, entity) then
			return
		end
	end

	self.ScheduledForCleanup(true)
	damage(self, entity)
end

local function new(self: Projectile): Projectile
	if RunContext.IsServer then
		self.Touched:Connect(function(part: BasePart)
			touched(self, part)
		end)

		-- Make tha arrow point in the direction it's moving
		local alignOrientation = Instance.new("AlignOrientation")
		alignOrientation.Parent = self.WorldModel
		alignOrientation.Attachment0 = self:GetMainAttachment()
		alignOrientation.Responsiveness = 200
		alignOrientation.Mode = Enum.OrientationAlignmentMode.OneAttachment
		alignOrientation.Enabled = false

		self.OnUpdate:Connect(function()
			local velocity = self:GetVelocity()
			alignOrientation.Enabled = true
			alignOrientation.CFrame = CFrame.new(self.CFrame.Position, self.CFrame.Position + velocity.Unit)
		end)
	end

	if RunContext.IsClient then
		Entity.OnWorldModelActivated(self, function()
			setTrailEnabled(self, true)
		end)
	end

	subscribe(self.ScheduledForCleanup :: any, function(state: boolean, prev: boolean)
		if state == false then
			return
		end

		setTrailEnabled(self, false)

		if RunContext.IsServer then
			self.WorldModel:Destroy()
			task.delay(2, function()
				Simulation.Remove(self)
			end)
		end
	end)

	setmetatable(self, Arrow)
	return self
end

return {
	new = new,
}
