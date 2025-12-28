local engine = require("@engine")
local signal = require("@utils/signal")

local charm = require("@pkg/charm")

type Entity = engine.Entity
type PlayerId = engine.PlayerId
type WorldModel = engine.WorldModel
type Signal<T = any> = signal.Identity<T>

type Atom<T> = charm.Atom<T>

export type CustomPhysicalProperties = {
	density: number?,
	elasticity: number,
	elasticity_weight: number,
	friction: number,
	friction_weight: number,
}

export type ProjectileModelDefinition = {
	name: string,

	scale: number?,
	size: Vector3?,
}

export type ProjectileDefinition = {
	name: string,
	display_name: string,
	impl: string,

	models: {
		default: ProjectileModelDefinition,
		[string]: string | ProjectileModelDefinition,
	},

	custom_physical_properties: CustomPhysicalProperties?,

	collision_group: string?,
	fluid_forces: boolean?,
	gravity_scale: number?,

	mass: number?,
}

export type Identity = {
	name: string,
	cframe: CFrame,
	owned_by: Atom<PlayerId>,

	physical_properties: CustomPhysicalProperties?,

	model: WorldModel,

	--- Which entity originally created the projectile
	creator: Entity,

	--- Which entity we consider currently owns the projectile
	owner: Entity,

	touched: Signal<BasePart>,
	touched_connection: RBXScriptConnection,

	--- Signals to the client that the projectile is about to be destroyed, so it can hide the model
	--- instead of immediately deleting it. This way, effects such as trails or particles won't
	--- abruptly disappear but have time to fade out
	scheduled_for_cleanup: Atom<boolean>,
}

return nil
