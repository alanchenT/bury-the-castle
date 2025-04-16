return {
	RightArm = {
		Name = "RightArm",
		DisplayName = "Right Arm",

		Tags = {
			Equippable = false,
			Unequippable = false,
		},

		UsedByClasses = {
			Demoman = true,
		},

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

		Tags = {
			Equippable = false,
			Unequippable = false,
		},

		UsedByClasses = {
			Demoman = true,
		},

		Animations = {
			Underhand = {
				Path = "items/left_arm/swing",
				Properties = {
					Priority = Enum.AnimationPriority.Action4,
				},
			},
		},
	},

	Bomb = {
		Name = "Bomb",
		DisplayName = "Bomb",

		Tags = {
			Equippable = true,
			Unequippable = true,
		},

		UsedByClasses = {
			Demoman = true,
		},
	},
}
