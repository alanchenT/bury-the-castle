local p = require("@Network/Protocol")
local i = require("@Core/Simulation/Interpolator")

type Protocol<T = any> = p.Protocol<T>
type Interpolator = i.Interpolator

export type Buffer = {
	Buffer: buffer,
	Cursor: number,
}

export type Entity<T = any> = {
	Id: number,

	ClassName: string,
	IsLocal: boolean,

	Protocol: Protocol<T>,
	Interpolator: Interpolator,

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

export type DEntity<T = any> = setmetatable<{
	Id: number,
}, EntityMetatable>

return nil
