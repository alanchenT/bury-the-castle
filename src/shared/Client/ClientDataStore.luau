local PlayerDataNetworking = require("@Core/PlayerDataNetworking")

local Types = require("@Types")
local TableUtilities = require("@Utilities/TableUtilities")

local Charm = require("@Packages/Charm")
local atom = Charm.atom
local isAtom = Charm.isAtom

type PlayerData = Types.PlayerData

local playerData = {} -- Only the top-most entries are atoms

local function initStates(data: any): ()
	for key, value in data do
		local atomToUpdate = playerData[key]
		if isAtom(atomToUpdate) then
			playerData[key] = atomToUpdate(value)
		else
			playerData[key] = atom(value)
		end
	end
end

local function updateStates(data: any): ()
	for key, value in data do
		local atomToUpdate = playerData[key]
		if not isAtom(atomToUpdate) then
			continue
		end

		if type(value) == "table" then
			-- TERRIBLE HACK! TABLE ATOMS DON'T UPDATE IF YOU ONLY MODIFY THEIR ELEMENTS. YOU MUST SET THEM TO AN ENTIRELY SEPARATE TABLE!
			-- TODO: PLEASE REMOVE THE COPYING WHEN CHARM ALLOWS YOU TO FORCE AN ATOM UPDATE !!!
			local copy = table.clone(atomToUpdate())

			local transformed = TableUtilities.ApplyDeltas(copy, value)
			atomToUpdate(transformed)
		else
			atomToUpdate(value)
		end
	end
end

-- For debugging
local function readData(): PlayerData
	local copy = {}

	for key, atomValue in playerData do
		copy[key] = atomValue()
	end

	return copy :: PlayerData
end

PlayerDataNetworking.RemoteEvent.OnClientEvent:Connect(function(received: buffer)
	local deserializedData = PlayerDataNetworking.Deserialize(received)

	local payloadType = deserializedData.Payload
	local data = deserializedData.Data

	if payloadType == "Full" then
		initStates(data)
	elseif payloadType == "Deltas" then
		updateStates(data)
	end

	warn(`DATA UPDATE: {payloadType}, {deserializedData.Content} ||`, data, "now it's ", readData())
end)

local data = {
	Items = {
		[1] = {
			Item = "Bomb",
			Quality = "Stock",
			Id = 1,
		},
		[2] = {
			Item = "StickyBomb",
			Quality = "Strange",
			Id = 2,
		},
		[3] = {
			Item = "SquareBomb",
			Quality = "Stock",
			Id = 3,
		},
		[4] = {
			Item = "SingularityBomb",
			Quality = "Stock",
			Id = 4,
		},
		[5] = {
			Item = "ClusterBomb",
			Quality = "Stock",
			Id = 5,
		},
		[6] = {
			Item = "FragBomb",
			Quality = "Stock",
			Id = 6,
		},
		[7] = {
			Item = "BouncyBomb",
			Quality = "Stock",
			Id = 7,
		},
		[8] = {
			Item = "MiniBomb",
			Quality = "Stock",
			Id = 8,
		},
		[9] = {
			Item = "FloatingBomb",
			Quality = "Stock",
			Id = 9,
		},
		[10] = {
			Item = "MagneticBomb",
			Quality = "Strange",
			Id = 10,
		},
		[11] = {
			Item = "LeftArm",
			Quality = "Stock",
			Id = 11,
		},
		[12] = {
			Item = "RightArm",
			Quality = "Stock",
			Id = 12,
		},
		[13] = {
			Item = "BoosterCharge",
			Quality = "Stock",
			Id = 13,
		},
		[14] = {
			Item = "PrimerCharge",
			Quality = "Stock",
			Id = 14,
		},
		[15] = {
			Item = "Balloon",
			Quality = "Stock",
			Id = 15,
		},
		[16] = {
			Item = "EmbiggenerCharge",
			Quality = "Stock",
			Id = 16,
		},
	},
	Loadouts = {
		Demoman = {
			[1] = {
				Primary = 11,
				Secondary = 12,
				Bomb1 = 2,
				Bomb2 = 3,
				Bomb3 = 4,
				Bomb4 = 5,
				Utility1 = 13,
				Utility2 = 14,
				Utility3 = 15,
				Utility4 = 16,
			},

			[2] = {
				Primary = 11,
				Secondary = 12,
				Bomb1 = 3,
				Bomb2 = 4,
				Bomb3 = 5,
				Bomb4 = 6,
				Utility1 = 13,
				Utility2 = 14,
				Utility3 = 15,
				Utility4 = 16,
			},
		},
	},
}

return {
	Data = data,
	PlayerData = playerData,
	ReadData = readData,
}
