--[[
    Item names (as found an formatted in ItemSchema)
]]

local AssetManager = require("@Shared/Assets/AssetManager")

return {
	Bomb = {
		BackpackIcon = "",
		DisplayName = "Bomb",

		SplashText = [[One day]],
		Description = [[Fuse lights when it hits the ground.]],

		Attributes = {
			Fuse = 20,
		},
	},

	StickyBomb = {
		BackpackIcon = "",
		DisplayName = "Sticky Bomb",

		SplashText = [[Sticky, like your relationship partner (if they exist) when things go well. A bomb, like said relationship partner when things don't.]],
		Description = [[Sticks to projectiles.]],

		UsedBy = {
			Demoman = "Bomb",
		},

		Attributes = {
			Fuse = 20,
		},

		AttributesCompared = {},
	},

	SquareBomb = {
		BackpackIcon = "",
		DisplayName = "Square Bomb",

		SplashText = [[No, please, don't turn me into a square... Noooooo...]],
		Description = [[Cuboid build means no rolling and greater knockback resistance.]],

		Attributes = {
			Fuse = 20,
		},

		AttributesCompared = {},
	},
}
