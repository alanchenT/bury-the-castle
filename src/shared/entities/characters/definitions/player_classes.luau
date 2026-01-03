local player_classes = {
	none = {
		name = "none",

		health = 100,
		max_health = 100,

		inventory_slots = {},

		models = {
			default = {
				name = "rigs/base_r15_rig",
			},
		},
	},

	demoman = {
		name = "demoman",

		health = 150,
		max_health = 150,

		inventory_slots = {
			primary = "invalid",
			secondary = "invalid",
			bomb_1 = "1",
			bomb_2 = "2",
			bomb_3 = "3",
			bomb_4 = "4",

			utility_1 = "e",
			utility_2 = "r",
			utility_3 = "f",
			utility_4 = "z",
		},

		models = {
			default = {
				name = "rigs/red_demoman",
			},
		},
	},

	alchemist = {
		name = "alchemist",

		health = 120,
		max_health = 120,

		inventory_slots = {
			primary = "1",
			secondary = "2",
			melee = "3",

			utility_1 = "e",
			utility_2 = "r",
			utility_3 = "f",
			utility_4 = "z",
		},
	},

	medic = {
		name = "medic",

		health = 150,
		max_health = 150,

		inventory_slots = {
			syringe_gun = "1",
			secondary = "2",
			melee = "3",

			syringe_1 = "invalid",
			syringe_2 = "invalid",

			linker = "e",
			special = "r",
			supercharge = "f",
		},
	},
}

export type PlayerClass = keyof<typeof(player_classes)>

return player_classes
