--!native

type DataType =
	"number"
	| "string"
	| "vector"
	| "array"
	| "map"
	| "cframe"
	| "nil"
	| "boolean"
	| "table"
	| "optional"
	| "buffer"

export type Buffer = {
	Buffer: buffer,
	Cursor: number,
}

export type Field<T> = {
	Type: DataType,

	DefaultValue: T?,

	Serialize: (b: Buffer, data: T) -> (),
	Deserialize: (b: Buffer) -> T,

	Fields: { Field<any> }?,
	FieldOrder: { string }?,

	SerializeDeltas: (b: Buffer, deltas: any) -> ()?,
	DeserializeDeltas: ((b: Buffer) -> any)?,
}

export type TableField<T> = Field<T> & {
	Type: "table",

	Fields: { [string]: Field<any> },
	FieldOrder: { string },

	SerializeDeltas: (b: Buffer, deltas: any) -> (),
	DeserializeDeltas: (b: Buffer) -> any,
}

export type Protocol<T = any> = Field<T> & {
	Typeof: () -> T,
}

local Protocol = {}

Protocol.Lerp = function(a: number, b: number, alpha: number): number
	return a + (b - a) * alpha
end

-- Use to "remove" a field from a table with compose
Protocol.null = {
	Type = "nil",

	Serialize = function(b: Buffer, data: nil): ()
		return
	end,

	Deserialize = function(b: Buffer): nil
		return nil
	end,
} :: Field<nil>

Protocol.u8 = {
	Type = "number",

	Serialize = function(b: Buffer, data: number): ()
		buffer.writeu8(b.Buffer, b.Cursor, data)
		b.Cursor += 1
	end,

	Deserialize = function(b: Buffer): number
		local value = buffer.readu8(b.Buffer, b.Cursor)
		b.Cursor += 1
		return value
	end,
} :: Field<number>

Protocol.u16 = {
	Type = "number",

	Serialize = function(b: Buffer, data: number): ()
		buffer.writeu16(b.Buffer, b.Cursor, data)
		b.Cursor += 2
	end,

	Deserialize = function(b: Buffer): number
		local value = buffer.readu16(b.Buffer, b.Cursor)
		b.Cursor += 2
		return value
	end,
} :: Field<number>

Protocol.u32 = {
	Type = "number",

	Serialize = function(b: Buffer, data: number): ()
		buffer.writeu32(b.Buffer, b.Cursor, data)
		b.Cursor += 4
	end,

	Deserialize = function(b: Buffer): number
		local value = buffer.readu32(b.Buffer, b.Cursor)
		b.Cursor += 4
		return value
	end,
} :: Field<number>

Protocol.i8 = {
	Type = "number",

	Serialize = function(b: Buffer, data: number): ()
		buffer.writei8(b.Buffer, b.Cursor, data)
		b.Cursor += 1
	end,

	Deserialize = function(b: Buffer): number
		local value = buffer.readi8(b.Buffer, b.Cursor)
		b.Cursor += 1
		return value
	end,
} :: Field<number>

Protocol.i16 = {
	Type = "number",

	Serialize = function(b: Buffer, data: number): ()
		buffer.writei16(b.Buffer, b.Cursor, data)
		b.Cursor += 2
	end,

	Deserialize = function(b: Buffer): number
		local value = buffer.readi16(b.Buffer, b.Cursor)
		b.Cursor += 2
		return value
	end,
} :: Field<number>

Protocol.i32 = {
	Type = "number",

	Serialize = function(b: Buffer, data: number): ()
		buffer.writei32(b.Buffer, b.Cursor, data)
		b.Cursor += 4
	end,

	Deserialize = function(b: Buffer): number
		local value = buffer.readi32(b.Buffer, b.Cursor)
		b.Cursor += 4
		return value
	end,
} :: Field<number>

