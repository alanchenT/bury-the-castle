local Players = game:GetService("Players")

local run_context = require("@shared/run_context")
local types = require("./types")
local signal = require("@utils/signal")

type PlayerId = types.PlayerId

local PLAYER_ID_ATTRIBUTE_NAME = "id"

-- So that player IDs can be serialized with a u8
local MAX_PLAYERS = 255

-- Player IDs start from 1 and go to 255
local player_ids = table.create(MAX_PLAYERS) :: { PlayerId }
for i = MAX_PLAYERS, 1, -1 do
	table.insert(player_ids, i)
end

local registry = {} :: { [PlayerId]: Player }
local player_connected = signal()
local player_disconnected = signal()

local function player_added(player: Player)
	local id: PlayerId?

	if run_context.IS_SERVER then
		id = table.remove(player_ids)
		player:SetAttribute(PLAYER_ID_ATTRIBUTE_NAME, id)
	else
		id = player:GetAttribute(PLAYER_ID_ATTRIBUTE_NAME) :: PlayerId?
		-- Is this bad on the client?
		if id == nil then
			id = player:GetAttributeChangedSignal(PLAYER_ID_ATTRIBUTE_NAME):Wait()
		end
	end

	registry[id] = player

	player_connected:fire(player)
end

for i, player in Players:GetPlayers() do
	player_added(player)
end
Players.PlayerAdded:Connect(player_added)

Players.PlayerRemoving:Connect(function(player: Player)
	local player_id = player:GetAttribute(PLAYER_ID_ATTRIBUTE_NAME) :: PlayerId

	registry[player_id] = nil
	table.insert(player_ids, player_id)

	player_disconnected:fire(player)
end)

local player_registry = {
	registry = registry,
	player_connected = player_connected,
	player_disconnected = player_disconnected,
}

function player_registry.get_player_id(player: Player?): PlayerId
	if player == nil then
		return 0
	end

	return player:GetAttribute(PLAYER_ID_ATTRIBUTE_NAME) :: PlayerId
end

function player_registry.from_player_id(player_id: PlayerId): Player
	return registry[player_id]
end

return player_registry
