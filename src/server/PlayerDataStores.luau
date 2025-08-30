local Players = game:GetService("Players")

local Types = require("@Types")
local TableUtilities = require("@Utilities/TableUtilities")
local IdAllocator = require("@Utilities/IdAllocator")
local PlayerDataNetworking = require("@Core/PlayerDataNetworking")
local Lyra = require("@Packages/Lyra")

type PlayerData = Types.PlayerData
type IdAllocator = IdAllocator.IdAllocator

local STARTING_LOADOUTS = 6
local STARTING_MAX_ITEMS = 800
local MAX_ITEMS = 4000

local defaultItems: { [Types.PlayerClass]: { [string]: boolean } } = {
	Demoman = {
		Bomb = true,
		BouncyBomb = true,
		StickyBomb = true,
		MiniBomb = true,

		BoosterCharge = true,
		PrimerCharge = true,
		Balloon = true,
		EmbiggenerCharge = true,

		RightArm = true,
		LeftArm = true,
	},
}

local defaultLoadouts: { [Types.PlayerClass]: { [string]: string } } = {
	Demoman = {
		Primary = "RightArm",
		Secondary = "LeftArm",
		Bomb1 = "Bomb",
		Bomb2 = "BouncyBomb",
		Bomb3 = "StickyBomb",
		Bomb4 = "MiniBomb",
		Utility1 = "BoosterCharge",
		Utility2 = "PrimerCharge",
		Utility3 = "Balloon",
		Utility4 = "EmbiggenerCharge",
	},
}

local itemIdAllocators: { [Player]: IdAllocator } = {}

local function getItemIds(data: PlayerData, itemName: string, quality: string): { number }
	local validIds = {}

	for i, itemEntry in data.Items do
		if itemEntry.Item ~= itemName then
			continue
		end

		if itemEntry.Quality ~= quality then
			continue
		end

		table.insert(validIds, itemEntry.Id)
	end

	return validIds
end

local function createTemplate(): PlayerData
	local data = {
		Credits = 0,
		Experience = 0,
		MaxItems = STARTING_MAX_ITEMS,
		Items = {},
		Loadouts = {},
		SelectedLoadouts = {},
	}

	local items = data.Items

	for class, defaultItemsTable in defaultItems do
		for itemName in defaultItemsTable do
			local id = #items + 1
			table.insert(items, {
				Item = itemName,
				Quality = "Stock",
				Id = id,
			})
		end
	end

	-- Create 6 default loadouts (using all the same stock items)
	for class, defaultLoadout in defaultLoadouts do
		local playerLoadoutsForClass = {}

		local loadoutTemplate = {}
		for slotName, itemName in defaultLoadout do
			local ids = getItemIds(data, itemName, "Stock") -- Guaranteed to exist
			loadoutTemplate[slotName] = ids[1]
		end

		for i = 1, STARTING_LOADOUTS do
			table.insert(playerLoadoutsForClass, table.clone(loadoutTemplate))
			data.Loadouts[class] = playerLoadoutsForClass
		end

		data.SelectedLoadouts[class] = 1 -- Selected loadout is loadout #1 by default
	end

	return data
end

local function sendDeltasToClient(key: string, newData: PlayerData, oldData: PlayerData?): ()
	local player = Players:GetPlayerByUserId(tonumber(key) :: number)
	if not player then
		return
	end

	if oldData == nil then
		PlayerDataNetworking.Send(player, newData)
		return
	end

	PlayerDataNetworking.SendDeltas(player, newData, oldData)
end

local playerDataTemplate = createTemplate()

local playerStore = Lyra.createPlayerStore({
	name = "PlayerDataStore", -- To wipe, change this
	template = playerDataTemplate,
	schema = function(data)
		return true
	end,
	changedCallbacks = {
		sendDeltasToClient,
	},
} :: any)

-- Ensure data is saved when the game closes
game:BindToClose(function()
	playerStore:closeAsync()
end)

local PlayerDataStores = {}

function PlayerDataStores.Wipe(player: Player): ()
	playerStore:updateAsync(player, function(data: PlayerData)
		data.Credits = 0
		data.Experience = 0
		data.MaxItems = playerDataTemplate.MaxItems
		data.Items = TableUtilities.DeepCopy(playerDataTemplate.Items)
		data.Loadouts = TableUtilities.DeepCopy(playerDataTemplate.Loadouts)

		return true
	end)
end

function PlayerDataStores.Load(player: Player): ()
	playerStore:loadAsync(player)

	local data = playerStore:getAsync(player)
	itemIdAllocators[player] = IdAllocator.new(MAX_ITEMS, data.Items)

	task.delay(5, function()
		playerStore:updateAsync(player, function(data: PlayerData)
			data.Items[25] = {
				Id = 25,
				Item = "SingularityBomb",
				Quality = "Strange",
			}
			warn("ADDED COOL ITEM")
			return true
		end)
	end)
end

function PlayerDataStores.Unload(player: Player): ()
	playerStore:unloadAsync(player)

	itemIdAllocators[player] = nil
end

return PlayerDataStores
