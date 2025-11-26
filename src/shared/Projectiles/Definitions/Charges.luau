local EffectVariants = require("@Shared/Effects/EffectVariants")

local Charges = {
	BoosterCharge = {
		Name = "BoosterCharge",
		DisplayName = "Booster Charge",
		Module = "Bomb",

		WorldModel = {
			Name = "BoosterCharge",
			Scale = 2.5,
		},

		CustomPhysicalProperties = {
			Density = 0.2,
			Elasticity = 0.2,
			ElasticityWeight = 1,
			Friction = 2,
			FrictionWeight = 95,
		},

		GravityScale = 0.85,

		Fuse = 0.01,

		KnockbackProperties = {
			BaseValue = 1800,

			DistanceModifiers = {
				{ Min = 0.9, Max = 1.2, MinDistance = 20, MaxDistance = 14 },
			},
		},

		ExplosionDamageProperties = {
			BaseDamage = 0,
			DamageType = { BLAST = 1 },
		},

		BlastRadius = 20,

		ExplosionEffectVariant = EffectVariants.Explosion.Electro,
	},

	PrimerCharge = {
		Name = "PrimerCharge",
		DisplayName = "Primer Charge",
		Module = "PrimerCharge",

		WorldModel = {
			Name = "PrimerCharge",
			Scale = 2.5,
		},

		CustomPhysicalProperties = {
			Density = 0.2,
			Elasticity = 0.2,
			ElasticityWeight = 1,
			Friction = 2,
			FrictionWeight = 95,
		},

		GravityScale = 0.85,

		BlastRadius = 20,
		Settings = {
			5,
			0.7,
			0.2,
		},
	},

	Balloon = {
		Name = "Balloon",
		DisplayName = "Balloon",
		Module = "Balloon",

		WorldModel = {
			Name = "Balloon",
			Scale = 2.5,
		},

		CustomPhysicalProperties = {
			Density = 0.01,
			Elasticity = 0.2,
			ElasticityWeight = 1,
			Friction = 1,
			FrictionWeight = 95,
		},

		GravityScale = 0.5,

		MaxHealth = 200,
		Length = 10,
	},

	EmbiggenerCharge = {
		Name = "EmbiggenerCharge",
		DisplayName = "Embiggener Charge",
		Module = "EmbiggenerCharge",

		WorldModel = {
			Name = "EmbiggenerCharge",
			Scale = 2,
		},

		CustomPhysicalProperties = {
			Density = 0.2,
			Elasticity = 0.2,
			ElasticityWeight = 1,
			Friction = 1,
			FrictionWeight = 95,
		},

		GravityScale = 0.85,
	},
}

return Charges
