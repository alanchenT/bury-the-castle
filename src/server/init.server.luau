local RunService = game:GetService("RunService")
local Players = game:GetService("Players")

local Types = require("@Types")
local Simulation = require("@Core/Simulation/Simulation")
local Server = require("@Core/Simulation/Server")
local Network = require("@Network/Network")

local ItemSchema = require("@Shared/Items/ItemSchema")

local Bomb = require("@Shared/Bombs/Bomb")
local Character = require("@Shared/Character/Character")

local demomanLoadout = {
	Primary = "DemomanRightArm",
	Secondary = "DemomanLeftArm",
}

local function setClassDemoman(player: Player): ()
	local definition = ItemSchema.Definitions.DemomanRightArm
end

Players.PlayerAdded:Connect(function(player: Player)
	Server.PlayerAdded(player)
	local character = Character.new(player)
	Simulation.Insert(character)
end)

Players.PlayerRemoving:Connect(function(player: Player)
	Server.PlayerRemoving(player)
end)

task.wait(3)
local bomb = Bomb.new({ Name = "BouncyBomb" })

Simulation.Insert(bomb)
bomb:SetPosition(Vector3.new(-186.703, 41.243, -40.934))

print("Hello world, from server!")
