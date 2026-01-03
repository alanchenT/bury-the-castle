local ReplicatedStorage = game:GetService("ReplicatedStorage")

require("@shared/init_entities")
local engine = require("@engine")
local players = engine.players
local player_records = require("@engine/server/player_records")

local bomb = require("@entities/projectiles/impl/bomb")

local character = require("@entities/characters/character")
local npc = require("@entities/characters/npc")

type PlayerRecord = player_records.Identity

-- local new_bomb = bomb.new()
-- new_bomb.name = "bomb"
-- new_bomb.cframe = CFrame.new(0, 50, 0)

-- engine.insert(new_bomb)

local local_character_id_event = ReplicatedStorage:FindFirstChild("local_character_id") :: RemoteEvent

local character_registry = {}

local function give_items(char: character.Identity)
	character.add_item(char, "demoman_right_arm")
	character.add_item(char, "demoman_left_arm")
	character.add_item(char, "bomb", "bomb_1")
	character.add_item(char, "square_bomb", "bomb_2")
	character.add_item(char, "bouncy_bomb", "bomb_3")
	character.add_item(char, "mini_bomb", "bomb_4")
	character.add_item(char, "primer_charge", "utility_1")
end

local function player_added(player: PlayerRecord)
	local instance = player.player_instance :: Player

	local char = npc.new()
	character.set_player(char, instance)
	char.player_class("demoman")

	character_registry[instance] = char

	local id = engine.insert(char)
	local_character_id_event:FireClient(instance, id)

	give_items(char)

	char.died:connect(function()
		task.delay(3, function()
			character.spawn(char)
		end)
	end)
end

for id, player_record in player_records.records do
	player_added(player_record)
end
player_records.record_created:connect(player_added)

players.player_disconnected:connect(function(player: Player)
	engine.destroy(character_registry[player])
	character_registry[player] = nil
end)

task.delay(3, function()
	local new_npc = npc.new()
	new_npc.name = "dummy"

	engine.insert(new_npc)
	character.spawn(new_npc)
end)
