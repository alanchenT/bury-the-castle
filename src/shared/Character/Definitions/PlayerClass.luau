local PlayerClass = {
	None = {
		Attributes = {
			Health = 100,
			MaxHealth = 100,
		},
	},

	Demoman = {
		Attributes = {
			Health = 100,
			MaxHealth = 100,
		},

		Inventory = {
			Primary = "NONE",
			Secondary = "NONE",
			Bomb1 = "1",
			Bomb2 = "2",
			Bomb3 = "3",
			Bomb4 = "4",

			Utility1 = "E",
			Utility2 = "R",
			Utility3 = "F",
		},
	},
}

export type PlayerClass = keyof<typeof(PlayerClass)>

return PlayerClass
