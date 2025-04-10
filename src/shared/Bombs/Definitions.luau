local Types = require("@Types")

export type BombDefinition = Types.ProjectileDefinition & {
	Fuse: number,
}

local Definitions = {
	Bomb = {
		DisplayName = "Bomb",

		Model = {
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

	StickyBomb = {
		DisplayName = "Sticky Bomb",
	},

	MiniBomb = {
		DisplayName = "Mini Bomb",
	},

	BouncyBomb = {
		DisplayName = "Bouncy Bomb",

		Model = {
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

		Fuse = 18,
		BlastForce = 200,

		MaxTorque = 1,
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
