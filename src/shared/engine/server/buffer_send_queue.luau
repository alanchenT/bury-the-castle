local player_records = require("./player_records")

type PlayerRecord = player_records.Identity
type PlayerId = player_records.PlayerId

export type Identity = {
	buffer_queue: { buffer },

	current_buffer: buffer,
	current_cursor: number,

	metadata_buffer: buffer?,

	player_record: PlayerRecord,

	max_size: number,
}

local HEADER_SIZE_BYTES = 2

@native
local function set_metadata_buffer(self: Identity, metadata_buffer: buffer): ()
	self.metadata_buffer = metadata_buffer

	-- Overwrite previous metadata buffer (if there's already data written, well, we're fucked)
	if self.current_cursor ~= HEADER_SIZE_BYTES then
		self.current_cursor = HEADER_SIZE_BYTES
	end

	buffer.copy(self.current_buffer, self.current_cursor, metadata_buffer)
	self.current_cursor += buffer.len(metadata_buffer)
end

@native
local function prepare_new_buffer(self: Identity): ()
	local new_buffer = buffer.create(self.max_size)
	buffer.writeu8(new_buffer, 0, #self.buffer_queue + 1)
	buffer.writeu8(new_buffer, 1, #self.buffer_queue + 1)

	self.current_buffer = new_buffer
	self.current_cursor = HEADER_SIZE_BYTES

	if self.metadata_buffer then
		buffer.copy(self.current_buffer, self.current_cursor, self.metadata_buffer)
		self.current_cursor += buffer.len(self.metadata_buffer)
	end
end

@native
local function enqueue_current(self: Identity): ()
	local current_buffer, current_offset = self.current_buffer, self.current_cursor

	local resized_buffer = buffer.create(current_offset)
	buffer.copy(resized_buffer, 0, current_buffer, 0, current_offset)
	table.insert(self.buffer_queue, resized_buffer)

	-- Update header IDs
	for i, buf in self.buffer_queue do
		buffer.writeu8(buf, 1, #self.buffer_queue)
	end

	prepare_new_buffer(self)
end

-- Copy a buffer
@native
local function push(self: Identity, source: buffer, source_offset: number?, source_length: number?): ()
	local size = buffer.len(source)

	if self.current_cursor + size > self.max_size then
		enqueue_current(self)
	end

	buffer.copy(self.current_buffer, self.current_cursor, source, source_offset, source_length)

	self.current_cursor += size
end

@native
local function clear(self: Identity): ()
	table.clear(self.buffer_queue)

	prepare_new_buffer(self)
end

@native
local function new(player_id: PlayerId, max_size: number): Identity
	local self = {
		buffer_queue = {},

		current_buffer = buffer.create(0),
		current_cursor = 0,

		metadata_buffer = nil,

		player_record = player_records.from_player_id(player_id),

		max_size = max_size,
	} :: Identity

	prepare_new_buffer(self)

	return self
end

return {
	set_metadata_buffer = set_metadata_buffer,
	enqueue_current = enqueue_current,
	push = push,
	clear = clear,
	new = new,
}
