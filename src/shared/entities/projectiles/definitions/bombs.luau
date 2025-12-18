local bombs = {
	bomb = {
		name = "bomb",
		display_name = "Bomb",
		impl = "bomb",

		model = {
			name = "projectiles/bomb",
		},

		custom_physical_properties = {
			density = 1,
			elasticity = 0.2,
			elasticity_weight = 1,
			friction = 2,
			friction_weight = 95,
		},
	},
}

return bombs
