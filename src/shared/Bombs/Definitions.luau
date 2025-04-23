local Types = require("@Types")

export type BombDefinition = Types.ProjectileDefinition & {
	Fuse: number,
}

local Definitions = {
	Bomb = {
		DisplayName = "Bomb",

		WorldModel = {
			Name = "Bomb",
			Scale = 2.5,
		},

		CustomPhysicalProperties = {
			Density = 0.5,
			Elasticity = 0.2,
			ElasticityWeight = 1,
			Friction = 2,
			FrictionWeight = 95,
		},

		Fuse = 15,
		BlastForce = 180,

		BlastRadius = 10,

		MaxTorque = 250,
	},

	MiniBomb = {
		DisplayName = "Mini Bomb",

		WorldModel = {
			Name = "MiniBomb",
			Scale = 1.25,
		},

		CustomPhysicalProperties = {
			Density = 1,
			Elasticity = 0.2,
			ElasticityWeight = 1,
			Friction = 1,
			FrictionWeight = 40,
		},

		Fuse = 10,
		BlastForce = 105,

		Damage = 25,
	},

	BouncyBomb = {
		DisplayName = "Bouncy Bomb",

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

		Fuse = 18,
		BlastForce = 200,

		MaxTorque = 1,
	},

	FloatingBomb = {
		DisplayName = "Floating Bomb",

		WorldModel = {
			Name = "FloatingBomb",
			Scale = 2,
		},

		CustomPhysicalProperties = {
			Density = 0.03,
			Elasticity = 1,
			ElasticityWeight = 90,
			Friction = 0.1,
			FrictionWeight = 80,
		},

		GravityScale = 0.95,

		Fuse = 15,
		BlastForce = 140,
		BlastRadius = 8,

		Damage = 45,
	},

	ClusterBomb = {
		DisplayName = "Cluster Bomb",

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

		MaxTorque = 1000,
	},

	StickyBomb = {
		DisplayName = "Sticky Bomb",
	},

	BigBouncyBomb = {
		DisplayName = "Big Bouncy Bomb",
	},

	MagneticBomb = {
		DisplayName = "Magnetic Bomb",
	},
}

export type BombType = keyof<typeof(Definitions)>

return Definitions :: { [BombType]: BombDefinition }
