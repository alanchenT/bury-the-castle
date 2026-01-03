local engine = require("@engine")
local signal = require("@utils/signal")

local charm = require("@pkg/charm")

type Entity = engine.Entity
type EntityId = engine.EntityId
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

	inherits_from: string?,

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

export type Identity = engine.Entity & {
	name: string,
	definition: any,

	--- The value of workspace:GetServerTimeNow(), set on init
	creation_time: number,

	cframe: CFrame,

	physical_properties: CustomPhysicalProperties?,

	model: WorldModel,

	--- Which entity originally created the projectile
	creator: Entity,

	--- Which entity we consider currently owns the projectile
	owner: Atom<Entity?>,

	touched: Signal<BasePart>,
	touched_connection: RBXScriptConnection,

	--- Signals to the client that the projectile is about to be destroyed, so it can hide the model
	--- instead of immediately deleting it. This way, effects such as trails or particles on the projectilee's model won't
	--- abruptly disappear but have time to fade out
	scheduled_for_cleanup: Atom<boolean>,
}

return nil
