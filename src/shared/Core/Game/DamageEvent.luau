local Types = require("@Types")
local Simulation = require("@Core/Simulation/Simulation")
local Base = require("./Base")
local Character = require("@Shared/Character/Character")
local Projectile = require("@Shared/Projectiles/Projectile")
local Network = require("@Network/Network")

local playerKnockbackEvent = Network.Event("PlayerKnockback")

type Entity = Types.Entity
type Base = Base.Base
type Character = Character.Character
type Projectile = Projectile.Projectile

export type DamageType = "BLAST" | "PHYSICAL" | "TRUE" | "BYPASS" | "FIRE" | "LIGHTNING" | "ELEMENTAL" | "MAGIC"

export type OriginType = "INFLICTOR" | "ATTACKER" | "DAMAGE_ORIGIN" | "TARGET"

export type DistanceModifierType = "LINEAR" | "COSINE"

export type DistanceModifier = {
	Type: DistanceModifierType?,
	Origin: OriginType?,

	Max: number?,
	Min: number?,
	MaxDistance: number,
	MinDistance: number,
}

export type DamageProperties = {
	BaseDamage: number,
	DamageType: { [DamageType]: number },
	DistanceModifiers: { DistanceModifier }?,
	KillTypes: { string }?,
}

export type KnockbackProperties = {
	BaseValue: number,
	MultiplyByMass: boolean?,
	DistanceModifiers: { DistanceModifier }?,
	SelfKnockbackMultiplier: number?,
}

export type DamageEventParams = {
	Target: any,
	Attacker: any?,
	Inflictor: any,
	Distance: number?,
	DamageOrigin: Vector3?,
	DamageProperties: DamageProperties,
	KnockbackProperties: KnockbackProperties?,

	KillTypes: { string },
	DeathEffectName: string?,
}

export type DamageEventResults = {
	FinalDamage: number,
	DamageDealt: number,
	KnockbackVector: Vector3,
	Killed: boolean,
}

export type DamageEventSummary = {
	TargetId: number,
	AttackerId: number?,
	Results: DamageEventResults,
}

local DAMAGE_ORIGIN_OFFSET = Vector3.new(0, -2, 0)

local function getMass(entity: any): number
	if entity.Classes.Projectile then
		local projectile = entity :: Projectile
		return projectile.PrimaryPart.AssemblyMass
	elseif entity.Classes.Character then
		local character = entity :: Character

		local worldModel = character.WorldModel
		if worldModel then
			local primaryPart = worldModel.PrimaryPart :: BasePart
			return primaryPart.AssemblyMass
		else
			return 1
		end
	end

	return 1
end

local function getHealth(entity: any): number
	if entity.Classes.Character then
		local character = entity :: Character
		return character.Values.Health()
	elseif entity.ClassName == "Base" then
		local base = entity :: Base
		return base.Health
	elseif entity.Classes.Projectile then
		local projectile = entity :: Projectile
		if projectile.Values.Health then
			return projectile.Values.Health
		end
	end

	return -1
end

local function dealDamage(entity: any, damage: number): ()
	if entity.Classes.Character then
		local character = entity :: Character

		-- This is dumb
		local health = character.Values.Health
		health(health() - damage)
	elseif entity.ClassName == "Base" then
		local base = entity :: Base
		base.Health -= damage
	elseif entity.Classes.Projectile then
		local projectile = entity :: Projectile
		-- Trigger some sorta event

		local values = projectile.Values
		if values.Health then
			local health = values.Health
			health -= damage
			projectile.Values.Health = health
		end
	end
end

local function getOrigin(entity: any): Vector3?
	if entity.Classes.Projectile then
		local projectile = entity :: Projectile
		return projectile.CFrame.Position
	elseif entity.Classes.Character then
		local character = entity :: Character

		local worldModel = character.WorldModel
		if worldModel then
			return worldModel:GetPivot().Position
		else
			return nil
		end
	elseif entity.ClassName == "Base" then
		local base = entity :: Base
		return base.WorldModel:GetPivot().Position
	end

	return nil
end

