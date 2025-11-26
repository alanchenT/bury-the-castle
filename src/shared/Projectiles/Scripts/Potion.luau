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

local effectEvent = Network.Event("Effect")

type Entity = Entity.Entity
type Projectile = Projectile.Projectile
type KnockbackProperties = DamageEvent.KnockbackProperties
type DamageProperties = DamageEvent.DamageProperties
type DamageEventParams = DamageEvent.DamageEventParams

export type PotionFlaskType = "Cylinder" | "RoundBottom"

export type PotionDefinition = Projectile.ProjectileDefinition & {
	BounceCount: number?,
}

local Potion = Entity.RegisterChildClass("Projectile", {
	ClassName = "Potion",
})

local function touched(part: BasePart) end

local function new(self: Projectile): Projectile
	return self
end

return {
	new = new,
}
