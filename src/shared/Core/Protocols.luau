--[[
    A collection of pre-built protocols for networking structs or data types that the game uses
]]

local p = require("@Network/Protocol")

local PlayerClass = require("@Shared/Character/Definitions/PlayerClass")
local KillTypes = require("@Core/KillTypes")
local DeathEffects = require("@Core/DeathEffects")
local ItemSchema = require("@Shared/Items/ItemSchema")

local allPossibleItemSlotNames = {}
for class, classDefinition in PlayerClass :: { [string]: any } do
	local inventory = classDefinition.Inventory

	if not inventory then
		continue
	end

	for slotName in inventory do
		if not allPossibleItemSlotNames[slotName] then
			allPossibleItemSlotNames[slotName] = true
		end
	end
end

local inventorySlotNames = p.keys(allPossibleItemSlotNames)

return {
	PlayerClasses = p.keys(PlayerClass),
	KillTypes = p.keys(KillTypes),
	DeathEffects = p.keys(DeathEffects),
	ItemNames = p.keys(ItemSchema.Definitions),
	ItemQualities = p.keys(ItemSchema.Qualities),
	InventorySlotNames = inventorySlotNames,

	PlayerDataLoadout = p.map(inventorySlotNames, p.u16),
}
