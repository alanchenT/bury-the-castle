return {
	Arrow = {
		Name = "Arrow",
		DisplayName = "Arrow",
		Module = "Arrow",

		WorldModel = {
			Name = "Arrow",
			Scale = 1,
		},

		CustomPhysicalProperties = {
			Density = 0.75,
			Elasticity = 0.2,
			ElasticityWeight = 1,
			Friction = 2,
			FrictionWeight = 95,
		},

		KnockbackProperties = {
			BaseValue = 400,

			DistanceModifiers = {
				{ Min = 0.75, Max = 1.35, MinDistance = 16, MaxDistance = 5 },
			},
		},

		DamageProperties = {
			BaseDamage = 120,
			DamageType = { BULLET = 1 },
		},
	},
}
