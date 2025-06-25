local Bombs = {
	Bomb = {
		Name = "Bomb",
		DisplayName = "Bomb",
		Module = "Bomb",

		WorldModel = {
			Name = "Bomb",
			Scale = 2.5,
		},

		CustomPhysicalProperties = {
			Density = 1,
			Elasticity = 0.2,
			ElasticityWeight = 1,
			Friction = 2,
			FrictionWeight = 95,
		},

		GravityScale = 0.5,

		Fuse = 20,

		KnockbackProperties = {
			BaseValue = 400,

			DistanceModifiers = {
				{ Min = 0.75, Max = 1.35, MinDistance = 12, MaxDistance = 5 },
			},
		},

		ExplosionDamageProperties = {
			BaseDamage = 100,
			DamageType = { BLAST = 1 },

			DistanceModifiers = {
				{ Origin = "ATTACKER", Min = 0.5, Max = 1.35, MinDistance = 240, MaxDistance = 30 },
				{ Min = 0.5, Max = 1.35, MinDistance = 12, MaxDistance = 5 },
			},
		},

		BlastRadius = 15,
	},

	SquareBomb = {
		Name = "SquareBomb",
		DisplayName = "Square Bomb",
		Module = "Bomb",

		WorldModel = {
			Name = "SquareBomb",
			Scale = 2.5,
		},

		CustomPhysicalProperties = {
			Density = 1,
			Elasticity = 0.2,
			ElasticityWeight = 1,
			Friction = 2,
			FrictionWeight = 95,
		},

		GravityScale = 0.5,

		Fuse = 20,

		KnockbackProperties = {
			BaseValue = 400,

			DistanceModifiers = {
				{ Min = 0.75, Max = 1.35, MinDistance = 12, MaxDistance = 5 },
			},
		},

		ExplosionDamageProperties = {
			BaseDamage = 100,
			DamageType = { BLAST = 1 },

			DistanceModifiers = {
				{ Origin = "ATTACKER", Min = 0.5, Max = 1.35, MinDistance = 240, MaxDistance = 30 },
				{ Min = 0.5, Max = 1.35, MinDistance = 12, MaxDistance = 5 },
			},
		},

		BlastRadius = 15,
	},

	MiniBomb = {
		Name = "MiniBomb",
		DisplayName = "Mini Bomb",
		Module = "Bomb",

		WorldModel = {
			Name = "MiniBomb",
			Scale = 1.75,
		},

		CustomPhysicalProperties = {
			Density = 1,
			Elasticity = 0.2,
			ElasticityWeight = 1,
			Friction = 1,
			FrictionWeight = 40,
		},

		GravityScale = 0.5,

		Fuse = 15,

		KnockbackProperties = {
			BaseValue = 150,

			DistanceModifiers = {
				{ Min = 0.75, Max = 1.35, MinDistance = 12, MaxDistance = 5 },
			},
		},

		ExplosionDamageProperties = {
			BaseDamage = 50,
			DamageType = { BLAST = 1 },

			DistanceModifiers = {
				{ Origin = "ATTACKER", Min = 0.5, Max = 1.35, MinDistance = 240, MaxDistance = 30 },
				{ Min = 0.5, Max = 1.35, MinDistance = 12, MaxDistance = 5 },
			},
		},

		BlastRadius = 15,
	},

	BouncyBomb = {
		Name = "BouncyBomb",
		DisplayName = "Bouncy Bomb",
		Module = "Bomb",

		WorldModel = {
			Name = "BouncyBomb",
			Scale = 2.5,
		},

		CustomPhysicalProperties = {
			Density = 0.5,
			Elasticity = 0.8,
			ElasticityWeight = 100,
			Friction = 0.03,
			FrictionWeight = 1,
		},

		GravityScale = 0.5,

		Fuse = 20,

		KnockbackProperties = {
			BaseValue = 400,

			DistanceModifiers = {
				{ Min = 0.75, Max = 1.35, MinDistance = 12, MaxDistance = 5 },
			},
		},

		ExplosionDamageProperties = {
			BaseDamage = 80,
			DamageType = { BLAST = 1 },

			DistanceModifiers = {
				{ Origin = "ATTACKER", Min = 0.5, Max = 1.35, MinDistance = 240, MaxDistance = 30 },
				{ Min = 0.5, Max = 1.35, MinDistance = 12, MaxDistance = 5 },
			},
		},

		BlastRadius = 15,
	},

	FloatingBomb = {
		Name = "FloatingBomb",
		DisplayName = "Floating Bomb",
		Module = "Bomb",

		WorldModel = {
			Name = "FloatingBomb",
			Scale = 2.5,
		},

		CustomPhysicalProperties = {
			Density = 0.03,
			Elasticity = 0.98,
			ElasticityWeight = 90,
			Friction = 0.1,
			FrictionWeight = 80,
		},

		GravityScale = 0.95,

		Fuse = 20,

		KnockbackProperties = {
			BaseValue = 300,

			DistanceModifiers = {
				{ Min = 0.75, Max = 1.35, MinDistance = 18, MaxDistance = 5 },
			},
		},

		ExplosionDamageProperties = {
			BaseDamage = 100,
			DamageType = { BLAST = 1 },

			DistanceModifiers = {
				{ Origin = "ATTACKER", Min = 0.5, Max = 1.35, MinDistance = 240, MaxDistance = 30 },
				{ Min = 0.35, Max = 1.35, MinDistance = 22, MaxDistance = 5, Type = "COSINE" },
			},
		},

		BlastRadius = 28,
	},

	ClusterBomb = {
		Name = "ClusterBomb",
		DisplayName = "Cluster Bomb",
		Module = "ClusterBomb",

		WorldModel = {
			Name = "ClusterBomb",
			Scale = 3,
		},

		CustomPhysicalProperties = {
			Density = 1.5,
			Elasticity = 0.2,
			ElasticityWeight = 1,
			Friction = 2,
			FrictionWeight = 95,
		},

		GravityScale = 0.25,

		Fuse = 15,

		KnockbackProperties = {
			BaseValue = 200,

			DistanceModifiers = {
				{ Min = 0.75, Max = 1.35, MinDistance = 12, MaxDistance = 5 },
			},
		},

		ExplosionDamageProperties = {
			BaseDamage = 100,
			DamageType = { BLAST = 1 },

			DistanceModifiers = {
				{ Origin = "ATTACKER", Min = 0.5, Max = 1.35, MinDistance = 240, MaxDistance = 30 },
				{ Min = 0.5, Max = 1.35, MinDistance = 14, MaxDistance = 5 },
			},
		},

		BlastRadius = 17,

		ClusterBombContents = {
			{
				Name = "MiniBomb",
				Count = 6,
			},
		},
	},

	FragBomb = {
		Name = "FragBomb",
		DisplayName = "Frag Bomb",
		Module = "FragBomb",

		WorldModel = {
			Name = "FragBomb",
			Scale = 3,
		},

		CustomPhysicalProperties = {
			Density = 1.5,
			Elasticity = 0.2,
			ElasticityWeight = 1,
			Friction = 2,
			FrictionWeight = 95,
		},

		GravityScale = 0.6,

		Fuse = 20,

		KnockbackProperties = {
			BaseValue = 100,

			DistanceModifiers = {
				{ Min = 0.75, Max = 1.35, MinDistance = 9, MaxDistance = 5 },
			},
		},

		ExplosionDamageProperties = {
			BaseDamage = 60,
			DamageType = { BLAST = 1 },

			DistanceModifiers = {
				{ Origin = "ATTACKER", Min = 0.5, Max = 1.35, MinDistance = 240, MaxDistance = 30 },
				{ Min = 0.5, Max = 1.35, MinDistance = 9, MaxDistance = 5 },
			},
		},

		BlastRadius = 10,

		Frags = {
			Lifetime = 1,
			Count = 40,
			Velocity = 10,
			Spread = math.pi / 2,

			DamageProperties = {
				BaseDamage = 60,
				DamageType = { BULLET = 1 },

				DistanceModifiers = {
					{ Min = 0.5, Max = 1.35, MinDistance = 40, MaxDistance = 10 },
				},

				KillTypes = { "FragBombFrag" },
			},

			KnockbackProperties = {
				BaseValue = 200,

				DistanceModifiers = {
					{ Min = 0.75, Max = 1.35, MinDistance = 40, MaxDistance = 20 },
				},
			},

			BaseDamageProperties = {
				BaseDamage = 2,
				DamageType = { BULLET = 1 },

				DistanceModifiers = {
					{ Min = 0.5, Max = 1.5, MinDistance = 40, MaxDistance = 10 },
				},
			},
		},
	},

	StickyBomb = {
		Name = "StickyBomb",
		DisplayName = "Sticky Bomb",
		Module = "StickyBomb",

		WorldModel = {
			Name = "StickyBomb",
			Scale = 2.75,
		},

		CustomPhysicalProperties = {
			Density = 0.4,
			Elasticity = 0.2,
			ElasticityWeight = 1,
			Friction = 2,
			FrictionWeight = 95,
		},

		GravityScale = 0.5,

		Fuse = 20,

		KnockbackProperties = {
			BaseValue = 400,

			DistanceModifiers = {
				{ Min = 0.75, Max = 1.35, MinDistance = 10, MaxDistance = 4 },
			},
		},

		ExplosionDamageProperties = {
			BaseDamage = 80,
			DamageType = { BLAST = 1 },

			DistanceModifiers = {
				{ Origin = "ATTACKER", Min = 0.5, Max = 1.35, MinDistance = 240, MaxDistance = 30 },
				{ Min = 0.5, Max = 1.35, MinDistance = 12, MaxDistance = 4 },
			},
		},

		BlastRadius = 15,
	},

	MagneticBomb = {
		Name = "MagneticBomb",
		DisplayName = "Magnetic Bomb",
		Module = "MagneticBomb",

		WorldModel = {
			Name = "MagneticBomb",
			Scale = 3.5,
		},

		CustomPhysicalProperties = {
			Density = 1,
			Elasticity = 0.2,
			ElasticityWeight = 1,
			Friction = 2,
			FrictionWeight = 95,
		},

		GravityScale = 0.5,

		Fuse = 40,

		KnockbackProperties = {
			BaseValue = 600,

			DistanceModifiers = {
				{ Min = 0.75, Max = 1.35, MinDistance = 12, MaxDistance = 5 },
			},
		},

		ExplosionDamageProperties = {
			BaseDamage = 120,
			DamageType = { BLAST = 1 },

			DistanceModifiers = {
				{ Origin = "ATTACKER", Min = 0.5, Max = 1.35, MinDistance = 240, MaxDistance = 30 },
				{ Min = 0.5, Max = 1.35, MinDistance = 12, MaxDistance = 5 },
			},
		},

		BlastRadius = 18,

		MaxDistance = 75,
	},

	SingularityBomb = {
		Name = "SingularityBomb",
		DisplayName = "Singularity Bomb",
		Module = "SingularityBomb",

		WorldModel = {
			Name = "SingularityBomb",
			Scale = 3.25,
		},

		CustomPhysicalProperties = {
			Density = 1.8,
			Elasticity = 0.2,
			ElasticityWeight = 1,
			Friction = 2,
			FrictionWeight = 95,
		},

		GravityScale = 0.2,

		Fuse = 20,

		KnockbackProperties = {
			BaseValue = 150,

			DistanceModifiers = {
				{ Min = 0.75, Max = 1.35, MinDistance = 16, MaxDistance = 5 },
			},
		},

		ExplosionDamageProperties = {
			BaseDamage = 120,
			DamageType = { BLAST = 1 },

			DistanceModifiers = {
				{ Origin = "ATTACKER", Min = 0.5, Max = 1.35, MinDistance = 240, MaxDistance = 30 },
				{ Min = 0.5, Max = 1.35, MinDistance = 16, MaxDistance = 5 },
			},
		},

		BlastRadius = 18,

		Singularity = {
			PullStrength = 1500000,
			PullRadius = 36,
			Lifetime = 6,
		},
	},
}

return Bombs
