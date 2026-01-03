return {
	demoman_right_arm = {
		name = "demoman_right_arm",
		display_name = "Right Arm",
		impl = "demoman_right_arm",

		tags = {
			equippable = false,
			unequippable = false,
			always_active = true,
		},

		used_by_player_classes = {
			demoman = true,
		},

		default_inventory_slot = "primary",

		throw_cooldown = 0.35,
	},

	demoman_left_arm = {
		name = "demoman_left_arm",
		display_name = "Left Arm",
		impl = "demoman_left_arm",

		tags = {
			equippable = false,
			unequippable = false,
			always_active = true,
		},

		used_by_player_classes = {
			demoman = true,
		},

		default_inventory_slot = "secondary",

		parry_cooldown = 0.8,
		parry_force = 75,
	},

	demoman_throwable_bomb = {
		impl = "throwable_projectile",

		tags = {
			equippable = true,
			unequippable = true,
		},

		used_by_player_classes = {
			demoman = true,
		},

		default_inventory_slot = "bomb",

		throw_velocity_multiplier = 1,
		count = 3,
		max_count = 3,
		restore_time = 5,
		restore_count = 1,
	},

	demoman_throwable_utility = {
		inherits_from = "demoman_throwable_bomb",
		default_inventory_slot = "utility",
	},

	bomb = {
		name = "bomb",
		display_name = "Bomb",

		inherits_from = "demoman_throwable_bomb",

		projectile_name = "bomb",
	},

	square_bomb = {
		name = "square_bomb",
		display_name = "Square Bomb",

		inherits_from = "demoman_throwable_bomb",

		projectile_name = "square_bomb",
	},

	bouncy_bomb = {
		name = "bouncy_bomb",
		display_name = "Bouncy Bomb",

		inherits_from = "demoman_throwable_bomb",

		projectile_name = "bouncy_bomb",
	},

	mini_bomb = {
		name = "mini_bomb",
		display_name = "Mini Bomb",

		inherits_from = "demoman_throwable_bomb",

		projectile_name = "mini_bomb",

		count = 4,
		max_count = 4,
		restore_time = 4,
	},

	primer_charge = {
		name = "primer_charge",
		display_name = "Primer Charge",
		impl = "primer_charge",

		inherits_from = "demoman_throwable_utility",

		projectile_name = "primer_charge",

		count = 2,
		max_count = 2,
		restore_time = 6,
	},
}
