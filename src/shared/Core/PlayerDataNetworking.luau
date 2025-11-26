local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Types = require("@Types")
local TableUtilities = require("@Utilities/TableUtilities")
local Protocols = require("@Core/Protocols")
local SendQueue = require("@Utilities/SendQueue")
local p = require("@Network/Protocol")

local SendPlayerDataEvent = ReplicatedStorage:WaitForChild("SendPlayerData") :: RemoteEvent

type Buffer = Types.Buffer
type PlayerData = Types.PlayerData
type ItemEntry = Types.ItemEntry
type PlayerDataPrimitives = {
	Credits: number,
	Experience: number,
	MaxItems: number,
}

local contentTypes = {
	Primitives = 0,
	Items = 1,
}

type ContentType = keyof<typeof(contentTypes)>

local payloadTypes = {
	Full = 0,
	Deltas = 1,
}

type PayloadType = keyof<typeof(payloadTypes)>

local patchOperations = {
	Delete = 0,
	Modify = 1,
}

local ITEMS_PAYLOAD_MAXIMUM_SIZE = 15000 -- Arbitrary

local primitivesProtocol = p.build(p.table({
	Credits = p.f64,
	Experience = p.f64,
	MaxItems = p.u16,
	Loadouts = p.map(Protocols.PlayerClasses, p.map(p.u8, p.map(Protocols.InventorySlotNames, p.string(p.u8)))),
	SelectedLoadouts = p.map(Protocols.PlayerClasses, p.u8),
})) :: p.TableField<PlayerDataPrimitives>

local itemEntryProtocol = p.build(p.table({
	Item = Protocols.ItemNames,
	Id = p.u16,
	Quality = Protocols.ItemQualities,
	CustomName = p.optional(p.string(p.u8)),
	CustomDescription = p.optional(p.string(p.u8)),
})) :: p.TableField<ItemEntry>

local function serializePrimitives(data: PlayerData): buffer
	local b = {
		Buffer = buffer.create(5000), -- Big enough, maybe
		Cursor = 0,
	}

	primitivesProtocol.Serialize(b, data)

	local finalBuffer = buffer.create(b.Cursor + 4)
	buffer.writeu8(finalBuffer, 0, 1) -- Doesn't matter what we put in the first 2 bytes. Just maintains consistency with the items buffers
	buffer.writeu8(finalBuffer, 1, 1)
	buffer.writeu8(finalBuffer, 2, contentTypes.Primitives)
	buffer.writeu8(finalBuffer, 3, payloadTypes.Full)
	buffer.copy(finalBuffer, 4, b.Buffer, 0, b.Cursor)

	return finalBuffer
end

local function serializePrimitivesDeltas(data: PlayerData, old: PlayerData): buffer?
	local deltas = TableUtilities.GenerateDeltas(old, data)

	if not deltas then
		return nil
	end

	-- Don't want this capturing items as we only care about primitives
	deltas.Items = nil
	if not next(deltas :: any) then
		return nil
	end

	local b = {
		Buffer = buffer.create(5000), -- Big enough, maybe
		Cursor = 0,
	}

	primitivesProtocol.SerializeDeltas(b, deltas)

	local finalBuffer = buffer.create(b.Cursor + 4)
	buffer.writeu8(finalBuffer, 0, 1)
	buffer.writeu8(finalBuffer, 1, 1)
	buffer.writeu8(finalBuffer, 2, contentTypes.Primitives)
	buffer.writeu8(finalBuffer, 3, payloadTypes.Deltas)
	buffer.copy(finalBuffer, 4, b.Buffer, 0, b.Cursor)

	return finalBuffer
end

-- Will need to fragment these for people with huge inventories
local function serializeItems(data: PlayerData): { buffer }
	local b = {
		Buffer = buffer.create(ITEMS_PAYLOAD_MAXIMUM_SIZE),
		Cursor = 0,
	}

	local sendQueue = SendQueue.new(nil :: any, ITEMS_PAYLOAD_MAXIMUM_SIZE)
	SendQueue.SetWriteMetadataFunction(sendQueue, function(b: Buffer)
		local buf, cursor = b.Buffer, b.Cursor

		buffer.writeu8(buf, cursor, contentTypes.Items)
		cursor += 1

		buffer.writeu8(buf, cursor, payloadTypes.Full)
		cursor += 1

		b.Cursor = cursor
	end)

	local playerItems = data.Items

	for i, itemEntry in playerItems do
		-- Write ID
		buffer.writeu16(b.Buffer, b.Cursor, itemEntry.Id)
		b.Cursor += 2

		itemEntryProtocol.Serialize(b, itemEntry)

		local finalBuffer = buffer.create(b.Cursor)
		buffer.copy(finalBuffer, 0, b.Buffer, 0, b.Cursor)

		SendQueue.CopyBuffer(sendQueue, finalBuffer)
		b.Cursor = 0
	end

	SendQueue.QueueCurrentBuffer(sendQueue)

	return sendQueue.BufferQueue
end