-- THIS IS AMAZING
local function getDamageOrigin(self: DamageEvent, type: OriginType?): Vector3
	local originType: OriginType = type or "DAMAGE_ORIGIN"

	if originType == "DAMAGE_ORIGIN" then
		if self.DamageOrigin then
			return self.DamageOrigin
		else
			originType = "INFLICTOR"
		end
	end

	if originType == "INFLICTOR" then
		if not self.Inflictor then
			originType = "ATTACKER"
		else
			local inflictorOrigin = getOrigin(self.Inflictor)
			if inflictorOrigin then
				return inflictorOrigin
			else
				originType = "ATTACKER"
			end
		end
	end

	if originType == "ATTACKER" then
		if self.Attacker then
			local attackerOrigin = getOrigin(self.Attacker)
			if attackerOrigin then
				return attackerOrigin
			else
				originType = "TARGET"
			end
		else
			originType = "TARGET"
		end
	end

	if originType == "TARGET" then
		return (getOrigin(self.Target) or Vector3.zero) + DAMAGE_ORIGIN_OFFSET
	end

	return Vector3.zero
end

local function getDistanceModifierCoefficient(distance: number, distanceModifier: DistanceModifier?): number
	if not distanceModifier then
		return 1
	end

	local modifierType: DistanceModifierType = distanceModifier.Type or "LINEAR"

	local max = distanceModifier.Max or 1
	local min = distanceModifier.Min or 1
	local distanceForMax = distanceModifier.MaxDistance
	local distanceForMin = distanceModifier.MinDistance

	if modifierType == "LINEAR" then
		local ratio = (distance - distanceForMin) / (distanceForMax - distanceForMin)
		return math.clamp(math.lerp(min, max, ratio), min, max)
	elseif modifierType == "COSINE" then -- Where did this come from? Uh, use Desmos, I guess
		local amplitude = (max - min) / 2
		local verticalShift = (max + min) / 2
		local b = math.pi / (distanceForMin - distanceForMax)

		return math.clamp(amplitude * math.cos(b * (distance - distanceForMax)) + verticalShift, min, max)
	end

	return 1
end

local function getKnockback(self: DamageEvent, knockbackProperties: KnockbackProperties): (number, Vector3)
	local targetOrigin = getOrigin(self.Target)
	if not targetOrigin then
		return 0, Vector3.zero
	end

	local damageOrigin = getDamageOrigin(self)

	local knockbackMagnitude = knockbackProperties.BaseValue

	if knockbackProperties.MultiplyByMass then
		knockbackMagnitude *= getMass(self.Target)
	end

	if self.Target == self.Attacker then
		if knockbackProperties.SelfKnockbackMultiplier then
			knockbackMagnitude *= knockbackProperties.SelfKnockbackMultiplier
		end

		damageOrigin += DAMAGE_ORIGIN_OFFSET -- Lower damage origin Y slightly so it's easier to gain height
	end

	local knockbackDirection = targetOrigin - damageOrigin

	-- Don't want NaN
	if knockbackDirection.Magnitude < 1e-4 then
		knockbackDirection = Vector3.zero
	else
		knockbackDirection = knockbackDirection.Unit
	end

	return knockbackMagnitude, knockbackDirection
end

local function applyKnockback(entity: any, knockback: Vector3): ()
	if entity.Classes.Projectile then
		local projectile = entity :: Projectile
		projectile:ApplyImpulse(knockback.Unit, knockback.Magnitude)
	elseif entity.Classes.Character then
		local character = entity :: Character

		local worldModel = character.WorldModel
		if not worldModel then
			return
		end

		knockback *= 0.1 -- TODO: Characters take too much knockback

		if character.PlayerRecord.Player then -- Tell the client to knock itself back
			playerKnockbackEvent:Fire({
				Velocity = knockback,
			}, Simulation.GetPlayer(character.PlayerId))
		else
			character:ApplyImpulse(knockback)
		end
	end
end

local function applyDistanceModifiers(
	self: DamageEvent,
	baseValue: number,
	distanceModifierList: { DistanceModifier }?
): number
	local distanceCoefficient = 1
	local targetOrigin = getOrigin(self.Target)

	if distanceModifierList and targetOrigin then
		for i, distanceModifier in distanceModifierList do
			local distance = self.Distance :: number

			if not distance or (distanceModifier.Origin and distanceModifier.Origin ~= "DAMAGE_ORIGIN") then
				distance = (targetOrigin - getDamageOrigin(self, distanceModifier.Origin)).Magnitude
			end

			distanceCoefficient *= getDistanceModifierCoefficient(distance, distanceModifier)
		end
	end

	return baseValue * distanceCoefficient
end

local DamageEvent = {}
DamageEvent.__index = DamageEvent

