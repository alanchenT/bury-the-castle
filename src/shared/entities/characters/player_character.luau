--[[
	Player characters will rely on Roblox's server authority
]]
local engine = require("@engine")
local dt = engine.dt
local players = engine.players
local player_records = require("@engine/server/player_records")

local character = require("./character")

type Character = character.Identity
type PlayerRecord = player_records.Identity

local player_character = {
	class_name = "player_character",

	is_a = {
		character = true,
	},

	data_table = character.data_table,
}
player_character.__index = player_character

export type Identity = setmetatable<Character & {
	player_instance: Player,
	player_record: PlayerRecord,
}, typeof(player_character)>

function player_character.new(): Identity
	local self = setmetatable(character.new(), player_character) :: Identity

	-- Since we'll be using Roblox physics, we won't interpolate on the client
	self.model.should_interpolate = false

	return self
end

function player_character.set_player(self: Identity, player: Player)
	local player_id = players.get_player_id(player)

	self.owned_by = player_id
	self.player_instance = player
	self.player_record = player_records.from_player_id(player_id)
end

function player_character.init(self: Identity)
	character.init(self)

	if engine.IS_CLIENT then
		self.player_instance = players.from_player_id(self.owned_by)

		if self.owned_by == engine.local_player_id then
			self.input_state = engine.local_input_state
			character.init_input_state(self)
		end
	end

	character.load_model(self, self.player_instance.Character :: Model)
end

function player_character.apply_inputs(self: Identity)
	for i, command in self.player_record.processed_commands do
		self.input_state:set_inputs(command.inputs)
	end

	self.input_state:update()
end

function player_character.update(self: Identity)
	character.update(self)
	self:apply_inputs()
	self.look_vector = self.player_record:look_vector()
end

function player_character.client_update(self: Identity)
	character.client_update(self)
	if self.owned_by == engine.local_player_id then
		self.look_vector = workspace.CurrentCamera.CFrame.LookVector
	end
end

function player_character.destroy(self: Identity)
	character.destroy(self)
end

player_character.add_item = character.add_item

return player_character
