--[[
    Item names (as found an formatted in ItemSchema)
]]

local AssetManager = require("@Shared/Assets/AssetManager")

return {
	Bomb = {
		BackpackIcon = AssetManager.GetImageId("backpack_item_icons/bomb"),
		DisplayName = "Bomb",

		SplashText = [[Boom, boom, boom, boom... this bomb is in the room! It'll make you untogether, from now until forever.]],
		Description = [[Fuse lights when it hits the ground. Explodes on contact against players if fuse is unlit.]],

		Attributes = {
			{ Name = "Fuse", Value = 20 },
			{ Name = "Max Damage", Value = 182 },
			{ Name = "Blast Radius", Value = 15 },
			{ Name = "Max Knockback", Value = 540 },
		},
	},

	MiniBomb = {
		BackpackIcon = AssetManager.GetImageId("backpack_item_icons/mini_bomb"),
		DisplayName = "Mini Bomb",

		SplashText = [[The Japanese liked our bombs so much they started making cutesy miniature versions, like this one.]],
		Description = [[A smaller variant of the Bomb. Packs less of a punch, but you can throw and Parry it much farther.]],

		Attributes = {
			{ Name = "Fuse", Value = 15 },
			{ Name = "Max Damage", Value = 91 },
			{ Name = "Blast Radius", Value = 15 },
			{ Name = "Max Knockback", Value = 202 },
		},
	},

	BouncyBomb = {
		BackpackIcon = AssetManager.GetImageId("backpack_item_icons/bouncy_bomb"),
		DisplayName = "Bouncy Bomb",

		SplashText = [[A pleasant child's toy and a pleasant child deterrent.]],
		Description = [[Low mass and high elasticity. Very easy to push around.]],

		Attributes = {
			{ Name = "Fuse", Value = 20 },
			{ Name = "Max Damage", Value = 145 },
			{ Name = "Blast Radius", Value = 15 },
			{ Name = "Max Knockback", Value = 540 },
		},
	},

	FloatingBomb = {
		BackpackIcon = AssetManager.GetImageId("backpack_item_icons/floating_bomb"),
		DisplayName = "Floating Bomb",

		SplashText = [[💀 ← This was Bob. He was playing with what he thought were bubbles but detonated a Floating Bomb. Copy and paste Bob to pay for his funeral proceedings.]],
		Description = [[Very low mass. Nearly floats in the air.]],

		Attributes = {
			{ Name = "Fuse", Value = 20 },
			{ Name = "Max Damage", Value = 182 },
			{ Name = "Blast Radius", Value = 28 },
			{ Name = "Max Knockback", Value = 405 },
		},
	},

	StickyBomb = {
		BackpackIcon = AssetManager.GetImageId("backpack_item_icons/sticky_bomb"),
		DisplayName = "Sticky Bomb",

		SplashText = [[Sticky, like your relationship partner (provided they exist) when things go well. A bomb, like said partner when things don't.]],
		Description = [[Sticks to projectiles it touches or that touch it.]],

		UsedBy = {
			Demoman = "Bomb",
		},

		Attributes = {
			{ Name = "Fuse", Value = 20 },
			{ Name = "Max Damage", Value = 145 },
			{ Name = "Blast Radius", Value = 15 },
		},
	},

	SquareBomb = {
		BackpackIcon = AssetManager.GetImageId("backpack_item_icons/square_bomb"),
		DisplayName = "Square Bomb",

		SplashText = [[They said it couldn't be done. Squaring the circle. But we squared the circle. Becuase we are very, very, very smart.]],
		Description = [[Cube figure. No rolling and more resistant to knockback.]],

		Attributes = {
			{ Name = "Fuse", Value = 20 },
			{ Name = "Max Damage", Value = 182 },
			{ Name = "Blast Radius", Value = 15 },
			{ Name = "Max Knockback", Value = 540 },
		},
	},

	FragBomb = {
		BackpackIcon = AssetManager.GetImageId("backpack_item_icons/frag_bomb"),
		DisplayName = "Frag Bomb",

		SplashText = [[The most effective way to discourage superiors from showing enthusiasm for combat, now more effective.]],
		Description = [[Explodes into a spray of fragments. The fragments are lethal against players but deal very little damage against bases.]],

		Attributes = {
			{ Name = "Fuse", Value = 20 },
			{ Name = "Max Damage", Value = 109 },
			{ Name = "Blast Radius", Value = 10 },
			{ Name = "Max Knockback", Value = 270 },
			{ Name = "Frag Damage", Value = "30x100" },
		},
	},

	MagneticBomb = {
		BackpackIcon = AssetManager.GetImageId("backpack_item_icons/magnetic_bomb"),
		DisplayName = "Magnetic Bomb",

		SplashText = [[I won't go down without a fight! If you go left, then I'll go... left.]],
		Description = [[Attracts all projectiles in range. Repels other Magnetic Bombs.]],

		Attributes = {
			{ Name = "Fuse", Value = 40 },
			{ Name = "Max Damage", Value = 218 },
			{ Name = "Blast Radius", Value = 18 },
			{ Name = "Max Knockback", Value = 810 },
			{ Name = "Effect Radius", Value = 75 },
		},
	},

	ClusterBomb = {
		BackpackIcon = AssetManager.GetImageId("backpack_item_icons/cluster_bomb"),
		DisplayName = "Cluster Bomb",

		SplashText = [[We are proud advocates of CCM: Canada Cycle and Motor.]],
		Description = [[Explodes into some amount of Mini Bombs.]],

		Attributes = {
			{ Name = "Fuse", Value = 15 },
		},
	},

	SingularityBomb = {
		BackpackIcon = AssetManager.GetImageId("backpack_item_icons/singularity_bomb"),
		DisplayName = "Singularity Bomb",

		SplashText = [["Yo mama so fat that nothing escapes her!" - Kid stuck in 2015 (because they're near a black hole)]],
		Description = [[Explodes into a singularity that pulls all nearby projectiles towards it. Lasts for 7 seconds.]],

		Attributes = {
			{ Name = "Fuse", Value = 20 },
			{ Name = "Max Damage", Value = 218 },
			{ Name = "Blast Radius", Value = 18 },
			{ Name = "Max Knockback", Value = 202 },
			{ Name = "Effect Radius", Value = 36 },
		},
	},
}
