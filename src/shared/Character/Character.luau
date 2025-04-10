local Types = require("@Types")
local InputState = require("@Shared/Input/InputState")
local Entity = require("@Core/Simulation/Entity")
local Simulation = require("@Core/Simulation/Simulation")

local p = require("@Network/Protocol")
local i = require("@Core/Simulation/Interpolator")

type InputState = InputState.InputState
type PlayerRecord = Simulation.PlayerRecord

local protocol = p.build(p.table({
	Position = p.vector3,
}))

local interpolator = i.build({
	Position = i.lerp,
}, {
	WorldModel = true,
})

local Character = {
	ClassName = "Character",
	IsLocal = false,

	Protocol = protocol,
	Interpolator = interpolator,
}
Character.__index = Character

type Fields = {
	WorldModel: Model?,
	InputState: InputState,
	PlayerRecord: PlayerRecord?,

	Position: Vector3,
}

type Metatable = {
	__index: typeof(Character),
}

export type Character = setmetatable<Fields, Metatable>

function Character.Init(self: Character): () end

function Character.ClientUpdate(self: Character): () end

function Character.Update(self: Character): ()
	-- Apply commands
	local playerRecord = self.PlayerRecord
	if playerRecord then
	end

	self.InputState:Update()
end

function Character.PostUpdate(self: Character): ()
	return
end

function Character.Destroy(self: Character): ()
	return
end

Entity.RegisterClass(Character)

local function new(player: Player?): Character
	local playerRecord = if player then Simulation.GetPlayerRecord(player) else nil

	local self = {
		InputState = InputState.new(),
		PlayerRecord = playerRecord,

		Position = Vector3.zero,
	} :: Fields
	setmetatable(self, Character)

	return self
end

return {
	new = new,
}
