local p = require("@Network/Protocol")

type Protocol<T = any> = p.Protocol<T>

export type Buffer = {
	Buffer: buffer,
	Cursor: number,
}

export type Entity<T = any> = {
	Id: number,

	ClassName: string,
	IsLocal: boolean,

	Protocol: Protocol<T>,

	Update: (self: T) -> (),
	PostUpdate: (self: T) -> (),

	Destroy: (self: T) -> (),
}

export type EntityMetatable<T = any> = {
	__index: EntityMetatable<T>,

	ClassName: string,
	IsLocal: boolean,

	Protocol: Protocol<T>,

	Update: (self: T) -> (),
	PostUpdate: (self: T) -> (),

	Destroy: (self: T) -> (),
}

export type DEntity<T = any> = setmetatable<{
	Id: number,
}, EntityMetatable>

return nil
