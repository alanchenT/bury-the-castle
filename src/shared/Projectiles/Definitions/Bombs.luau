local Types = require("@Types")

local Definitions = {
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
		BlastForce = 180,

		BlastRadius = 10,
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
		BlastForce = 105,

		Damage = 25,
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
			Density = 0.2,
			Elasticity = 0.9,
			ElasticityWeight = 98,
			Friction = 0.03,
			FrictionWeight = 1,
		},

		GravityScale = 0.5,

		Fuse = 20,
		BlastForce = 200,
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
			Elasticity = 0.95,
			ElasticityWeight = 90,
			Friction = 0.1,
			FrictionWeight = 80,
		},

		GravityScale = 0.95,

		Fuse = 15,
		BlastForce = 140,

		BlastRadius = 8,

		ExplosionDamageProperties = {
			BaseDamage = 75,
			DamageType = "BLAST",
		},

		ImpactDamageProperties = {
			BaseDamage = 20,
			DamageType = "PHYSICAL",
		},

		Damage = 45,
	},

	ClusterBomb = {
		Name = "ClusterBomb",
		DisplayName = "Cluster Bomb",
		Module = "Bomb",

		WorldModel = {
			Name = "ClusterBomb",
			Scale = 2.75,
		},

		CustomPhysicalProperties = {
			Density = 0.6,
			Elasticity = 0.2,
			ElasticityWeight = 1,
			Friction = 2,
			FrictionWeight = 95,
		},

		Fuse = 7,
		BlastForce = 180,

		MiniBombs = 30,

		Damage = 40,
	},

	StickyBomb = {
		Name = "StickyBomb",
		DisplayName = "Sticky Bomb",
		Module = "Bomb",
	},

	MagneticBomb = {
		Name = "MagneticBomb",
		DisplayName = "Magnetic Bomb",
		Module = "Bomb",
	},
}

return Definitions
