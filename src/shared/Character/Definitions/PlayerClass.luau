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
			Primary = "1",
			Secondary = "2",
			Melee = "3",

			Utility1 = "E",
			Utility2 = "R",
			Utility3 = "F",
			Utility4 = "Z",
		},
	},

	-- Medic = {
	-- 	Values = {
	-- 		Health = 150,
	-- 		MaxHealth = 150,
	-- 	},

	-- 	Inventory = {
	-- 		SyringeGun = "1",
	-- 		Secondary = "2",
	-- 		Melee = "3",

	-- 		Syringe1 = "INVALID",
	-- 		Syringe2 = "INVALID",

	-- 		Linker = "E",
	-- 		Ability = "R",
	-- 		Supercharge = "F",
	-- 	},
	-- },
}

export type PlayerClass = keyof<typeof(PlayerClass)>

return PlayerClass
