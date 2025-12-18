-- UNUSED UNUSED UNUSED

local light = require("@pkg/light").shared
local holy = light.internal.get_holy()
local t = light.datatypes

local metadata = holy._datatype_metadata

-- TODO
export type DynamicWriter = typeof(light.internal.writer_from_size(0))

--[[
USE light's DynamicWriter when it gets implemeneted

export type SerDes<T = any> = {
	write: (writer: DynamicWriter, data: T) -> (),
	read: (writer: DynamicWriter) -> T,
	id: T,
}

local function wrap<T>(datatype: T): SerDes<T>
	@native
	local function write(writer: DynamicWriter, data: T)
		return light.internal.input(writer, datatype, data)
	end

	@native
	local function read(writer: DynamicWriter)
		return light.internal.output(writer, datatype)
	end

	return {
		write = write,
		read = read,
		id = datatype,
	}
end
]]

-- TEMP
export type SerDes<T = any> = {
	write: (buffer: buffer, cursor: number, data: T) -> (number, ...any),
	read: (buffer: buffer, cursor: number) -> (number, T),
	id: T,
}

local function wrap<T>(datatype: T): SerDes<T>
	return {
		write = holy.fetch.ser(datatype),
		read = holy.fetch.des(datatype),
		id = datatype,
	}
end

local function struct<T>(fields: { [string]: SerDes }): SerDes<T>
	local template = {}
	for fieldName, instruction in fields do
		template[fieldName] = instruction.id
	end

	local datatype = t.struct(template)
	return wrap(datatype)
end

@native
local function array<T>(elementType: SerDes<T>, lengthType: SerDes<number>?): SerDes<{ T }>
	local datatype = t.arr(elementType.id, if lengthType then lengthType.id else t.u8)
	return wrap(datatype)
end

@native
local function map<K, V>(keyType: SerDes<K>, valueType: SerDes<V>, lengthType: SerDes<number>?): SerDes<{ [K]: V }>
	local datatype = t.map(keyType.id, valueType.id, if lengthType then lengthType.id else t.u8)
	return wrap(datatype)
end

@native
local function enum<T>(enumTable: { [string]: any }): SerDes<string>
	local identifiers: { string } = {}
	for identifierName in enumTable do
		table.insert(identifiers, identifierName)
	end

	local datatype = t.enum(identifiers)
	return wrap(datatype)
end

-- TOOD: Implement static serialization or wrap light's bitfield implementation if that ever exists
@native
local function bitfield<T>(items: { [T]: any }): SerDes<{ [T]: any }>
	local bitWidth = 0

	local keyOrder = {} :: { T }
	for key in items do
		bitWidth += 1
		table.insert(keyOrder, key)
	end
	table.sort(keyOrder)

	local operationsNeeded = math.ceil(bitWidth / 32) -- How many read/writebits we need to call
	local bitsPerOperation = math.min(bitWidth, 32)
	local bytesPerOperation = math.ceil(bitsPerOperation / 8)

	local datatype = holy.new_datatype()

	@native
	local function write(b: buffer, cursor: number, data: any): number
		local bits = 0

		for i = 0, operationsNeeded - 1 do
			for j = 1, bitsPerOperation do
				local keyName = keyOrder[bitsPerOperation * i + j]

				if data[keyName] ~= nil then
					bits += 2 ^ (j - 1)
				end
			end

			buffer.writebits(b, cursor * 8, bitsPerOperation, bits)
			cursor += bytesPerOperation

			bits = 0
		end

		return cursor
	end

	@native
	local function read(b: buffer, cursor: number): (number, { [T]: boolean })
		local bools = {}

		for i = 0, operationsNeeded - 1 do
			local bits = buffer.readbits(b, cursor * 8, bitsPerOperation)

			for j = 1, bitsPerOperation do
				local keyName = keyOrder[bitsPerOperation * i + j]

				if bit32.band(bits, 2 ^ (j - 1)) ~= 0 then
					bools[keyName] = true
				end
			end

			cursor += bytesPerOperation
		end

		return cursor, bools
	end

	metadata.ser_no_realloc[datatype] = write
	metadata.ser[datatype] = write :: any
	metadata.des[datatype] = read

	return {
		write = write,
		read = read,
		id = datatype,
	}
end

local function bool(): SerDes<boolean>
	local datatype = holy.new_datatype(1)

	@native
	local function write(b: buffer, cursor: number, input: any): number
		buffer.writeu8(b, cursor, input and 1 or 0)
		cursor += 1
		return cursor
	end

	@native
	local function read(b: buffer, cursor: number): (number, boolean)
		local output = buffer.readu8(b, cursor) == 1
		cursor += 1
		return cursor, output
	end

	metadata.ser_no_realloc[datatype] = write
	metadata.ser[datatype] = write :: any
	metadata.des[datatype] = read

	return {
		write = write,
		read = read,
		id = datatype,
	}
end

return {
	u8 = wrap(t.u8),
	u16 = wrap(t.u16),
	u32 = wrap(t.u32),
	i8 = wrap(t.i8),
	i16 = wrap(t.i16),
	i32 = wrap(t.i32),

	f32 = wrap(t.f32),
	f64 = wrap(t.f64),

	vec2 = wrap(t.roblox_vect2(t.f32)),
	vec3 = wrap(t.vect3(t.f32)),

	buffer = wrap(t.buff(t.u16)),

	cframe = wrap(t.cframe(t.f32)),

	string = wrap(t.str(t.u8)),
	bool = bool(),

	struct = struct,
	array = array,
	map = map,
	enum = enum,
	bitfield = bitfield,
}
