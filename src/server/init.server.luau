local RunService = game:GetService("RunService")
local Players = game:GetService("Players")

local AssetManager = require("@Shared/Assets/AssetManager")

local Types = require("@Types")
local Simulation = require("@Core/Simulation/Simulation")
local Server = require("@Core/Simulation/Server")

local Network = require("@Network/Network")
local ConVar = require("@Shared/ConVar")
local GameEventTracker = require("@Core/Game/GameEventTracker")

local ItemSchema = require("@Shared/Items/ItemSchema")
local BaseItem = require("@Shared/Items/BaseItem")

local Base = require("@Core/Game/Base")
local Character = require("@Shared/Character/Character")
local Projectile = require("@Shared/Projectiles/Projectile")
local Pickup = require("@Shared/Maps/Pickups/Pickup")
local Trigger = require("@Shared/Maps/Triggers/Trigger")

local PlayerDataStores = require("@Server/PlayerDataStores")

local function createBases(): ()
	local redModel = workspace:WaitForChild("RedBase") :: Model

	local base = Base.new(redModel)
	base.Team = "RED"

	Simulation.Insert(base)

	local blueModel = workspace:WaitForChild("BlueBase") :: Model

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

local playerRegistry: { [Player]: {
	Character: Character.Character,
} } = {}

local function killCharacter(character: Character.Character): ()
	GameEventTracker.Damage({
		Target = character,
		DamageProperties = {
			BaseDamage = 100000,
			DamageType = { BYPASS = 1 },
		},
		KnockbackProperties = {
			BaseValue = 0,
		},
		KillTypes = { "Suicide" },
		DeathEffectName = "RagdollStiff",
	})
end

local function getLoadoutItems(player: Player): { [string]: string }
	local character = playerRegistry[player].Character
	local characterItems = {}

	local playerClass = character.PlayerClass()

	local dataStore = PlayerDataStores.Get(player)
	local selectedLoadoutId = dataStore.SelectedLoadouts[playerClass]
	local loadout = dataStore.Loadouts[playerClass][selectedLoadoutId]

	for slotName, itemId in loadout do
		local itemEntry = dataStore.Items[itemId]
		if not itemEntry then
			continue
		end

		characterItems[slotName] = itemEntry.Item
	end

	return characterItems
end

local function giveItems(player: Player): ()
	local character = playerRegistry[player].Character
	local class = character.PlayerClass()

	if class == "Alchemist" then
		character:SetItems({
			Primary = "AlchemistBow",
		})
	elseif class == "Demoman" then
		character:SetItems(getLoadoutItems(player)) -- TODO: This is the rest of the function body
	end
end

local function setPlayerClass(player: Player, class: Types.PlayerClass): boolean
	local character = playerRegistry[player].Character

	if not character:IsDead() then
		-- Check if we're in a spawn room
		killCharacter(character)
	end

	-- TODO: Check if the player can even play as the class

	character:SetPlayerClass(class)

	giveItems(player)

	return true
end

Network.BindRequest("ChangeClass", function(player: Player, requestedClass: Types.PlayerClass)
	if requestedClass == "None" then
		warn("Somehow this guy requested to play the None class")
		return false
	end

	return setPlayerClass(player, requestedClass)
end)

Network.BindRequest("ChangeSelectedLoadout", function(player: Player, class: Types.PlayerClass, loadoutId: number)
	return PlayerDataStores.SetSelectedLoadout(player, class, loadoutId)
end)

Network.BindRequest(
	"EditLoadout",
	function(player: Player, class: Types.PlayerClass, loadoutId: number, slot: string, newItemId: string)
		return PlayerDataStores.EditLoadoutSlot(player, class, loadoutId, slot, newItemId)
	end
)

