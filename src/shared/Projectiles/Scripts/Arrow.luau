local RunContext = require("@Shared/RunContext")
local Projectile = require("../Projectile")
local Simulation = require("@Core/Simulation/Simulation")
local Network = require("@Network/Network")
local DamageEvent = require("@Core/Game/DamageEvent")
local GameEventTracker = require("@Core/Game/GameEventTracker")
local AreaOfEffect = require("@Core/AreaOfEffect")
local Entity = require("@Core/Simulation/Entity")
local VisualDebug = require("@Utilities/VisualDebug")

local p = require("@Network/Protocol")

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

local protocol = p.build(p.table({
	Values = p.table({
		ScheduledForCleanup = p.boolean,
	}),
}))

local Arrow = Entity.RegisterChildClass("Projectile", {
	ClassName = "Arrow",
	Protocol = protocol,
})

local function isHeadshot(self: Projectile, worldModel: Model?): boolean
	if not worldModel then
		return false
	end

	local head = worldModel:FindFirstChild("Head") :: BasePart?
	if not head then
		return false
	end

	local position = self.CFrame.Position

	VisualDebug.CFrame(CFrame.new(position))

	local closestDistance = math.huge
	local closest = head

	for i, hitbox in worldModel:GetChildren() do
		if not hitbox:IsA("BasePart") then
			continue
		end

		local currentDistance = (hitbox.Position - position).Magnitude
		if currentDistance < closestDistance then
			closest = hitbox
			closestDistance = currentDistance
		end
	end

	return closest == head
end

local function damage(self: Projectile, entity: Entity): ()
	local definition = self.Definition :: ArrowDefinition
	local position = self.CFrame.Position

	local damageParams = {
		Target = entity,
		Inflictor = self,
		Attacker = Simulation.FromId(self.OwnerId),

		DamageOrigin = position,

		DamageProperties = definition.DamageProperties,
		KnockbackProperties = definition.KnockbackProperties,

		KillTypes = { self.Name },
	} :: DamageEventParams

	if isHeadshot(self, entity.WorldModel) then
		damageParams.DamageProperties.BaseDamage *= 3

		if damageParams.KnockbackProperties then
			damageParams.KnockbackProperties.BaseValue *= 3
		end

		warn("HEADHSOT")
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
		and workspace:GetServerTimeNow() - self.CreationTime < 0.25
end

local function touched(self: Projectile, part: BasePart): ()
	local entityId = Simulation.GetEntityIdFromPart(part)
	if not entityId then
		return
	end

	local entity = Simulation.FromId(entityId)

	if entity.Classes.Character then
		if isInvalidCharacterTouch(self, entity) then
			return
		end
	end

	damage(self, entity)

	if not self.Values.ScheduledForCleanup then
		self.Values.ScheduledForCleanup = true
		self:Anchor(true)
		self:SetInteractive(false)

		task.delay(3, function()
			self:Destroy()
		end)
	end
end

local function new(self: Projectile): Projectile
	self.Values.ScheduledForCleanup = false

	if RunContext.IsServer then
		self.Touched:Connect(function(part: BasePart)
			touched(self, part)
		end)
	end

	self.ClientUpdate = function(self: Projectile)
		Projectile.ClientUpdate(self)

		if self.Values.ScheduledForCleanup then
			self:Anchor(true)
			self:SetInteractive(false)
		end
	end

	setmetatable(self, Arrow)
	return self
end

return {
	new = new,
}
