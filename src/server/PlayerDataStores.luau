local Players = game:GetService("Players")

local Types = require("@Types")
local TableUtilities = require("@Utilities/TableUtilities")
local IdAllocator = require("@Utilities/IdAllocator")
local ItemSchema = require("@Shared/Items/ItemSchema")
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

local function getItemIds(
	data: PlayerData,
	query: {
		Item: string?,
		Quality: string?,
		Slot: string?,
		Class: Types.PlayerClass?,
		Tags: { string }?,
	}
): { string }
	local validIds = {}

	for i, itemEntry in data.Items do
		local itemName = itemEntry.Item
		if itemName ~= query.Item then
			continue
		end

		if query.Quality and itemEntry.Quality ~= query.Quality then
			continue
		end

		local itemSchemaEntry = ItemSchema.Definitions[itemName]

		-- Is this weapon usable by the class? If no classes are defined in the item schema entry, yes.
		if query.Class and (itemSchemaEntry.UsedByClasses and not itemSchemaEntry.UsedByClasses[query.Class]) then
			continue
		end

		-- Matching default inventory slot?
		if query.Slot and not query.Class and itemSchemaEntry.DefaultInventorySlot ~= query.Slot then
			continue
		end

		-- Yeah, this one's fucked
		if
			query.Slot
			and query.Class
			and (
				itemSchemaEntry.ClassSpecificInventorySlots
				and (
					not itemSchemaEntry.ClassSpecificInventorySlots[query.Class]
					or itemSchemaEntry.ClassSpecificInventorySlots[query.Class] ~= query.Slot
				)
			)
		then
			continue
		end

		-- Does the schema entry contain all requested tags?
		if query.Tags then
			local definedTags = itemSchemaEntry.Tags
			local passed = true

			for i, tagToCheck in query.Tags do
				if not definedTags[tagToCheck] then
					passed = false
					break
				end
			end

			if not passed then
				continue
			end
		end

		table.insert(validIds, i)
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

	local currentIndex = 0
	for class, defaultItemsTable in defaultItems do
		for itemName in defaultItemsTable do
			currentIndex += 1
			local stringId = tostring(currentIndex)

			items[stringId] = {
				Item = itemName,
				Quality = "Stock",
				Id = currentIndex,
			}
		end
	end

	-- Create 6 default loadouts (using all the same stock items)
	for class, defaultLoadout in defaultLoadouts do
		local playerLoadoutsForClass = {}

		local loadoutTemplate = {}
		for slotName, itemName in defaultLoadout do
			local ids = getItemIds(data, {
				Item = itemName,
				Quality = "Stock",
			})
			loadoutTemplate[slotName] = ids[1] -- Get the first one for now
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
		-- Must reset ID allocator
		local allocator = itemIdAllocators[player]
		if allocator then
			for id in data.Items do
				allocator:Return(tonumber(id) :: number)
			end

			for id in playerDataTemplate.Items do
				allocator:Get()
			end
		end

		data.Credits = 0
		data.Experience = 0
		data.MaxItems = playerDataTemplate.MaxItems
		data.Items = TableUtilities.DeepCopy(playerDataTemplate.Items)
		data.Loadouts = TableUtilities.DeepCopy(playerDataTemplate.Loadouts)
		data.SelectedLoadouts = TableUtilities.DeepCopy(playerDataTemplate.SelectedLoadouts)

		return true
	end)
end

function PlayerDataStores.Get(player: Player): PlayerData
	return playerStore:getAsync(player)
end

function PlayerDataStores.SetSelectedLoadout(player: Player, class: Types.PlayerClass, loadoutId: number)
	local success = playerStore:updateAsync(player, function(data: PlayerData)
		data.SelectedLoadouts[class] = loadoutId
		return true
	end)

	return success
end

function PlayerDataStores.EditLoadoutSlot(
	player: Player,
	class: Types.PlayerClass,
	loadoutId: number,
	slot: string,
	newItemId: string
): boolean
	local success = playerStore:updateAsync(player, function(data: PlayerData)
		local loadout = data.Loadouts[class][loadoutId]

		local currentId = loadout[slot]

		local currentItemsInLoadout = {}
		for itemId, slotName in loadout do
			currentItemsInLoadout[itemId] = slotName
		end

		-- The item we're trying to equip in this slot is already equipped in another slot... swap!
		local alreadyEquippedSlot = currentItemsInLoadout[newItemId]
		if alreadyEquippedSlot then
			loadout[alreadyEquippedSlot] = currentId
			loadout[slot] = newItemId
			return true
		end

		loadout[slot] = newItemId

		return true
	end)

	return success
end

-- TODO: Error codes
function PlayerDataStores.AddItem(player: Player, itemInfo: { Item: string, Quality: string }): boolean
	local allocator = itemIdAllocators[player]
	local id = allocator:Peek()
	if not id then -- No ID available -- this is bad!
		return false
	end

	local success = playerStore:updateAsync(player, function(data: PlayerData)
		data.Items[tostring(id)] = {
			Item = itemInfo.Item,
			Quality = itemInfo.Quality,
			Id = id,
		}

		return true
	end)

	return success
end

function PlayerDataStores.EditItem(player: Player, itemEdits: any): boolean
	return true
end

-- TODO: Error codes
function PlayerDataStores.RemoveItem(player: Player, id: number, forceRemove: true?): boolean
	local allocator = itemIdAllocators[player]
	if allocator:IsFree(id) then
		return false
	end

	local stringId = tostring(id)

	local success = playerStore:updateAsync(player, function(data: PlayerData)
		local entry = data.Items[stringId]

		-- Can't remove stock items
		if entry.Quality == "Stock" and not forceRemove then
			return false
		end

		data.Items[stringId] = nil

		-- Replace all instances of the item in loadouts with stock items (holy jesus!)
		for class, classLoadouts in data.Loadouts do
			for i, loadout in classLoadouts do
				local usedIds: { [string]: string } = {}

				for slotName, itemId in loadout do
					usedIds[itemId] = slotName
				end

				local usedSlot = usedIds[stringId]
				if not usedSlot then
					continue
				end

				local replacementIds = getItemIds(data, {
					Class = class,
					Quality = "Stock",
					Slot = usedSlot,
				})

				loadout[usedSlot] = nil

				-- Pick first stock item that's unused
				for i, candidateId in replacementIds do
					if not usedIds[candidateId] then
						loadout[usedSlot] = candidateId
					end
				end
			end
		end

		allocator:Return(id)

		return true
	end)

	return success
end

function PlayerDataStores.Load(player: Player): ()
	playerStore:loadAsync(player)

	local data = playerStore:getAsync(player)
	itemIdAllocators[player] = IdAllocator.new(MAX_ITEMS, data.Items)

	-- PlayerDataStores.AddItem(player, {
	-- 	Item = "SingularityBomb",
	-- 	Quality = "Strange",
	-- })
end

function PlayerDataStores.Unload(player: Player): ()
	playerStore:unloadAsync(player)

	itemIdAllocators[player] = nil
end

return PlayerDataStores
