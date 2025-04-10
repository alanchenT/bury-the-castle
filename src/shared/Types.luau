local InputState = require("@Shared/Input/InputState")

local p = require("@Network/Protocol")
local i = require("@Core/Simulation/Interpolator")

export type Input = InputState.Input
export type InputInfoState = InputState.InputInfoState
export type InputInfo = InputState.InputInfo

export type ReliabilityType = "RELIABLE" | "UNRELIABLE"
export type Protocol<T = any> = p.Protocol<T>
export type Interpolator = i.Interpolator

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

export type Entity<T = any> = {
	Id: number,

	ClassName: string,
	IsLocal: boolean,

	Protocol: Protocol<T>,
	Interpolator: Interpolator,

	Updated: boolean, -- Allows you to call Update on nested entities

	Init: (self: T) -> ()?,

	ClientUpdate: (self: T) -> ()?, -- Every frame

	Update: (self: T) -> (), -- Before replication
	PostUpdate: (self: T) -> (), -- Ater replication

	Destroy: (self: T) -> (),
}

export type EntityMetatable<T = any> = {
	__index: EntityMetatable<T>,

	ClassName: string,
	IsLocal: boolean,

	Protocol: Protocol<T>,
	Interpolator: Interpolator,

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
	Model: ProjectileModelDefinition,
	CustomPhysicalProperties: CustomPhysicalProperties?,

	CollisionGroup: string?,
	GravityScale: number?,

	MaxTorque: number?,
}

-- TODO
export type DEntity<T = any> = setmetatable<{
	Id: number,
}, EntityMetatable>

return nil
