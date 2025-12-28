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
	},

	square_bomb = {
		name = "square_bomb",
		display_name = "Square Bomb",
		impl = "bomb",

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

		gravity_scale = 0.5,
		mass = 8,
		fuse = 20,
	},

	mini_bomb = {
		name = "mini_bomb",
		display_name = "Mini Bomb",
		impl = "bomb",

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

		gravity_scale = 0.5,
		mass = 1,
		fuse = 15,
	},

	bouncy_bomb = {
		name = "bouncy_bomb",
		display_name = "Bouncy Bomb",
		impl = "bomb",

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

		gravity_scale = 0.5,
		mass = 1,
		fuse = 20,
	},
}

return bombs
