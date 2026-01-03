local demoman_utilities = {
	primer_charge = {
		name = "primer_charge",
		display_name = "Primer Charge",
		impl = "primer_charge",

		models = {
			default = {
				name = "projectiles/primer_charge",
			},
		},

		effects = {
			explosion = "explosions/default",
		},

		gravity_scale = 0.85,
		blast_radius = 20,

		fuse_settings = {
			[1] = 5,
			[2] = 0.7,
			[3] = 0.2,
		},
	},
}

return demoman_utilities
