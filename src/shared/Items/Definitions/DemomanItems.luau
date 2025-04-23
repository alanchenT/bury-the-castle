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
					Speed = 1.5,
				},
			},
		},
	},

	HeldBomb = {
		Name = "HeldBomb",
		DisplayName = "HeldBomb",

		Tags = {
			Equippable = true,
			Unequippable = true,
		},

		UsedByClasses = {
			Demoman = true,
		},
	},
}
