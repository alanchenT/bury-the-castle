local InputState = require("@Shared/Input/InputState")
local PlayerClass = require("@Shared/Character/Definitions/PlayerClass")

local p = require("@Network/Protocol")
local proxy = require("@Network/Proxy")
local i = require("@Core/Simulation/Interpolator")
local prediction = require("@Network/PredictionData")

local Charm = require("@Packages/Charm")

type Atom<T> = Charm.Atom<T>

export type PlayerClass = PlayerClass.PlayerClass
export type Team = "RED" | "BLUE" | "UNASSIGNED" | "NEUTRAL"

export type Value<T> = { Value: T }
export type Resolvable<T> = T | ((...any) -> T) | Value<T>

export type AnimatingRig = Model & {
	Humanoid: Humanoid & {
		Animator: Animator,
	},
}

export type Impl<T> = {
	new: (self: T) -> T,
}

export type Input = InputState.Input
export type InputInfoState = InputState.InputInfoState
export type InputInfo = InputState.InputInfo

export type ReliabilityType = "RELIABLE" | "UNRELIABLE"
export type Protocol<T = any> = p.Protocol<T>
export type Interpolator = i.Interpolator
export type PredictionData<T> = prediction.PredictionData<T>

export type Buffer = {
	Buffer: buffer,
	Cursor: number,
}

export type EffectData = {
	CFrame: CFrame?,
	Position: Vector3?,
	Scale: number?,
	Variant: number?,
	EntityId: number?,
}

export type Proxy = proxy.Proxy

export type EntityProtocol<T = any> = {
	Id: number,
	Protocol: Protocol<T>,
	Proxy: Proxy?,
}

export type ItemEntry = {
	Item: string,
	Quality: string,
	Id: number, -- Backpack ID, which increments after the player obtains an item
	CustomName: string?, -- Renamed items (max: 40 characters)
	CustomDescription: string?, -- Re-described items (max: 80 characters)
}

export type ItemQuery = {
	Item: string?,
	Quality: string?,
	Slot: string?,
	Class: PlayerClass?,
	Tags: { string }?,
	NameContainsText: string?,
}

export type PlayerData = {
	Credits: number, -- Main currency
	Experience: number,
	MaxItems: number, -- Backpack space
	Items: { [string]: ItemEntry }, -- Items in the backpack
	Loadouts: {
		[PlayerClass]: { { [string]: string } },
	},
	SelectedLoadouts: {
		[PlayerClass]: number,
	},
}

export type Entity<T = any> = {
	Id: number,
	CreationTime: number,

	ClassName: string,
	Classes: { [string]: true },

	IsLocal: boolean,

	Protocol: Protocol<T>,
	Proxy: Proxy?,
	Interpolator: Interpolator,
	PredictionData: PredictionData<T>?,

	PlayerId: number?, -- The player who "owns" the entity
	Player: Player?, -- Player Instance owner

	WorldModel: Model?,
	ScheduledForCleanup: Atom<boolean>?,

	Updated: boolean, -- Allows you to call Update on nested entities

	Init: (self: T) -> ()?, -- Like a shared constructor. The "new" constructor is SERVER-SIDE only for networked entities

	ClientUpdate: (self: T) -> ()?, -- Every frame

	Update: (self: T) -> (), -- Before replication
	PostUpdate: (self: T) -> (), -- Ater replication

	Destroy: (self: T) -> (),
}

export type EntityMetatable<T = any> = {
	__index: EntityMetatable<T>,

	ClassName: string,
	Classes: { [string]: true },

	IsLocal: boolean,

	Protocol: Protocol<T>,
	Proxy: Proxy?,
	Interpolator: Interpolator?,
	PredictionData: PredictionData<T>?,

	InstanceKeys: { [string]: true }?,

	Init: (self: T) -> ()?,

	Update: (self: T) -> (),
	PostUpdate: (self: T) -> (),

	Destroy: (self: T) -> (),
}

export type ProjectileModelDefinition = {
	Name: string,
	Scale: number?,
}

export type CustomPhysicalProperties = {
	Density: number,
	Elasticity: number,
	ElasticityWeight: number,
	Friction: number,
	FrictionWeight: number,
}

export type ProjectileDefinition = {
	DisplayName: string,
	WorldModel: ProjectileModelDefinition,
	CustomPhysicalProperties: CustomPhysicalProperties?,

	CollisionGroup: string?,
	GravityScale: number?,

	MaxTorque: number?,
}

return nil
