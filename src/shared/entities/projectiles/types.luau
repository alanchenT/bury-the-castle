export type CustomPhysicalProperties = {
	density: number?,
	elasticity: number,
	elasticity_weight: number,
	friction: number,
	friction_weight: number,
}

export type ProjectileModelDefinition = {
	--- The default model used
	name: string,

	--- Alternative models
	skin_names: { [string]: string }?,

	scale: number?,
	size: Vector3?,
	mass: number?,
}

export type ProjectileDefinition = {
	name: string,
	display_name: string,
	impl: string,

	model: ProjectileModelDefinition,
	custom_physical_properties: CustomPhysicalProperties?,

	collision_group: string?,
	fluid_forces: boolean?,
	gravity_scale: number?,
}

return nil
