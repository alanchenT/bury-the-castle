return {
	Arrow = {
		Name = "Arrow",
		DisplayName = "Arrow",
		Module = "Arrow",

		WorldModel = {
			Name = "Arrow",
			Scale = 2.5,
		},

		CustomPhysicalProperties = {
			Density = 0.75,
			Elasticity = 0.2,
			ElasticityWeight = 1,
			Friction = 2,
			FrictionWeight = 95,
		},

		KnockbackProperties = {
			BaseValue = 600,
		},

		DamageProperties = {
			BaseDamage = 120,
			DamageType = { BULLET = 1 },
		},
	},
}
