local RunService = game:GetService("RunService")

local IS_CLIENT = RunService:IsClient()

local Types = require("@Types")
local InputState = require("@Shared/Input/InputState")
local ItemSchema = require("@Shared/Items/ItemSchema")
local Entity = require("@Core/Simulation/Entity")
local Simulation = require("@Core/Simulation/Simulation")
local PlayerClass = require("./Definitions/PlayerClass")
local Inventory = require("./Inventory")

local p = require("@Network/Protocol")
local i = require("@Core/Simulation/Interpolator")

type InputState = InputState.InputState
type PlayerRecord = Simulation.PlayerRecord
type PlayerClass = PlayerClass.PlayerClass
type Inventory = Inventory.Inventory

local protocol = p.build(p.table({
	PlayerId = p.u8,
	PlayerClass = p.keys(PlayerClass),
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
	PlayerId: number,
	PlayerRecord: PlayerRecord?,
	PlayerClass: PlayerClass,

	Inventory: Inventory,

	Position: Vector3,
}

type Metatable = {
	__index: typeof(Character),
}

export type Character = setmetatable<Fields, Metatable>

function Character.SetPlayerClass(self: Character, class: PlayerClass): () end

function Character.AddItem(self: Character): () end

function Character.Init(self: Character): ()
	if IS_CLIENT then -- Set local player record
		self.PlayerRecord = Simulation.GetPlayerRecord()
	end
end

function Character.ClientUpdate(self: Character): ()
	-- We do not update the input state here. Client simulation does that for us.
	if Simulation.IsOwnedByPlayer(self) then
		return
	end
end

function Character.Update(self: Character): ()
	-- Apply commands
	local playerRecord = self.PlayerRecord
	if playerRecord then
		for i, command in playerRecord.CommandQueue do
			-- Apply inputs
			self.InputState:SetStates(command.Inputs)
		end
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
		PlayerId = if playerRecord then playerRecord.PlayerId else -1,
		PlayerRecord = playerRecord,
		PlayerClass = "None",

		Position = Vector3.zero,

		Inventory = Inventory.new(),
	} :: Fields
	setmetatable(self, Character)

	if playerRecord then
		playerRecord.InputState = self.InputState
	end

	return self
end

return {
	new = new,
}
