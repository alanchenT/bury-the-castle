require("@shared/init_entities")
local engine = require("@engine")
local players = engine.players
local player_records = require("@engine/server/player_records")

local bomb = require("@entities/projectiles/impl/bomb")

local character = require("@entities/characters/character")
local player_character = require("@entities/characters/player_character")

type PlayerRecord = player_records.Identity

-- local new_bomb = bomb.new()
-- new_bomb.name = "bomb"
-- new_bomb.cframe = CFrame.new(0, 50, 0)

-- engine.insert(new_bomb)

local character_registry = {}

local function player_added(player: PlayerRecord)
	local instance = player.player_instance :: Player

	local char = player_character.new()
	char:set_player(instance)
	char.player_class("demoman")
	char:add_item("demoman_right_arm")
	char:add_item("bomb", "bomb_1")
	char:add_item("square_bomb", "bomb_2")
	char:add_item("bouncy_bomb", "bomb_3")
	char:add_item("mini_bomb", "bomb_4")

	character_registry[instance] = char

	if instance.Character then
		engine.insert(char)
	else
		instance.CharacterAdded:Once(function(character: Model)
			engine.insert(char)
		end)
	end
end

for id, player_record in player_records.records do
	player_added(player_record)
end
player_records.record_created:connect(player_added)

players.player_disconnected:connect(function(player: Player)
	engine.destroy(character_registry[player])
	character_registry[player] = nil
end)
