local PlayerClass = {
	None = {
		Values = {
			Health = 100,
			MaxHealth = 100,
		},
	},

	Demoman = {
		Values = {
			Health = 150,
			MaxHealth = 150,
		},

		Inventory = {
			Primary = "INVALID",
			Secondary = "INVALID",
			Bomb1 = "1",
			Bomb2 = "2",
			Bomb3 = "3",
			Bomb4 = "4",

			Utility1 = "E",
			Utility2 = "R",
			Utility3 = "F",
			Utility4 = "Z",
		},
	},

	Alchemist = {
		Values = {
			Health = 120,
			MaxHealth = 120,
		},

		Inventory = {
			Primary = "INVALID",
			Secondary = "INVALID",
			Bomb1 = "1",
			Bomb2 = "2",
			Bomb3 = "3",
			Bomb4 = "4",

			Utility1 = "E",
			Utility2 = "R",
			Utility3 = "F",
			Utility4 = "Z",
		},
	},
}

export type PlayerClass = keyof<typeof(PlayerClass)>

return PlayerClass