local function playerAdded(player: Player): ()
	PlayerDataStores.Load(player)

	Server.PlayerAdded(player)
	local character = Character.new(player)
	Simulation.Insert(character)

	playerRegistry[player] = {
		Character = character,
	}

	setPlayerClass(player, "Demoman")

	if player.Character then
		character:SetWorldModel(player.Character)
		character:Spawn()
	end

	character.Died:Connect(function()
		task.delay(3, function()
			giveItems(player)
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

-- Studio only
for i, player in Players:GetPlayers() do
	playerAdded(player)
end

Players.PlayerAdded:Connect(function(player: Player)
	playerAdded(player)
end)

Players.PlayerRemoving:Connect(function(player: Player)
	Server.PlayerRemoving(player)

	local entry = playerRegistry[player]
	Simulation.Remove(entry.Character)
	playerRegistry[player] = nil

	PlayerDataStores.Unload(player)
end)

Simulation.Init()

local SpawnRegion = require("@Core/Game/SpawnRegion")
local testSpawn = SpawnRegion.new({
	WorldModel = workspace:WaitForChild("Spawn"),
	Team = "UNASSIGNED",
})

createBases()

task.wait(3)
local dummy = workspace:WaitForChild("Jim") :: Model
local character = Character.new()

character:SetPlayerClass("Demoman")
character:SetItems({
	Primary = "LeftArm",
	Secondary = "RightArm",
	Bomb1 = "StickyBomb",
	Bomb2 = "SingularityBomb",
	Bomb3 = "ClusterBomb",
	Bomb4 = "BouncyBomb",
	Utility1 = "BoosterCharge",
	Utility2 = "PrimerCharge",
	Utility3 = "Balloon",
	Utility4 = "EmbiggenerCharge",
})

local SPAWN_NPCS = true

if SPAWN_NPCS then
	Simulation.Insert(character)
	character:SetWorldModel(dummy)
	character:Spawn()

	character.Values.MaxHealth(500000)
	character.Values.Health(500000)

	task.delay(3, function()
		character.InputState:Press("F")
		character.InputState:Hold("MOUSE1")
		character.InputState:Hold("MOUSE2")

		character.Died:Connect(function()
			task.delay(3, function()
				character:Spawn()
				task.wait(1)
				character.InputState:Press("F")
			end)
		end)
	end)
end

local function spawnDummy(position: Vector3)
	local rig = workspace:WaitForChild("Rig"):Clone() :: Model
	local character = Character.new()

	Simulation.Insert(character)
	character:SetWorldModel(rig)
	character.ValueOverrides = {
		MaxHealth = 300,
		Health = 300,
	}
	character:Spawn(testSpawn:GetRandomSpawnCFrame(rig))

	character.Died:Connect(function()
		task.delay(1, function()
			character:Spawn(testSpawn:GetRandomSpawnCFrame(rig))
		end)
	end)
end
spawnDummy(Vector3.new(50, 10, -50))
spawnDummy(Vector3.new(60, 10, -50))

local Agent = require("@Core/Goap/Agent")

local function spawnKillerDummy(position: CFrame)
	local rig = workspace:WaitForChild("Rig"):Clone() :: Model
	local character = Character.new()

	Simulation.Insert(character)
	character:SetWorldModel(rig)
	character.ValueOverrides = {
		MaxHealth = 200,
		Health = 200,
	}
	character:SetPlayerClass("Demoman")
	character:SetItems({
		Primary = "LeftArm",
		Secondary = "RightArm",
		Bomb1 = "StickyBomb",
		Bomb2 = "FloatingBomb",
		Bomb3 = "SquareBomb",
		Bomb4 = "BouncyBomb",
		Utility1 = "BoosterCharge",
		Utility2 = "PrimerCharge",
		Utility3 = "Balloon",
		Utility4 = "EmbiggenerCharge",
	})
	character:Spawn(position)

	character.InputState:Press("4", 1)
	character.InputState:Hold("MOUSE1")
	character.InputState:Hold("MOUSE2")

	character.Died:Connect(function()
		task.delay(1, function()
			character:Spawn(position)
			character.InputState:Press("4", 1)
		end)
	end)

	local agent = Agent.new({
		Entity = character,
	}) :: Agent.Agent<Character.Character>

	agent:DefineBlackboardStates({
		Target = {},
	})
end

if SPAWN_NPCS then
	spawnKillerDummy(CFrame.new(70, 10, -50))
end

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
