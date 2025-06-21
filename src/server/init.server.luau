local RunService = game:GetService("RunService")
local Players = game:GetService("Players")

local AssetManager = require("@Shared/Assets/AssetManager")

local Types = require("@Types")
local Simulation = require("@Core/Simulation/Simulation")
local Server = require("@Core/Simulation/Server")
local Network = require("@Network/Network")

local ItemSchema = require("@Shared/Items/ItemSchema")
local BaseItem = require("@Shared/Items/BaseItem")

local Base = require("@Core/Game/Base")
local Character = require("@Shared/Character/Character")
local Projectile = require("@Shared/Projectiles/Projectile")
local Pickup = require("@Shared/Maps/Pickups/Pickup")
local Trigger = require("@Shared/Maps/Triggers/Trigger")

local demomanItems = { "RightArm", "LeftArm" }

local demomanLoadout = {
	StickyBomb = "Bomb1",
	SingularityBomb = "Bomb2",
	MagneticBomb = "Bomb3",
	ClusterBomb = "Bomb4",
	BoosterCharge = "Utility1",
	PrimerCharge = "Utility2",
	Balloon = "Utility3",
	EmbiggenerCharge = "Utility4",
} :: { [string]: string }

local function setClassDemoman(character: Character.Character): ()
	character:SetPlayerClass("Demoman")

	for i, itemName in demomanItems do
		local item = BaseItem.new(ItemSchema.Definitions[itemName])
		character:AddItem(item)
	end

	for bombName, slot in demomanLoadout do
		local item = BaseItem.new(ItemSchema.Definitions[bombName])
		character:AddItem(item, slot)
	end
end

local function createBases(): ()
	local redModel = workspace:FindFirstChild("RedBase") :: Model

	local base = Base.new(redModel)
	base.Team = "RED"

	Simulation.Insert(base)

	local blueModel = workspace:FindFirstChild("BlueBase") :: Model

	base = Base.new(blueModel)
	base.Team = "BLUE"

	Simulation.Insert(base)

	local pickup = Pickup.new({
		Type = "Health",
		Size = "Medium",
	})
	pickup:SetPosition(Vector3.new(20.82, 1.5, -81.04))
	Simulation.Insert(pickup)

	local pickup2 = Pickup.new({
		Type = "Health",
		Size = "Large",
	})
	pickup2:SetPosition(Vector3.new(20.82, 1.5, -86.04))
	Simulation.Insert(pickup2)

	local pickup3 = Pickup.new({
		Type = "Health",
		Size = "Small",
	})
	pickup3:SetPosition(Vector3.new(20.82, 1.5, -91.04))
	Simulation.Insert(pickup3)
end

local function playerAdded(player: Player): ()
	Server.PlayerAdded(player)
	local character = Character.new(player)
	Simulation.Insert(character)

	setClassDemoman(character)

	if player.Character then
		character:SetWorldModel(player.Character)
		character:Spawn()
	end

	character.Died:Connect(function()
		task.delay(3, function()
			warn("RESPAWNING US")
			character:Respawn()
		end)
	end)

	player.CharacterAdded:Connect(function(model: Model)
		if model:IsAncestorOf(workspace) then
			character:SetWorldModel(model)
			character:Spawn()
		else -- Only for Studio
			model.AncestryChanged:Once(function(child: Instance, parent: Instance?)
				if parent == workspace then
					character:SetWorldModel(model)
					character:Spawn()
				end
			end)
		end
	end)
end

for i, player in Players:GetPlayers() do
	playerAdded(player)
end

Players.PlayerAdded:Connect(function(player: Player)
	playerAdded(player)
end)

Players.PlayerRemoving:Connect(function(player: Player)
	Server.PlayerRemoving(player)
end)

Simulation.Init()

createBases()

local dummy = workspace:WaitForChild("Jim") :: Model
local character = Character.new()
Simulation.Insert(character)
character:SetPlayerClass("Demoman")
character:SetWorldModel(dummy)
character:Spawn()
setClassDemoman(character)

character.InputState:Press("1")
character.InputState:Hold("MOUSE1")
character.InputState:Hold("MOUSE2")

character.Died:Connect(function()
	task.delay(3, function()
		character:Spawn()
		character.InputState:Press("2")
	end)
end)

--[[
local bomb = Bomb.new({ Name = "BouncyBomb" })

Simulation.Insert(bomb)
bomb:SetPosition(Vector3.new(-186.703, 41.243, -40.934))

do
	local b = Bomb.new({ Name = "BouncyBomb" })

	Simulation.Insert(b)
	b.Fuse = 1000000
	b.PrimaryPart.Anchored = true
	b:SetPosition(Vector3.new(26.968, 6.435, -71.256))
end
]]