Protocol.f16 = {
	Type = "number",

	Serialize = function(b: Buffer, data: number): ()
		if data == 0 then
			buffer.writeu16(b.Buffer, b.Cursor, 0)
		elseif data == math.huge then
			buffer.writeu16(b.Buffer, b.Cursor, 0b0111110000000000)
		elseif data == -math.huge then
			buffer.writeu16(b.Buffer, b.Cursor, 0b1111110000000000)
		elseif data ~= data then
			buffer.writeu16(b.Buffer, b.Cursor, 0b1111111111111111)
		else
			local mantissa, exponent = math.frexp(math.abs(data))
			mantissa = math.round((mantissa - 0.5) * 2 ^ 11)
			exponent = math.clamp(exponent, -15, 16) + 16
			local sign = if data >= 0 then 0 else 2 ^ 15
			buffer.writeu16(b.Buffer, b.Cursor, sign + exponent * 2 ^ 10 + mantissa)
		end

		b.Cursor += 2
	end,

	Deserialize = function(b: Buffer): number
		local value = buffer.readu16(b.Buffer, b.Cursor)
		b.Cursor += 2

		if value == 0 then
			return 0
		elseif value == 0b0111110000000000 then
			return math.huge
		elseif value == 0b1111110000000000 then
			return -math.huge
		elseif value == 0b1111111111111111 then
			return 0 / 0
		end

		local sign = if bit32.band(value, 2 ^ 15) == 0 then 1 else -1
		local exponent = bit32.extract(value, 10, 5) - 16
		local mantissa = value % 2 ^ 10
		return sign * (mantissa / 2 ^ 10 * 0.5 + 0.5) * math.pow(2, exponent)
	end,
} :: Field<number>

Protocol.f32 = {
	Type = "number",

	Serialize = function(b: Buffer, data: number): ()
		buffer.writef32(b.Buffer, b.Cursor, data)
		b.Cursor += 4
	end,

	Deserialize = function(b: Buffer): number
		local value = buffer.readf32(b.Buffer, b.Cursor)
		b.Cursor += 4
		return value
	end,
} :: Field<number>

Protocol.f64 = {
	Type = "number",

	Serialize = function(b: Buffer, data: number): ()
		buffer.writef64(b.Buffer, b.Cursor, data)
		b.Cursor += 8
	end,

	Deserialize = function(b: Buffer): number
		local value = buffer.readf64(b.Buffer, b.Cursor)
		b.Cursor += 8
		return value
	end,
} :: Field<number>

Protocol.boolean = {
	Type = "boolean",

	Serialize = function(b: Buffer, data: any): ()
		buffer.writeu8(b.Buffer, b.Cursor, if data then 1 else 0)
		b.Cursor += 1
	end,

	Deserialize = function(b: Buffer): boolean
		local value = buffer.readu8(b.Buffer, b.Cursor) == 1
		b.Cursor += 1
		return value
	end,
}

Protocol.vector3 = {
	Type = "vector",

	Serialize = function(b: Buffer, data: Vector3): ()
		buffer.writef32(b.Buffer, b.Cursor, data.X)
		buffer.writef32(b.Buffer, b.Cursor + 4, data.Y)
		buffer.writef32(b.Buffer, b.Cursor + 8, data.Z)
		b.Cursor += 12
	end,

	Deserialize = function(b: Buffer): Vector3
		local x, y, z =
			buffer.readf32(b.Buffer, b.Cursor),
			buffer.readf32(b.Buffer, b.Cursor + 4),
			buffer.readf32(b.Buffer, b.Cursor + 8)

		b.Cursor += 12

		return Vector3.new(x, y, z)
	end,
} :: Field<Vector3>

local FP_EPSILON = 1e-5
local I16_PRECISION = 2 ^ 15 - 1

Protocol.cframe = {
	Type = "cframe",

	Serialize = function(b: Buffer, data: CFrame): ()
		local buf, cursor = b.Buffer, b.Cursor

		buffer.writef32(buf, cursor, data.X)
		buffer.writef32(buf, cursor + 4, data.Y)
		buffer.writef32(buf, cursor + 8, data.Z)

		local qx, qy, qz
		do
			local axis, angle = data:ToAxisAngle()
			axis = axis.Magnitude > FP_EPSILON and axis.Unit or Vector3.xAxis

			local ha = angle / 2
			local sha = math.sin(ha)

			local x = sha * axis.X
			local y = sha * axis.Y
			local z = sha * axis.Z
			local w = math.cos(ha)

			local length = math.sqrt(x * x + y * y + z * z + w * w)
			if length < FP_EPSILON then
				qx, qy, qz = 0, 0, 0
			else
				qx, qy, qz = x / length, y / length, z / length
			end
		end

		buffer.writei16(buf, cursor + 12, math.floor(qx * I16_PRECISION + 0.5))
		buffer.writei16(buf, cursor + 14, math.floor(qy * I16_PRECISION + 0.5))
		buffer.writei16(buf, cursor + 16, math.floor(qz * I16_PRECISION + 0.5))

		b.Cursor += 18
	end,

	Deserialize = function(b: Buffer): CFrame
		local buf, cursor = b.Buffer, b.Cursor

		local x, y, z = buffer.readf32(buf, cursor), buffer.readf32(buf, cursor + 4), buffer.readf32(buf, cursor + 8)

		local qx, qy, qz =
			buffer.readi16(buf, cursor + 12) / I16_PRECISION,
			buffer.readi16(buf, cursor + 14) / I16_PRECISION,
			buffer.readi16(buf, cursor + 16) / I16_PRECISION

		-- Somehow we get NaN's because the expression sometimes evaluates to ever so slightly less than 0, so math.max is the bandaid for that
		local qw = math.max(0, (1 - (qx ^ 2 + qy ^ 2 + qz ^ 2))) ^ 0.5

		b.Cursor += 18

		return CFrame.new(x, y, z, qx, qy, qz, qw)
	end,
}

