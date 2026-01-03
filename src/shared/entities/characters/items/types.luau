local character_types = require("../types")

export type PlayerClass = character_types.PlayerClass
type Character = character_types.Identity
export type ModelAttachOption = character_types.ModelAttachOption

--- Orientation angles are in DEGREES (they're easier to type out that way)
export type ModelMotorOffsetData = {
	position: Vector3?,
	orientation: Vector3?,
}

export type ItemModel = Model & {
	handle: BasePart,
}

export type ItemModelDefinition = {
	name: string,
	attach: ModelAttachOption,

	c0: ModelMotorOffsetData,
	c1: ModelMotorOffsetData,
}

export type ItemDefinition = {
	name: string,
	display_name: string,
	impl: string,

	inherits_from: string?,

	tags: {
		equippable: boolean?,
		unequippable: boolean?,
		always_active: boolean?,

		wearable: boolean?,
	},

	used_by_player_classes: {
		[PlayerClass]: true,
	}?,

	player_class_specific_inventory_slots: {
		[PlayerClass]: string,
	}?,

	default_inventory_slot: string,

	models: {
		default: ItemModelDefinition,
		[string]: ItemModelDefinition,
	}?,
}

export type ItemConstructorParams = {
	name: string,
	owner: any,
}

export type ItemActivationEvent = character_types.ItemActivationEvent
export type Identity = character_types.Item

return nil