type Fields = {
	Target: any,
	Attacker: any?,
	Inflictor: any,
	Distance: number?,
	DamageOrigin: Vector3?,
	DamageProperties: DamageProperties,
	KnockbackProperties: KnockbackProperties?,

	Results: DamageEventResults?,
	KillTypes: { string },

	DeathEffectName: string?,
}

export type DamageEvent = setmetatable<Fields, { __index: typeof(DamageEvent) }>

function DamageEvent.ShouldDamage(self: DamageEvent): boolean
	if not self.Attacker then
		return true
	end

	-- Self-damage
	if self.Attacker == self.Target then
		return true
	end

	local attackerTeam = self.Attacker.Team
	local targetTeam = self.Target.Team

	-- No friendly fire
	if
		self.Target.ClassName == "Character"
		and self.Attacker.ClassName == "Character"
		and attackerTeam == targetTeam
		and attackerTeam ~= "UNASSIGNED"
	then
		return false
	end

	return true
end

function DamageEvent.ShouldNetwork(self: DamageEvent): Player?
	local results = self.Results
	if not results then
		return nil
	end

	if
		results.DamageDealt > 0 -- Did we actually do damage?
		and self.Attacker -- Was there an attacker?
		and self.Target ~= self.Attacker -- Was this self-damage?
		and self.Attacker.PlayerId -- Is the attacker a player-owned entity?
		and self.Attacker.WorldModel
	then
		local recipient = Simulation.GetPlayer(self.Attacker.PlayerId :: number)
		if recipient then
			return recipient
		end
	end

	return nil
end

function DamageEvent.GetEventSummary(self: DamageEvent): DamageEventSummary
	return {
		TargetId = self.Target.Id,
		AttackerId = if self.Attacker then self.Attacker.Id else nil,
		Result = self.Results,
	} :: DamageEventSummary
end

function DamageEvent.DealDamage(self: DamageEvent): DamageEventResults?
	local shouldDamage = self:ShouldDamage()
	if not shouldDamage then
		return nil
	end

	local targetHealth = getHealth(self.Target)

	local damage = 0
	local damageDealt = 0

	-- Only do this if we've actually hit something with health
	if targetHealth > 0 then
		damage = self.DamageProperties.BaseDamage
		damageDealt = damage

		damage = applyDistanceModifiers(self, damage, self.DamageProperties.DistanceModifiers)

		-- TODO: DAMAGE RESISTANCES AND VULNERABILITIES

		damageDealt = math.ceil(math.clamp(damage, 0, targetHealth))
		dealDamage(self.Target, damageDealt)
	end

	-- Knockback
	local knockbackProperties = self.KnockbackProperties
		or { BaseValue = self.DamageProperties.BaseDamage } :: KnockbackProperties

	local knockbackMagnitude, direction = getKnockback(self, knockbackProperties)
	knockbackMagnitude = applyDistanceModifiers(self, knockbackMagnitude, knockbackProperties.DistanceModifiers)

	local knockbackVector = direction * knockbackMagnitude
	applyKnockback(self.Target, knockbackVector)

	local damageResults = {
		FinalDamage = damage,
		DamageDealt = damageDealt,
		KnockbackVector = knockbackVector,
		Killed = targetHealth > 0 and getHealth(self.Target) <= 0,
	}
	self.Results = damageResults

	return damageResults
end

--[[
    Pass in KnockbackProperties = {BaseValue = 0} to have the damage inflict 0 knockback
]]
local function new(params: DamageEventParams): DamageEvent
	local self = {
		Target = params.Target,
		Attacker = params.Attacker,
		Inflictor = params.Inflictor,
		Distance = params.Distance,
		DamageOrigin = params.DamageOrigin,
		DamageProperties = params.DamageProperties,
		KnockbackProperties = params.KnockbackProperties,
		DeathEffectName = params.DeathEffectName,
		KillTypes = {},
	} :: Fields
	setmetatable(self, DamageEvent)

	local killTypes = params.DamageProperties.KillTypes
	if killTypes then
		table.move(killTypes, 1, #killTypes, #self.KillTypes + 1, self.KillTypes)
	end

	local customKillTypes = params.KillTypes
	if customKillTypes then
		table.move(customKillTypes, 1, #customKillTypes, #self.KillTypes + 1, self.KillTypes)
	end

	return self
end

return {
	new = new,
}
