local bombs = {
	bomb = {
		name = "bomb",
		display_name = "Bomb",
		impl = "bomb",

		models = {
			default = {
				name = "projectiles/bomb",
			},
		},

		effects = {
			explosion = "explosions/default",
		},

		custom_physical_properties = {
			density = 1,
			elasticity = 0.2,
			elasticity_weight = 1,
			friction = 2,
			friction_weight = 95,
		},

		gravity_scale = 0.5,
		mass = 5,
		fuse = 20,

		knockback_properties = {
			base_value = 400,
			distance_modifiers = {
				{ min = 0.75, max = 1.35, min_distance = 12, max_distance = 5 },
			},
		},

		explosion_damage_properties = {
			base_damage = 100,
			damage_type = { blast = 1 },

			distance_modifiers = {
				{ origin = "owner", min = 0.5, max = 1.35, min_distance = 240, max_distance = 30 },
				{ min = 0.5, max = 1.35, min_distance = 12, max_distance = 5 },
			},
		},

		blast_radius = 15,
	},

	square_bomb = {
		name = "square_bomb",
		display_name = "Square Bomb",

		inherits_from = "bomb",

		models = {
			default = {
				name = "projectiles/square_bomb",
			},
		},

		custom_physical_properties = {
			density = 1,
			elasticity = 0.2,
			elasticity_weight = 1,
			friction = 2,
			friction_weight = 95,
		},

		mass = 8,
	},

	mini_bomb = {
		name = "mini_bomb",
		display_name = "Mini Bomb",

		inherits_from = "bomb",

		models = {
			default = {
				name = "projectiles/bomb",
				scale = 0.6,
			},
		},

		custom_physical_properties = {
			density = 1,
			elasticity = 0.2,
			elasticity_weight = 1,
			friction = 1,
			friction_weight = 40,
		},

		mass = 1,
		fuse = 15,

		knockback_properties = {
			base_value = 200,
		},

		explosion_damage_properties = {
			base_damage = 50,
		},
	},

	bouncy_bomb = {
		name = "bouncy_bomb",
		display_name = "Bouncy Bomb",

		inherits_from = "bomb",

		models = {
			default = {
				name = "projectiles/bouncy_bomb",
			},
		},

		custom_physical_properties = {
			density = 0.5,
			elasticity = 0.8,
			elasticity_weight = 100,
			friction = 0.03,
			friction_weight = 1,
		},

		mass = 1,

		explosion_damage_properties = {
			base_damage = 80,
		},
	},
}

return bombs
