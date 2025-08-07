return {
	RightArm = {
		Name = "RightArm",
		DisplayName = "Right Arm",
		Module = "DemomanRightArm",

		Tags = {
			Equippable = false,
			Unequippable = false,
			AlwaysActive = true,
		},

		UsedByClasses = {
			Demoman = true,
		},

		DefaultInventorySlot = "Primary",

		Animations = {
			Underhand = {
				Path = "items/right_arm/underhand_throw",
				Properties = {
					Priority = Enum.AnimationPriority.Action3,
				},
			},

			Idle = {
				Path = "items/right_arm/idle",
				Properties = {
					Looped = true,
					Priority = Enum.AnimationPriority.Idle,
					Speed = 2,
				},
			},
		},
	},

	LeftArm = {
		Name = "LeftArm",
		DisplayName = "Left Arm",
		Module = "DemomanLeftArm",

		Tags = {
			Equippable = false,
			Unequippable = false,
			AlwaysActive = true,
		},

		UsedByClasses = {
			Demoman = true,
		},

		DefaultInventorySlot = "Secondary",

		Animations = {
			Swing = {
				Path = "items/left_arm/swing",
				Properties = {
					Priority = Enum.AnimationPriority.Action4,
				},
			},
		},
	},

	HeldBomb = {
		Name = "HeldBomb",
		DisplayName = "HeldBomb",
		Module = "HeldItem",

		Values = {
			ThrowVelocityMultiplier = 1,

			Count = 4,
			MaxCount = 4,

			Cooldown = 5,
			CountRestored = 1,
		},

		Tags = {
			Equippable = true,
			Unequippable = true,
			HeldItem = true,
		},

		UsedByClasses = {
			Demoman = true,
		},

		DefaultInventorySlot = "Bomb",
	},

	BouncyBomb = {
		InheritsFrom = "HeldBomb",

		Name = "BouncyBomb",
		DisplayName = "BouncyBomb",

		Values = {
			MaxCount = 3,
		},

		WorldModel = {
			Name = "BouncyBomb",
			Attach = "RightHand",
			C0 = {
				Position = Vector3.new(0, 0, 0),
				Orientation = Vector3.zero,
			},
			C1 = {
				Position = Vector3.zero,
				Orientation = Vector3.zero,
			},
		},
	},

	Bomb = {
		InheritsFrom = "HeldBomb",

		Name = "Bomb",
		DisplayName = "Bomb",

		WorldModel = {
			Name = "Bomb",
			Attach = "RightHand",
			C0 = {
				Position = Vector3.new(0, 0, 0),
				Orientation = Vector3.zero,
			},
			C1 = {
				Position = Vector3.zero,
				Orientation = Vector3.zero,
			},
		},
	},

	SquareBomb = {
		InheritsFrom = "HeldBomb",

		Name = "SquareBomb",
		DisplayName = "Square Bomb",

		Values = {
			Cooldown = 6,
		},

		WorldModel = {
			Name = "SquareBomb",
			Attach = "RightHand",
			C0 = {
				Position = Vector3.zero,
				Orientation = Vector3.zero,
			},
			C1 = {
				Position = Vector3.zero,
				Orientation = Vector3.zero,
			},
		},
	},

	MiniBomb = {
		InheritsFrom = "HeldBomb",

		Name = "MiniBomb",
		DisplayName = "Mini Bomb",

		Values = {
			Count = 5,
			MaxCount = 5,
			Cooldown = 3,
		},

		WorldModel = {
			Name = "MiniBomb",
			Attach = "RightHand",
			C0 = {
				Position = Vector3.new(0, 0, 0),
				Orientation = Vector3.zero,
			},
			C1 = {
				Position = Vector3.zero,
				Orientation = Vector3.zero,
			},
		},
	},

	FloatingBomb = {
		InheritsFrom = "HeldBomb",

		Name = "FloatingBomb",
		DisplayName = "Floating Bomb",

		Values = {
			ThrowVelocityMultiplier = 1.25,

			Count = 5,
			MaxCount = 5,
		},

		WorldModel = {
			Name = "FloatingBomb",
			Attach = "RightHand",
			C0 = {
				Position = Vector3.new(0, 0, 0),
				Orientation = Vector3.zero,
			},
			C1 = {
				Position = Vector3.zero,
				Orientation = Vector3.zero,
			},
		},
	},

	ClusterBomb = {
		InheritsFrom = "HeldBomb",

		Name = "ClusterBomb",
		DisplayName = "ClusterBomb",

		Values = {
			Count = 2,
			MaxCount = 2,
			Cooldown = 10,
		},

		WorldModel = {
			Name = "ClusterBomb",
			Attach = "RightHand",
			C0 = {
				Position = Vector3.new(0, 0, 0),
				Orientation = Vector3.zero,
			},
			C1 = {
				Position = Vector3.zero,
				Orientation = Vector3.zero,
			},
		},
	},

	FragBomb = {
		InheritsFrom = "HeldBomb",

		Name = "FragBomb",
		DisplayName = "FragBomb",

		Values = {
			Count = 3,
			MaxCount = 3,
			Cooldown = 7,
		},

		WorldModel = {
			Name = "FragBomb",
			Attach = "RightHand",
			C0 = {
				Position = Vector3.new(0, 0, 0),
				Orientation = Vector3.zero,
			},
			C1 = {
				Position = Vector3.zero,
				Orientation = Vector3.zero,
			},
		},
	},

	StickyBomb = {
		InheritsFrom = "HeldBomb",

		Name = "StickyBomb",
		DisplayName = "Sticky Bomb",

		WorldModel = {
			Name = "StickyBomb",
			Attach = "RightHand",
			C0 = {
				Position = Vector3.new(0, 0, 0),
				Orientation = Vector3.zero,
			},
			C1 = {
				Position = Vector3.zero,
				Orientation = Vector3.zero,
			},
		},
	},

	SingularityBomb = {
		InheritsFrom = "HeldBomb",

		Name = "SingularityBomb",
		DisplayName = "Singularity Bomb",

		Values = {
			Count = 2,
			MaxCount = 2,

			Cooldown = 10,
		},

		WorldModel = {
			Name = "SingularityBomb",
			Attach = "RightHand",
			C0 = {
				Position = Vector3.new(0, 0, 0),
				Orientation = Vector3.zero,
			},
			C1 = {
				Position = Vector3.zero,
				Orientation = Vector3.zero,
			},
		},
	},

	BoosterCharge = {
		InheritsFrom = "HeldBomb",

		Name = "BoosterCharge",
		DisplayName = "Booster Charge",

		DefaultInventorySlot = "Utility",

		Values = {
			ThrowVelocityMultiplier = 1.9,

			Count = 2,
			MaxCount = 2,

			Cooldown = 0.3,
		},

		WorldModel = {
			Name = "BoosterCharge",
			Attach = "RightHand",
			C0 = {
				Position = Vector3.new(0, 0, 0),
				Orientation = Vector3.zero,
			},
			C1 = {
				Position = Vector3.zero,
				Orientation = Vector3.zero,
			},
		},
	},

	PrimerCharge = {
		InheritsFrom = "HeldBomb",

		Name = "PrimerCharge",
		DisplayName = "Primer Charge",
		Module = "PrimerCharge",

		DefaultInventorySlot = "Utility",

		Values = {
			ThrowVelocityMultiplier = 1.9,

			Count = 2,
			MaxCount = 2,

			Cooldown = 6,
		},

		WorldModel = {
			Name = "PrimerCharge",
			Attach = "RightHand",
			C0 = {
				Position = Vector3.new(0, 0, 0),
				Orientation = Vector3.new(90, 0, 90),
			},
			C1 = {
				Position = Vector3.zero,
				Orientation = Vector3.zero,
			},
		},
	},

	Balloon = {
		InheritsFrom = "HeldBomb",

		Name = "Balloon",
		DisplayName = "Balloon",

		DefaultInventorySlot = "Utility",

		Values = {
			ThrowVelocityMultiplier = 2,

			Count = 4,
			MaxCount = 4,

			Cooldown = 5,
		},

		WorldModel = {
			Name = "Balloon",
			Attach = "RightHand",
			C0 = {
				Position = Vector3.new(0, 0, 0),
				Orientation = Vector3.new(90, 0, 90),
			},
			C1 = {
				Position = Vector3.zero,
				Orientation = Vector3.zero,
			},
		},
	},

	MagneticBomb = {
		InheritsFrom = "HeldBomb",

		Name = "MagneticBomb",
		DisplayName = "Magnetic Bomb",

		Values = {
			Count = 2,
			MaxCount = 2,

			Cooldown = 14,
		},

		WorldModel = {
			Name = "MagneticBomb",
			Attach = "RightHand",
			C0 = {
				Position = Vector3.new(0, 0, 0),
				Orientation = Vector3.zero,
			},
			C1 = {
				Position = Vector3.zero,
				Orientation = Vector3.zero,
			},
		},
	},

	EmbiggenerCharge = {
		InheritsFrom = "HeldBomb",

		Name = "EmbiggenerCharge",
		DisplayName = "Embiggener Charge",

		DefaultInventorySlot = "Utility",

		Values = {
			ThrowVelocityMultiplier = 2,

			Count = 2,
			MaxCount = 2,

			Cooldown = 15,
		},

		WorldModel = {
			Name = "EmbiggenerCharge",
			Attach = "RightHand",
			C0 = {
				Position = Vector3.new(0, 0, 0),
				Orientation = Vector3.new(90, 0, 90),
			},
			C1 = {
				Position = Vector3.zero,
				Orientation = Vector3.zero,
			},
		},
	},
}
