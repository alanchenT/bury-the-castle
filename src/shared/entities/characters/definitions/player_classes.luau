local player_classes = {
	none = {
		health = 100,
		max_health = 100,

		inventory_slots = {},
	},

	demoman = {
		health = 150,
		max_health = 150,

		inventory_slots = {
			primary = "invalid",
			secondary = "invalid",
			bomb_1 = "1",
			bomb_2 = "2",
			bomb_3 = "3",
			bomb_4 = "4",

			utility_1 = "E",
			utility_2 = "R",
			utility_3 = "F",
			utility_4 = "Z",
		},
	},

	alchemist = {
		health = 120,
		max_health = 120,

		inventory_slots = {
			primary = "1",
			secondary = "2",
			melee = "3",

			utility_1 = "E",
			utility_2 = "R",
			utility_3 = "F",
			utility_4 = "Z",
		},
	},

	medic = {
		health = 150,
		max_health = 150,

		inventory_slots = {
			syringe_gun = "1",
			secondary = "2",
			melee = "3",

			syringe_1 = "invalid",
			syringe_2 = "invalid",

			linker = "E",
			special = "R",
			supercharge = "F",
		},
	},
}

export type PlayerClass = keyof<typeof(player_classes)>

return player_classes
