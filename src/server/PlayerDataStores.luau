local Types = require("@Types")
local Lyra = require("@Packages/Lyra")

type PlayerData = {
	Credits: number,
	Experience: number,
	Items: { Types.ItemEntry },
	Loadouts: {
		Demoman: { { [string]: number } },
		Alchemist: { { [string]: number } },
	},
}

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

local function createDefaultItems(store, player: Player)
	store:updateAsync(player, function(data: PlayerData)
		local items = data.Items

		local id = #items + 1

		for class, defaultItemsTable in defaultItems do
			for itemName in defaultItemsTable do
				table.insert(items, {
					Item = itemName,
					Quality = "Stock",
					Id = id,
				})
			end
		end

		return true
	end)
end

local playerStore = Lyra.createPlayerStore({
	name = "PlayerDataStore",
	template = {
		Credits = 0,
		Experience = 0,
		Items = {},
		Loadouts = {
			Demoman = {},
			Alchemist = {},
		},
	},
	schema = function(data)
		return true
	end,
} :: any)

-- Ensure data is saved when the game closes
game:BindToClose(function()
	playerStore:closeAsync()
end)

local PlayerDataStores = {}

function PlayerDataStores.Load(player: Player): () end

function PlayerDataStores.Unload(player: Player): () end

return PlayerDataStores
