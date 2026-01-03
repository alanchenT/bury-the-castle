local engine = require("@engine")
local player_classes = require("@self/definitions/player_classes")
local signal = require("@utils/signal")

local charm = require("@pkg/charm")

type Input = engine.Input
type InputEvent = engine.InputEvent
type InputState = engine.InputState
type PlayerId = engine.PlayerId
type WorldModel = engine.WorldModel
type Atom<T> = charm.Atom<T>
type Signal<T> = signal.Identity<T>
export type PlayerClass = player_classes.PlayerClass

export type PlayerClassDefinition = {
	health: number,
	max_health: number,

	inventory_slots: {
		[string]: Input,
	},

	models: {
		default: CharacterModelDefinition,
		[string]: string | CharacterModelDefinition,
	}?,
}

-- Item interface defined here to avoid circular dependency
-- Also, items are FOR characters, so it makes sense to put them here
export type ItemActivationEvent = {
	item: Item,
	input_event: InputEvent,
	is_active: boolean,
}

export type ModelAttachOption = "right_hand" | "left_hand" | "torso"
export type Item = engine.Entity & {
	name: string,
	owner: Identity?,
	owned_by: PlayerId?,

	is_active: boolean,
	has_model: boolean,
	model: WorldModel,
	model_attach: ModelAttachOption,

	on_input: Signal<InputEvent>,
	on_other_item_set_active: Signal<ItemActivationEvent>,
	on_set_active: Signal<ItemActivationEvent>,
}

export type SlotName = string
export type InventorySlot = {
	name: SlotName,
	input: Input,

	item: Item?,
}

export type Inventory = { [SlotName]: InventorySlot }

export type CharacterModelDefinition = {
	name: string,
	appearance_id: number?,
	scale: number?,
}

export type CharacterDefinition = {
	name: string,
	impl: string,

	inherits_from: string?,

	health: number,
	max_health: number,

	player_class: PlayerClass?,

	inventory_slots: {
		[SlotName]: engine.Input,
	},

	models: {
		default: CharacterModelDefinition,
		[string]: string | CharacterModelDefinition,
	},
}

export type Identity = engine.Entity & {
	name: string,

	health: Atom<number>,
	max_health: Atom<number>,
	player_class: Atom<PlayerClass>,
	died: Signal<nil>,

	model: WorldModel,

	input_state: InputState,

	inventory: Inventory,

	cframe: CFrame,
	look_vector: Vector3,

	player_record: engine.PlayerRecord?,
}

return nil