Protocol.buffer = {
	Type = "buffer",

	Serialize = function(b: Buffer, data: buffer): ()
		local len = buffer.len(data)
		buffer.writeu16(b.Buffer, b.Cursor, len)
		buffer.copy(b.Buffer, b.Cursor + 2, data)

		b.Cursor += (2 + len)
	end,

	Deserialize = function(b: Buffer): buffer
		local len = buffer.readu16(b.Buffer, b.Cursor)
		local str = buffer.readstring(b.Buffer, b.Cursor + 2, len)

		b.Cursor += (2 + len)

		return buffer.fromstring(str)
	end,
} :: Field<buffer>

function Protocol.array<T>(field: Field<T>, sizeField: Field<number>?): Field<{ T }>
	local serialize, deserialize = field.Serialize, field.Deserialize

	local serializeSize = if sizeField then sizeField.Serialize else Protocol.u8.Serialize
	local deserializeSize = if sizeField then sizeField.Deserialize else Protocol.u8.Deserialize

	return {
		Type = "array",

		Serialize = function(b: Buffer, data: { T }): ()
			serializeSize(b, #data)

			for i = 1, #data do
				serialize(b, data[i])
			end
		end,

		Deserialize = function(b: Buffer): { T }
			local size = deserializeSize(b)
			local array = table.create(size)

			for i = 1, size do
				array[i] = deserialize(b)
			end

			return array
		end,
	}
end

function Protocol.string(sizeField: Field<number>?): Field<string>
	local serializeSize = if sizeField then sizeField.Serialize else Protocol.u8.Serialize
	local deserializeSize = if sizeField then sizeField.Deserialize else Protocol.u8.Deserialize

	return {
		Type = "string",

		Serialize = function(b: Buffer, data: string): ()
			serializeSize(b, #data)

			buffer.writestring(b.Buffer, b.Cursor, data)

			b.Cursor += #data
		end,

		Deserialize = function(b: Buffer): string
			local size = deserializeSize(b)

			local value = buffer.readstring(b.Buffer, b.Cursor, size)
			b.Cursor += size

			return value
		end,
	}
end

function Protocol.map<K, V>(key: Field<K>, value: Field<V>, sizeField: Field<number>?): Field<{ [K]: V }>
	local serializeKey, deserializeKey = key.Serialize, key.Deserialize
	local serializeValue, deserializeValue = value.Serialize, value.Deserialize

	local serializeSize = if sizeField then sizeField.Serialize else Protocol.u8.Serialize
	local deserializeSize = if sizeField then sizeField.Deserialize else Protocol.u8.Deserialize

	return {
		Type = "map",

		Serialize = function(b: Buffer, data: { [K]: V }): ()
			local size = 0
			for key in data do
				size += 1
			end

			serializeSize(b, size)

			for key, value in data do
				serializeKey(b, key)
				serializeValue(b, value)
			end
		end,

		Deserialize = function(b: Buffer): { [K]: V }
			local size = deserializeSize(b)
			local map = {}

			for i = 1, size do
				local key, value = deserializeKey(b), deserializeValue(b)
				map[key] = value
			end

			return map
		end,
	}
end

-- BOUNDED GENERICS (This is dumb)
function Protocol.keys(keys: { [string]: any }): Field<string>
	local idToKey = {}
	local keyToId = {}

	for key in pairs(keys) do
		table.insert(idToKey, key)
	end
	table.sort(idToKey)

	for i, key in idToKey do
		keyToId[key] = i
	end

	local serialize = Protocol.u8.Serialize
	local deserialize = Protocol.u8.Deserialize

	return {
		Type = "map",

		Serialize = function(b: Buffer, data: string): ()
			serialize(b, keyToId[data])
		end,

		Deserialize = function(b: Buffer): string
			return idToKey[deserialize(b)]
		end,
	}
end

-- BOUNDED GENERICS (This is dumb)
function Protocol.bitfield(items: { [string]: any }): Field<{ [string]: any }>
	local bitWidth = 0

	local keyOrder = {} :: { string }

	for key in items do
		bitWidth += 1
		table.insert(keyOrder, key)
	end

	table.sort(keyOrder)

	local operationsNeeded = math.ceil(bitWidth / 32) -- How many read/writebits we need to call
	local bitsPerOperation = math.min(bitWidth, 32)
	local bytesPerOperation = math.ceil(bitsPerOperation / 8)

	return {
		Type = "map",

		Serialize = function(b: Buffer, data: { [string]: any }): ()
			local bits = 0

			for i = 0, operationsNeeded - 1 do
				for j = 1, bitsPerOperation do
					local keyName = keyOrder[bitsPerOperation * i + j]

					if data[keyName] ~= nil then
						bits += 2 ^ (j - 1)
					end
				end

				buffer.writebits(b.Buffer, b.Cursor * 8, bitsPerOperation, bits)
				b.Cursor += bytesPerOperation

				bits = 0
			end
		end,

		Deserialize = function(b: Buffer): { [string]: boolean }
			local bools = {}

			for i = 0, operationsNeeded - 1 do
				local bits = buffer.readbits(b.Buffer, b.Cursor * 8, bitsPerOperation)

				for j = 1, bitsPerOperation do
					local keyName = keyOrder[bitsPerOperation * i + j]

					if bit32.band(bits, 2 ^ (j - 1)) ~= 0 then
						bools[keyName] = true
					end
				end

				b.Cursor += bytesPerOperation
			end

			return bools
		end,
	}
end

--[[
    We do not consider INSERTIONS or DELETIONS for building deltas!
]]
function Protocol.table(tableFields: { [string]: Field<any> })
	local fields = {}
	local fieldOrder = {}

	for fieldName, field in tableFields do
		fields[fieldName] = field
		table.insert(fieldOrder, fieldName)
	end
	table.sort(fieldOrder)

	local function serialize(b: Buffer, table: any): ()
		for i, fieldName in fieldOrder do
			local field = fields[fieldName]

			if not field then
				continue
			end

			-- Serialize default values
			if field.DefaultValue and not table[fieldName] then
				field.Serialize(b, field.DefaultValue)
				continue
			end

			field.Serialize(b, table[fieldName])
		end
	end

	local function deserialize(b: Buffer): any
		local data = {}

		for i, fieldName in fieldOrder do
			local field = fields[fieldName]

			if not field then
				continue
			end

			data[fieldName] = field.Deserialize(b)
		end

		return data
	end

	local keysBitfield = Protocol.bitfield(tableFields)
	local serializeKeys = keysBitfield.Serialize
	local deserializeKeys = keysBitfield.Deserialize

	local function serializeDeltas(b: Buffer, deltas: any): ()
		serializeKeys(b, deltas)

		for i, fieldName in fieldOrder do
			if deltas[fieldName] == nil then
				continue
			end

			local field = fields[fieldName]
			if field.SerializeDeltas then
				field.SerializeDeltas(b, deltas[fieldName])
			else
				field.Serialize(b, deltas[fieldName])
			end
		end
	end

	local function deserializeDeltas(b: Buffer): any
		local changedKeys = deserializeKeys(b)
		local deltas = {}

		for i, fieldName in fieldOrder do
			if not changedKeys[fieldName] then
				continue
			end

			local field = fields[fieldName]
			if field.DeserializeDeltas then
				deltas[fieldName] = field.DeserializeDeltas(b)
			else
				deltas[fieldName] = field.Deserialize(b)
			end
		end

		return deltas
	end

	return {
		Type = "table",

		Fields = fields,
		FieldOrder = fieldOrder,

		Serialize = serialize,
		Deserialize = deserialize,

		SerializeDeltas = serializeDeltas,
		DeserializeDeltas = deserializeDeltas,
	}
end

function Protocol.optional<T>(field: Field<T>): Field<T?>
	local serializeBoolean = Protocol.boolean.Serialize
	local deserializeBoolean = Protocol.boolean.Deserialize

	local serialize = field.Serialize
	local deserialize = field.Deserialize

	return {
		Type = "optional",

		Serialize = function(b: Buffer, data: T?): ()
			serializeBoolean(b, data)
			if data ~= nil then
				serialize(b, data)
			end
		end,

		Deserialize = function(b: Buffer): T?
			local bool = deserializeBoolean(b)
			if bool then
				return deserialize(b)
			end

			return nil
		end,
	}
end

-- All fields in table are optional. Uses bitfield
function Protocol.partial(tableFields: { [string]: Field<any> }): Field<any>
	local fields = {}
	local fieldOrder = {}

	for fieldName, field in tableFields do
		fields[fieldName] = field
		table.insert(fieldOrder, fieldName)
	end
	table.sort(fieldOrder)

	local keysBitfield = Protocol.bitfield(tableFields)
	local serializeKeys = keysBitfield.Serialize
	local deserializeKeys = keysBitfield.Deserialize

	return {
		Type = "table",

		Serialize = function(b: Buffer, data: any): ()
			serializeKeys(b, data)

			for i, fieldName in fieldOrder do
				if data[fieldName] == nil then
					continue
				end

				fields[fieldName].Serialize(b, data[fieldName])
			end
		end,

		Deserialize = function(b: Buffer): any
			local changedKeys = deserializeKeys(b)
			local data = {}

			for i, fieldName in fieldOrder do
				if not changedKeys[fieldName] then
					continue
				end

				data[fieldName] = fields[fieldName].Deserialize(b)
			end

			return data
		end,

		SerializeDeltas = function(b: Buffer, deltas: any): ()
			serializeKeys(b, deltas)

			for i, fieldName in fieldOrder do
				if deltas[fieldName] == nil then
					continue
				end

				local field = fields[fieldName]
				if field.SerializeDeltas then
					field.SerializeDeltas(b, deltas[fieldName])
				else
					field.Serialize(b, deltas[fieldName])
				end
			end
		end,

		DeserializeDeltas = function(b: Buffer): any
			local changedKeys = deserializeKeys(b)
			local deltas = {}

			for i, fieldName in fieldOrder do
				if not changedKeys[fieldName] then
					continue
				end

				local field = fields[fieldName]
				if field.DeserializeDeltas then
					deltas[fieldName] = field.DeserializeDeltas(b)
				else
					deltas[fieldName] = fields[fieldName].Deserialize(b)
				end
			end

			return deltas
		end,
	}
end

function Protocol.build<T>(field: T): Protocol<T>
	local protocol: any = field

	protocol.Typeof = function()
		return protocol
	end

	return protocol
end

-- Wicked nasty casts
function Protocol.compose<T, U>(first: TableField<T>, second: TableField<U>): TableField<T & U>
	local combinedFields = {} :: { [string]: Field<any> }

	for i, fieldName in first.FieldOrder do
		local field = first.Fields[fieldName]
		if field.Type == "nil" then
			continue
		end

		combinedFields[fieldName] = field
	end

	for i, fieldName in second.FieldOrder do
		local field = second.Fields[fieldName]
		if field.Type == "nil" then
			combinedFields[fieldName] = nil
			continue
		end

		if field.Type == "table" then
			local firstField = first.Fields[fieldName] :: any
			combinedFields[fieldName] = Protocol.compose(firstField, field :: any)
		else
			combinedFields[fieldName] = field :: any
		end
	end

	return Protocol.table(combinedFields) :: any
end

type ProtocolLibrary = {
	u8: number,
	u16: number,
	u32: number,

	i8: number,
	i16: number,
	i32: number,

	f16: number,
	f32: number,
	f64: number,

	boolean: boolean,
	vector3: Vector3,
	cframe: CFrame,

	buffer: buffer,

	array: <T>(type: T, size: number?) -> { T },
	string: (size: number?) -> string,
	map: <K, V>(key: K, value: V, size: number?) -> { [K]: V },
	keys: <T>(keys: T) -> keyof<T>,
	bitfield: <T>(items: T) -> { [keyof<T>]: true },

	table: <T>(tableFields: T) -> T,

	optional: <T>(type: T) -> T?,
	partial: <T>(tableFields: T) -> T, -- USE A TYPE FUNCTION TO MAKE KEYS OPTIONAL

	build: <T>(field: T) -> Protocol<T>,
	compose: <T, U>(first: T, second: U) -> T & U,
}

return (Protocol :: any) :: ProtocolLibrary
