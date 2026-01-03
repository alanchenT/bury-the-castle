local ReplicatedStorage = game:GetService("ReplicatedStorage")

local world = require("@engine/world")
local character_types = require("@entities/characters/types")

type Character = character_types.Identity

local local_character_id_event = ReplicatedStorage:FindFirstChild("local_character_id") :: RemoteEvent

local id = local_character_id_event.OnClientEvent:Wait()

local character = nil

-- Yield until the character gets set up locally
while character == nil do
	character = world.networked_entities[id]
	task.wait()
end

print(`[Local Character]: Our character ID is {id}`)

local function local_character(): Character
	return character :: any
end

return local_character
