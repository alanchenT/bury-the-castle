local Types = require("@Types")
local Base = require("./Base")
local Character = require("@Shared/Character/Character")

type Entity = Types.Entity
type Base = Base.Base
type Character = Character.Character

export type DamageType = "BLAST" | "PHYSICAL"

export type DamageProperties = {
	BaseDamage: number,
	DamageType: { [DamageType]: number },
	DistanceModifier: {
		Max: number,
		Min: number,
		MaxDistance: number,
		MinDistance: number,
	}?,
}

export type DamageEventParams = {
	Target: any,
	Attacker: any?,
	Inflictor: any,
	DamageOrigin: Vector3?,
	DamageProperties: DamageProperties,
}

export type DamageEventResults = {
	FinalDamage: number,
	DamageDealt: number,
}

local function getHealth(entity: any): number
	if entity.ClassName == "Character" then
		local character = entity :: Character
		return character.Values.Health
	elseif entity.ClassName == "Base" then
		local base = entity :: Base
		return base.Health
	end

	return -1
end

local function getOrigin(entity: any): Vector3?
	if entity.ClassName == "Bomb" then
	elseif entity.ClassName == "Character" then
		local character = entity :: Character

		local worldModel = character.WorldModel
		if worldModel then
			return worldModel:GetPivot().Position
		else
			return nil
		end
	end

	return nil
end

local function getDamageOrigin(self: DamageEvent) end

local DamageEvent = {}
DamageEvent.__index = DamageEvent

type Fields = {
	Target: any,
	Attacker: any?,
	Inflictor: any,
	DamageOrigin: Vector3?,
	DamageProperties: DamageProperties,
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

	-- No friendly fire
	if self.Attacker.Team == self.Target.Team then
		return false
	end

	return true
end

function DamageEvent.DealDamage(self: DamageEvent): DamageEventResults?
	local shouldDamage = self:ShouldDamage()
	if not shouldDamage then
		return nil
	end

	return {
		FinalDamage = 100,
		DamageDealt = 100,
	}
end

local function new(params: DamageEventParams)
	local self = {
		Target = params.Target,
		Attacker = params.Attacker,
		Inflictor = params.Inflictor,
		DamageOrigin = params.DamageOrigin,
	}
	setmetatable(self, DamageEvent)

	return self
end

return {
	new = new,
}
