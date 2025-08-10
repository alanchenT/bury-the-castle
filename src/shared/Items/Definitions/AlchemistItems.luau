return {
	AlchemistBow = {
		Name = "AlchemistBow",
		DisplayName = "Bow",
		Module = "Bow",

		Tags = {
			Equippable = true,
			Unequippable = true,
		},

		UsedByClasses = {
			Alchemist = true,
		},

		WorldModel = {
			Name = "Bow",
			Attach = "RightHand",

			C0 = {
				Position = Vector3.new(-0.4, -0.1, -0.2),
				Orientation = Vector3.new(-90, -180, 0),
			},

			C1 = {
				Position = Vector3.new(-0, 0.4, 0.076),
				Orientation = Vector3.zero,
			},
		},

		DefaultInventorySlot = "Primary",

		Values = {
			MaxChargeTime = 0.8,
			ReloadTime = 1,
			FireCooldown = 0.25,

			MaxReserveAmmo = 12,
			MaxClip = 1,

			ReserveAmmo = 1200, -- TODO: 12
			Clip = 1,

			MinProjectileVelocity = 120,
			MaxProjectileVelocity = 400,
			CanProjectilesHeadshot = true,

			MinProjectileDamage = 50,
			MaxProjectileDamage = 120,
		},

		Animations = {
			Fire = {
				Path = "items/bow/fire",
				Properties = {
					Priority = Enum.AnimationPriority.Action3,
				},
			},

			Reload = {
				Path = "items/bow/reload",
				Properties = {
					Priority = Enum.AnimationPriority.Action3,
				},
			},

			Equip = {
				Path = "items/bow/equip",
				Properties = {
					Priority = Enum.AnimationPriority.Action3,
				},
			},

			Setup = {
				Path = "items/bow/setup",
				Properties = {
					Priority = Enum.AnimationPriority.Action3,
					Speed = 0.5,
				},
			},

			Draw = {
				Path = "items/bow/draw",
				Properties = {
					Priority = Enum.AnimationPriority.Action3,
				},
			},

			Idle = {
				Path = "items/bow/idle",
				Properties = {
					Looped = true,
					Priority = Enum.AnimationPriority.Idle,
				},
			},
		},
	},
}