-- It probably isn't necessary to fragment deltas happening with items
local function serializeItemsDeltas(data: PlayerData, old: PlayerData): { buffer }?
	local deltas = TableUtilities.GenerateDeltasWithDeletions(old.Items, data.Items)

	-- if #deltas.__deletions > 20 then
	-- 	return serializeItems(data)
	-- end

	if not next(deltas) then
		return nil
	end

	local b = {
		Buffer = buffer.create(ITEMS_PAYLOAD_MAXIMUM_SIZE),
		Cursor = 0,
	}

	local sendQueue = SendQueue.new(nil :: any, ITEMS_PAYLOAD_MAXIMUM_SIZE)
	SendQueue.SetWriteMetadataFunction(sendQueue, function(b: Buffer)
		local buf, cursor = b.Buffer, b.Cursor

		buffer.writeu8(buf, cursor, contentTypes.Items)
		cursor += 1

		buffer.writeu8(buf, cursor, payloadTypes.Deltas)
		cursor += 1

		b.Cursor = cursor
	end)

	-- Serialize items that changed or have been added
	for i, itemEntryDeltas in deltas do
		if i == "__deletions" then
			continue
		end

		-- Write ID
		buffer.writeu16(b.Buffer, b.Cursor, i :: number)
		b.Cursor += 2

		-- Write modify
		buffer.writeu8(b.Buffer, b.Cursor, patchOperations.Modify)
		b.Cursor += 1

		itemEntryProtocol.SerializeDeltas(b, itemEntryDeltas)

		local finalBuffer = buffer.create(b.Cursor)
		buffer.copy(finalBuffer, 0, b.Buffer, 0, b.Cursor)

		SendQueue.CopyBuffer(sendQueue, finalBuffer)

		b.Cursor = 0
	end

	-- Now for items that have been deleted
	if deltas.__deletions then
		for id in deltas.__deletions do
			-- Write ID
			buffer.writeu16(b.Buffer, b.Cursor, id :: number)
			b.Cursor += 2

			-- Write delete
			buffer.writeu8(b.Buffer, b.Cursor, patchOperations.Delete)
			b.Cursor += 1

			local finalBuffer = buffer.create(b.Cursor)
			buffer.copy(finalBuffer, 0, b.Buffer, 0, b.Cursor)

			SendQueue.CopyBuffer(sendQueue, finalBuffer)

			b.Cursor = 0
		end
	end

	SendQueue.QueueCurrentBuffer(sendQueue)

	return sendQueue.BufferQueue
end

local PlayerDataNetworking = {
	RemoteEvent = SendPlayerDataEvent,
}

function PlayerDataNetworking.Send(player: Player, data: PlayerData): ()
	local primitivesBuffer = serializePrimitives(data)
	SendPlayerDataEvent:FireClient(player, primitivesBuffer)

	local itemsBuffers = serializeItems(data)
	for i, b in itemsBuffers do
		SendPlayerDataEvent:FireClient(player, b)
	end
end

function PlayerDataNetworking.SendDeltas(player: Player, data: PlayerData, old: PlayerData): ()
	local primitivesBuffer = serializePrimitivesDeltas(data, old)
	if primitivesBuffer then
		SendPlayerDataEvent:FireClient(player, primitivesBuffer)
	end

	local itemsBuffers = serializeItemsDeltas(data, old)
	if itemsBuffers then
		for i, b in itemsBuffers do
			SendPlayerDataEvent:FireClient(player, b)
		end
	end
end

export type DeserializedPlayerData = {
	Content: "Primitives",
	Payload: PayloadType,
	Data: any,
} | {
	Content: "Items",
	Payload: PayloadType,
	Data: any,
	Which: number,
	Total: number,
}

function PlayerDataNetworking.Deserialize(received: buffer): DeserializedPlayerData
	local contentType = buffer.readu8(received, 2)
	local payloadType = buffer.readu8(received, 3)

	local isFull = payloadType == payloadTypes.Full

	local b = {
		Buffer = received,
		Cursor = 4,
	}

	if contentType == contentTypes.Primitives then
		return {
			Data = if isFull then primitivesProtocol.Deserialize(b) else primitivesProtocol.DeserializeDeltas(b),
			Payload = if isFull then "Full" else "Deltas",
			Content = "Primitives",
		}
	else -- Items
		local which = buffer.readu8(received, 0)
		local total = buffer.readu8(received, 1)

		local items = {
			__deletions = {}, -- Used for deltas only
		}

		while b.Cursor < buffer.len(received) do
			local id = buffer.readu16(received, b.Cursor)
			b.Cursor += 2

			local stringId = tostring(id)

			if isFull then
				items[stringId] = itemEntryProtocol.Deserialize(b)
			else
				local operation = buffer.readu8(received, b.Cursor)
				b.Cursor += 1

				if operation == patchOperations.Modify then
					items[stringId] = itemEntryProtocol.DeserializeDeltas(b)
				elseif operation == patchOperations.Delete then
					table.insert(items.__deletions, stringId)
				end
			end
		end

		-- This might mess things up
		if isFull then
			items.__deletions = nil :: any
		end

		-- Dumb cast -- I defined Data as any!
		return {
			Data = { Items = items } :: any,
			Payload = if isFull then "Full" else "Deltas",
			Content = "Items",
			Which = which,
			Total = total,
		}
	end
end

return PlayerDataNetworking
