--[[
    Item names (as found an formatted in ItemSchema)
]]

local AssetManager = require("@Shared/Assets/AssetManager")

export type ItemDefinition = {
	BackpackIcon: string,
	DisplayName: string,

	FlavorText: string?,
	Description: string,

	Attributes: { { Name: string, Value: any } },
}

return {
	Bomb = {
		BackpackIcon = AssetManager.GetImageId("backpack_item_icons/bomb"),
		DisplayName = "Bomb",

		FlavorText = [[Boom, boom, boom, boom... the bomb is in the room! You'll be made untogether, from now until forever.]],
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

		FlavorText = [[The Japanese liked our bombs so much they started making cutesy miniature versions, like this one.]],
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

		FlavorText = [[A pleasant child's toy turned pleasant child's deterrent.]],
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

		FlavorText = [[💀 ← This was Bob. He was playing with what he thought were bubbles but detonated a Floating Bomb. Copy and paste Bob to pay for his funeral proceedings.]],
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

		FlavorText = [[Sticky, like your relationship partner (provided they exist) when things go well. A bomb, like said partner when things don't.]],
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

		FlavorText = [[They said it couldn't be done: squaring the circle. But we squared the circle, becuase we are very, very, very smart.]],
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

		FlavorText = [[The most effective way to discourage INFERIORS (your ENEMIES) from showing enthusiasm for combat. Not SUPERIORS.]],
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

		FlavorText = [[I won't go down without a fight! If you go left, then I'll go... left.]],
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

		FlavorText = [[We are proud advocates of CCM: Canada Cycle and Motor.]],
		Description = [[Explodes into some amount of Mini Bombs.]],

		Attributes = {
			{ Name = "Fuse", Value = 15 },
		},
	},

	SingularityBomb = {
		BackpackIcon = AssetManager.GetImageId("backpack_item_icons/singularity_bomb"),
		DisplayName = "Singularity Bomb",

		FlavorText = [["Yo mama so fat that nothing escapes her!" - Kid stuck in 2015 (because they're near a black hole (their mom))]],
		Description = [[Explodes into a singularity that pulls all nearby projectiles towards it. Lasts for 7 seconds.]],

		Attributes = {
			{ Name = "Fuse", Value = 20 },
			{ Name = "Max Damage", Value = 218 },
			{ Name = "Blast Radius", Value = 18 },
			{ Name = "Max Knockback", Value = 202 },
			{ Name = "Effect Radius", Value = 36 },
		},
	},

	BoosterCharge = {
		BackpackIcon = AssetManager.GetImageId("backpack_item_icons/booster_charge"),
		DisplayName = "Booster Charge",

		FlavorText = [[Oh, this ain't no jelly charge, sunshine...]],
		Description = [[Deals zero damage but inflicts high knockback. Explodes on impact.]],

		Attributes = {
			{ Name = "Max Knockback", Value = 2160 },
			{ Name = "Blast Radius", Value = 20 },
		},
	},

	PrimerCharge = {
		BackpackIcon = AssetManager.GetImageId("backpack_item_icons/primer_charge"),
		DisplayName = "Primer Charge",

		FlavorText = [[People with short fuses are annoying. Bombs with short fuses a-]],
		Description = [[Explodes on impact, priming the fuses of all bombs caught in the explosion. Hit the equip key to switch between 5, 0.7, and 0.25 second fuses.]],

		Attributes = {
			{ Name = "Blast Radius", Value = 20 },
		},
	},

	Balloon = {
		BackpackIcon = AssetManager.GetImageId("backpack_item_icons/balloon"),
		DisplayName = "Balloon",

		FlavorText = [[Attached to each is a message that reads, "May you rest in pieces." It's for the balloon itself, which will be in pieces when it pops, and the unfortunate recipient of the balloon's payload after said popping occurs.]],
		Description = [[Attaches and tries to lift the first projectile it comes close to.]],

		Attributes = {
			{ Name = "Health", Value = 200 },
		},
	},

	EmbiggenerCharge = {
		BackpackIcon = AssetManager.GetImageId("backpack_item_icons/embiggener_charge"),
		DisplayName = "Embiggener Charge",

		FlavorText = [[Does not work on humans or their constituent appendages and/or glands.]],
		Description = [[Increases the size, damage, blast radius, and some other properties of the first projectile it contacts. Explodes in 5 seconds.]],

		Attributes = {
			{ Name = "Blast Radius", Value = 10 },
		},
	},

	LeftArm = {
		BackpackIcon = AssetManager.GetImageId("backpack_item_icons/left_arm"),
		DisplayName = "Left Arm",

		FlavorText = [[Now THIS is a sleeper build.]],
		Description = [[Parries projectiles.]],

		Attributes = {},
	},

	RightArm = {
		BackpackIcon = AssetManager.GetImageId("backpack_item_icons/right_arm"),
		DisplayName = "Right Arm",

		FlavorText = [[Yes, he's right handed. No, that's not why it's so strong.]],
		Description = [[Throws projectiles]],

		Attributes = {},
	},
} :: { [string]: ItemDefinition }
