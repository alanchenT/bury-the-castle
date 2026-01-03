local assets = require("@engine/assets")

export type ValueGetter<T = any> = (item_definition: { [string]: any }) -> T

export type ItemDefinition = {
	--- The item_schema entry
	item_name: string,

	backpack_icon: string,
	display_name: string,

	flavor_text: string?,
	description: string,

	attributes: {
		{
			name: string,
			definition_field: string,
		} | {
			name: string,
			value: any | ValueGetter,
		}
	},
}

return {
	bomb = {
		item_name = "bomb",

		backpack_icon = assets.image("backpack_item_icons/bomb").id,
		display_name = "Bomb",

		flavor_text = [[Boom, boom, boom, boom... a bomb is in the room! You'll be made untogether, from now until forever.]],
		description = [[Fuse lights when it hits the ground. Explodes on contact against players and constructs if fuse is unlit.]],

		attributes = {
			{ name = "Fuse", definition_field = "fuse" },
			{ name = "Max Damage", value = 182 },
			{ name = "Blast Radius", definition_field = "blast_radius" },
			{ name = "Max Knockback", value = 540 },
		},
	},
}
