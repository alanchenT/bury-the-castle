--!native

local Types = require("@Types")

type Buffer = Types.Buffer

export type SendQueue = {
	BufferQueue: { buffer },
	CurrentBuffer: Buffer,
	CurrentDataSizeBytes: number,
	WriteMetadata: (b: Buffer) -> ()?,
	Recipient: Player,
	MaxSize: number,
}

local function setWriteMetadataFunction(self: SendQueue, fn: (b: Buffer) -> ()): ()
	self.WriteMetadata = fn

	if self.CurrentBuffer.Cursor == 2 then -- No metadata written, so write it now
		fn(self.CurrentBuffer)
	else -- Overwrite previous header (if there's already data written, well, we're fucked)
		self.CurrentBuffer.Cursor = 2
		fn(self.CurrentBuffer)
	end
end

local function queueNewBuffer(self: SendQueue): ()
	local newBuffer = buffer.create(self.MaxSize)
	buffer.writeu8(newBuffer, 0, #self.BufferQueue + 1)
	buffer.writeu8(newBuffer, 1, #self.BufferQueue + 1)

	self.CurrentBuffer.Buffer = newBuffer
	self.CurrentBuffer.Cursor = 2

	if self.WriteMetadata then
		self.WriteMetadata(self.CurrentBuffer)
	end
end

local function queueCurrentBuffer(self: SendQueue): ()
	-- if self.CurrentDataSizeBytes == 0 then
	-- 	return
	-- end

	local currentBuffer, currentOffset = self.CurrentBuffer.Buffer, self.CurrentBuffer.Cursor

	local resizedBuffer = buffer.create(currentOffset)
	buffer.copy(resizedBuffer, 0, currentBuffer, 0, currentOffset)
	table.insert(self.BufferQueue, resizedBuffer)

	-- Update header IDs
	for i, buf in self.BufferQueue do
		buffer.writeu8(buf, 1, #self.BufferQueue)
	end

	self.CurrentDataSizeBytes = 0
	queueNewBuffer(self)
end

local function copyBuffer(self: SendQueue, source: buffer, sourceOffset: number?, sourceLength: number?): ()
	local size = buffer.len(source)

	if self.CurrentBuffer.Cursor + size > self.MaxSize then
		queueCurrentBuffer(self)
	end

	self.CurrentDataSizeBytes += size

	buffer.copy(self.CurrentBuffer.Buffer, self.CurrentBuffer.Cursor, source, sourceOffset, sourceLength)

	self.CurrentBuffer.Cursor += size
end

local function clear(self: SendQueue): ()
	table.clear(self.BufferQueue)

	self.CurrentDataSizeBytes = 0

	queueNewBuffer(self)
end

local function newSendQueue(recipient: Player, maxSize: number?): SendQueue
	local self = {
		BufferQueue = {},

		CurrentBuffer = {
			Buffer = buffer.create(0),
			Cursor = 0,
		},

		CurrentDataSizeBytes = 0,

		WriteMetadata = nil,

		Recipient = recipient,

		MaxSize = maxSize or 950,
	} :: SendQueue

	queueNewBuffer(self)

	return self
end

return {
	SetWriteMetadataFunction = setWriteMetadataFunction,
	QueueNewBuffer = queueNewBuffer,
	QueueCurrentBuffer = queueCurrentBuffer,
	CopyBuffer = copyBuffer,
	Clear = clear,
	new = newSendQueue,
}
