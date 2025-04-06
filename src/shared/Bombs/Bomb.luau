local Types = require("@Types")
local Globals = require("@Shared/Globals")
local Definitions = require("./Definitions")
local Entity = require("@Core/Simulation/Entity")

local p = require("@Network/Protocol")

type Protocol<T = any> = p.Protocol<T>

local protocol = p.build(p.table({
	Name = p.keys(Definitions),
	Fuse = p.f16,
	CFrame = p.cframe,
})) :: Protocol

local Bomb = {
	ClassName = "Bomb",
	IsLocal = false,

	Protocol = protocol,
}
Bomb.__index = Bomb

type Fields = {
	Id: number,

	Model: Model,

	Name: string,
	Fuse: number,
	CFrame: CFrame,
}

type Metatable = {
	__index: typeof(Bomb),
}

export type Bomb = setmetatable<Fields, Metatable>

function Bomb.Update(self: Bomb): ()
	--self.CFrame = self.Model:GetPivot()

	self.Fuse -= Globals.DELTA_TIME
end

function Bomb.PostUpdate(self: Bomb): () end

function Bomb.Destroy(self: Bomb): () end

Entity.RegisterClass(Bomb)

local function new(): Bomb
	local self = {
		Id = -1,

		Model = Instance.new("Model"),

		Name = "Bomb",
		Fuse = 4,
		CFrame = CFrame.new(),
	}
	setmetatable(self, Bomb)

	return self
end

return {
	new = new,
}
