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

	demoman_throwable = {
		impl = "throwable_projectile",

		tags = {
			equippable = true,
			unequippable = true,
		},

		used_by_player_classes = {
			demoman = true,
		},

		default_inventory_slot = "bomb",
	},

	bomb = {
		name = "bomb",
		display_name = "Bomb",

		inherits_from = "demoman_throwable",

		projectile_name = "bomb",
	},

	square_bomb = {
		name = "square_bomb",
		display_name = "Square Bomb",

		inherits_from = "demoman_throwable",

		projectile_name = "square_bomb",
	},

	bouncy_bomb = {
		name = "bouncy_bomb",
		display_name = "Bouncy Bomb",

		inherits_from = "demoman_throwable",

		projectile_name = "bouncy_bomb",
	},

	mini_bomb = {
		name = "mini_bomb",
		display_name = "Mini Bomb",

		inherits_from = "demoman_throwable",

		projectile_name = "mini_bomb",
	},
}
