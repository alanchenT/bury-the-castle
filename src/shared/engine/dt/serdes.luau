--!native
--!optimize 2
--!strict

local PI = math.pi

export type Cursor = {
	buff: buffer,
	pos: number,
}

-- ADDONS
-- The module does not implement these, but I moved the definitions here so I don't have to cast everything in the DT module

export type FieldTransformer<Input = any, Output = any> = {
	--- Extract the serializable value from the entity field
	transform: (value: Input) -> Output,

	--[=[ 
		Reconstruct the original type or apply the change on deserialization

		field_name is provided for non-DT fields (so you can do target[field_name] = ... in the function)
	]=]
	reconcile: (value: Output, target: any, field_name: string?) -> (),

	--- By default, transform ignores nil values. Setting this to true will disable that.
	transforms_nil: true?,
}

export type ReplicationContext = {
	--- Who we're sending this to
	player_id: number,
	-- The fields we're planning on sending
	fields: { [string]: any },

	entity_id: number,
	entity: any,

	is_filtering: boolean,
}

-- Return nil if the field should not be replicated in the given context
export type FieldFilter<T = any> = (context: ReplicationContext, field_name: string?) -> any?

export type Serdes<T, Input = T> = {
	write: (cursor: Cursor, value: T) -> (),
	read: (cursor: Cursor) -> T,
	optional: boolean?,
	boolean: boolean?,

	transformer: FieldTransformer<Input, T>?,
	filter: FieldFilter<T>?,
}

-- UNUSED
export type TupleSerdes<T...> = {
	write: (cursor: Cursor, T...) -> (),
	read: (cursor: Cursor) -> T...,
}

type StructField = Serdes<any> & {
	name: string,
}

type SpecialStructField = StructField & {
	bitmask: number,
}

type function EitherOr(a: type, b: type)
	if a:is("unknown") then
		return b
	else
		return a
	end
end

type function SetTransformer(t: type)
	local union

	for _, v in t:components() do
		if v:value() == "" then
			continue
		end

		local new = types.newtable()
		new:setproperty(v, types.boolean)

		if not union then
			union = new
		else
			union = types.unionof(union, new)
		end
	end

	return union
end

type function StripEmptyLiterals(t: type)
	local union

	for _, v in t:components() do
		if v:value() == "" then
			continue
		end

		if not union then
			union = v
		else
			union = types.unionof(union, v)
		end
	end

	return union
end

type function GetSerdesType(t: type)
	if t.tag ~= "table" then
		return types.never
	end

	local des_fn = t:readproperty(types.singleton("read"))
	if not des_fn or not des_fn:is("function") then
		return types.never
	end

	local ret = des_fn:returns().head
	if not ret or not ret[1] then
		return types.never
	end

	return ret[1]
end

type function StructTransformer(t: type)
	if t.tag ~= "table" then
		return t
	end

	local tbl_props = t:properties()

	local phantom_data = GetSerdesType(t)
	if phantom_data ~= types.never then
		return StructTransformer(phantom_data)
	end

	local indexer = t:indexer()
	if indexer then
		local new = types.newtable()
		new:setindexer(StructTransformer(indexer.index), StructTransformer(indexer.readresult))
		return new :: any
	end

	local new = types.newtable()
	for key, v in tbl_props do
		local value = v.read or v.write
		new:setproperty(key, StructTransformer(value))
	end
	return new :: any
end

type function VariantTransformer(t: type)
	local t_props = t:properties()

	local intersect

	for k, v in t_props do
		local new_t = types.newtable()
		new_t:setproperty(types.singleton("kind"), k)
		new_t:setproperty(types.singleton("value"), StructTransformer(v.read))

		if not intersect then
			intersect = new_t
		else
			intersect = types.unionof(intersect, new_t)
		end
	end

	return intersect :: any
end

local function write_cursor(size: number?): Cursor
	return {
		buff = buffer.create(size or 1024),
		pos = 0,
	}
end

local function finalize(cursor: Cursor): buffer
	local pos = cursor.pos
	local buff = buffer.create(pos)
	buffer.copy(buff, 0, cursor.buff, 0, pos)
	return buff
end

local function read_cursor(buff: buffer): Cursor
	return {
		pos = 0,
		buff = buff,
	}
end

local function writeu8(cursor: Cursor, value: number)
	buffer.writeu8(cursor.buff, cursor.pos, value)
	cursor.pos += 1
end

local function writeu16(cursor: Cursor, value: number)
	buffer.writeu16(cursor.buff, cursor.pos, value)
	cursor.pos += 2
end

local function writeu24(cursor: Cursor, value: number)
	local pos = cursor.pos

	buffer.writeu16(cursor.buff, pos, value / 2 ^ 8)
	pos += 2

	buffer.writeu8(cursor.buff, pos, value)
	cursor.pos = pos + 1
end

local function writeu32(cursor: Cursor, value: number)
	buffer.writeu32(cursor.buff, cursor.pos, value)
	cursor.pos += 4
end

local function writeu40(cursor: Cursor, value: number)
	local pos = cursor.pos

	buffer.writeu32(cursor.buff, pos, value / 2 ^ 8)
	pos += 4

	buffer.writeu8(cursor.buff, pos, value)
	cursor.pos = pos + 1
end

local function writeu48(cursor: Cursor, value: number)
	local pos = cursor.pos

	buffer.writeu32(cursor.buff, pos, value / 2 ^ 16)
	pos += 4

	buffer.writeu16(cursor.buff, pos, value)
	cursor.pos = pos + 2
end

local function writeu53(cursor: Cursor, value: number)
	local pos = cursor.pos

	buffer.writeu32(cursor.buff, pos, value / 2 ^ 24)
	pos += 4

	buffer.writeu16(cursor.buff, pos, value / 2 ^ 8)
	pos += 2

	buffer.writeu8(cursor.buff, pos, value)
	cursor.pos = pos + 1
end

local function readu8(cursor: Cursor): number
	local value = buffer.readu8(cursor.buff, cursor.pos)
	cursor.pos += 1
	return value
end

local function readu16(cursor: Cursor): number
	local value = buffer.readu16(cursor.buff, cursor.pos)
	cursor.pos += 2
	return value
end

local function readu24(cursor: Cursor): number
	local buff, pos = cursor.buff, cursor.pos

	local value = 2 ^ 8 * buffer.readu16(buff, pos)
	pos += 2

	value += buffer.readu8(buff, pos)
	cursor.pos = pos + 1

	return value
end

local function readu32(cursor: Cursor): number
	local value = buffer.readu32(cursor.buff, cursor.pos)
	cursor.pos += 4
	return value
end

local function readu40(cursor: Cursor): number
	local buff, pos = cursor.buff, cursor.pos

	local value = 2 ^ 8 * buffer.readu32(buff, pos)
	pos += 4

	value += buffer.readu8(buff, pos)
	cursor.pos = pos + 1

	return value
end

local function readu48(cursor: Cursor): number
	local buff, pos = cursor.buff, cursor.pos

	local value = 2 ^ 16 * buffer.readu32(buff, pos)
	pos += 4

	value += buffer.readu16(buff, pos)
	cursor.pos = pos + 2

	return value
end

local function readu53(cursor: Cursor): number
	local buff, pos = cursor.buff, cursor.pos

	local value = 2 ^ 24 * buffer.readu32(buff, pos)
	pos += 4

	value += 2 ^ 8 * buffer.readu16(buff, pos)
	pos += 2

	value += buffer.readu8(buff, pos)
	cursor.pos = pos + 1

	return value
end

local function writei8(cursor: Cursor, value: number)
	buffer.writei8(cursor.buff, cursor.pos, value)
	cursor.pos += 1
end

local function writei16(cursor: Cursor, value: number)
	buffer.writei16(cursor.buff, cursor.pos, value)
	cursor.pos += 2
end

local function writei24(cursor: Cursor, value: number)
	if value < 0 then
		value += 2 ^ 24
	end

	local pos = cursor.pos

	buffer.writeu16(cursor.buff, pos, value / 2 ^ 8)
	pos += 2

	buffer.writeu8(cursor.buff, pos, value)
	cursor.pos = pos + 1
end

local function writei32(cursor: Cursor, value: number)
	buffer.writei32(cursor.buff, cursor.pos, value)
	cursor.pos += 4
end

local function writei40(cursor: Cursor, value: number)
	if value < 0 then
		value += 2 ^ 40
	end

	local pos = cursor.pos

	buffer.writeu32(cursor.buff, pos, value / 2 ^ 8)
	pos += 4

	buffer.writeu8(cursor.buff, pos, value)
	cursor.pos = pos + 1
end

local function writei48(cursor: Cursor, value: number)
	if value < 0 then
		value += 2 ^ 48
	end

	local pos = cursor.pos

	buffer.writeu32(cursor.buff, pos, value / 2 ^ 16)
	pos += 4

	buffer.writeu16(cursor.buff, pos, value)
	cursor.pos = pos + 2
end

local function writei53(cursor: Cursor, value: number)
	if value < 0 then
		value += 2 ^ 53
	end

	local pos = cursor.pos

	buffer.writeu32(cursor.buff, pos, value / 2 ^ 24)
	pos += 4

	buffer.writeu16(cursor.buff, pos, value / 2 ^ 8)
	pos += 2

	buffer.writeu8(cursor.buff, pos, value)
	cursor.pos = pos + 1
end

local function readi8(cursor: Cursor): number
	local value = buffer.readi8(cursor.buff, cursor.pos)
	cursor.pos += 1
	return value
end

local function readi16(cursor: Cursor): number
	local value = buffer.readi16(cursor.buff, cursor.pos)
	cursor.pos += 2
	return value
end

local function readi24(cursor: Cursor): number
	local buff, pos = cursor.buff, cursor.pos

	local value = 2 ^ 8 * buffer.readu16(buff, pos)
	pos += 2

	value += buffer.readu8(buff, pos)
	cursor.pos = pos + 1

	if value >= 2 ^ 23 then
		return value - 2 ^ 24
	end

	return value
end

local function readi32(cursor: Cursor): number
	local value = buffer.readi32(cursor.buff, cursor.pos)
	cursor.pos += 4
	return value
end

local function readi40(cursor: Cursor): number
	local buff, pos = cursor.buff, cursor.pos

	local value = 2 ^ 8 * buffer.readu32(buff, pos)
	pos += 4

	value += buffer.readu8(buff, pos)
	cursor.pos = pos + 1

	if value >= 2 ^ 39 then
		return value - 2 ^ 40
	end

	return value
end

local function readi48(cursor: Cursor): number
	local buff, pos = cursor.buff, cursor.pos

	local value = 2 ^ 16 * buffer.readu32(buff, pos)
	pos += 4

	value += buffer.readu16(buff, pos)
	cursor.pos = pos + 2

	if value >= 2 ^ 47 then
		return value - 2 ^ 48
	end

	return value
end

local function readi53(cursor: Cursor): number
	local buff, pos = cursor.buff, cursor.pos

	local value = 2 ^ 24 * buffer.readu32(buff, pos)
	pos += 4

	value += 2 ^ 8 * buffer.readu16(buff, pos)
	pos += 2

	value += buffer.readu8(buff, pos)
	cursor.pos = pos + 1

	if value >= 2 ^ 52 then
		return value - 2 ^ 53
	end

	return value
end

local function writef16(cursor: Cursor, value: number)
	if value ~= value then
		buffer.writeu16(cursor.buff, cursor.pos, 0x7E01)
		cursor.pos += 2
		return
	elseif value == 0 then
		buffer.writeu16(cursor.buff, cursor.pos, 0x0000)
		cursor.pos += 2
		return
	end

	local sign = 0
	if value < 0 then
		sign = 0x8000
		value = -value
	end

	if value > 65504 then
		buffer.writeu16(cursor.buff, cursor.pos, bit32.bor(sign, 0x7C00))
		cursor.pos += 2
		return
	end

	local fraction, exponent = math.frexp(value)
	if exponent < -13 then
		fraction = fraction * math.ldexp(1, exponent + 13)
		exponent = 0
	else
		exponent = exponent + 14
		fraction = (fraction * 2 - 1)
	end

	buffer.writeu16(cursor.buff, cursor.pos, bit32.bor(sign, bit32.lshift(exponent, 10), fraction * 1024))

	cursor.pos += 2
end

local function writef32(cursor: Cursor, value: number)
	buffer.writef32(cursor.buff, cursor.pos, value)
	cursor.pos += 4
end

local function writef64(cursor: Cursor, value: number)
	buffer.writef64(cursor.buff, cursor.pos, value)
	cursor.pos += 8
end

local f16_lut = {}
do
	for value = 0, 2 ^ 16 - 1 do
		local banded = bit32.band(value, 0x7C00)
		if value == 0 then
			f16_lut[value] = (bit32.band(value, 0x8000) ~= 0) and -0 or 0
			continue
		elseif value == 0x7C00 then
			f16_lut[value] = math.huge
			continue
		elseif value == 0xFC00 then
			f16_lut[value] = -math.huge
			continue
		elseif (banded == 0x7C00) and (bit32.band(value, 0x03FF) ~= 0) then
			f16_lut[value] = 0 / 0
			continue
		end

		local sign = bit32.band(value, 0x8000) == 0 and 1 or -1
		local exponent = bit32.rshift(banded, 10)
		local fraction = bit32.band(value, 0x03FF) / 1024

		if exponent == 0 then
			f16_lut[value] = sign * math.ldexp(fraction, -14)
		else
			f16_lut[value] = sign * math.ldexp(1 + fraction, exponent - 15)
		end
	end
end

local function readf16(cursor: Cursor): number
	local value = f16_lut[buffer.readu16(cursor.buff, cursor.pos)]
	cursor.pos += 2
	return value
end

local function readf32(cursor: Cursor): number
	local value = buffer.readf32(cursor.buff, cursor.pos)
	cursor.pos += 4
	return value
end

local function readf64(cursor: Cursor): number
	local value = buffer.readf64(cursor.buff, cursor.pos)
	cursor.pos += 8
	return value
end

local function writevlq(cursor: Cursor, value: number)
	local pos = cursor.pos

	repeat
		local byte = value % 2 ^ 7
		value = (value - byte) / 2 ^ 7

		if value > 0 then
			byte += 2 ^ 7
		end

		buffer.writeu8(cursor.buff, pos, byte)
		pos += 1
	until value == 0

	cursor.pos = pos
end

local function readvlq(cursor: Cursor): number
	local buff, pos = cursor.buff, cursor.pos

	local result = 0
	local shift = 1

	repeat
		local byte = buffer.readu8(buff, pos)
		pos += 1

		local chunk = byte % 2 ^ 7

		result += chunk * shift
		shift *= 2 ^ 7
	until byte < 2 ^ 7

	cursor.pos = pos

	return result
end

local function writesvlq(cursor: Cursor, value: number)
	if value >= 0 then
		writevlq(cursor, value * 2)
	else
		writevlq(cursor, -value * 2 - 1)
	end
end

local function readsvlq(cursor: Cursor): number
	local value = readvlq(cursor)

	if value % 2 == 0 then
		return value / 2
	else
		return -(value + 1) / 2
	end
end

local function writebuffer(cursor: Cursor, value: buffer)
	local len = buffer.len(value)
	writevlq(cursor, len)
	buffer.copy(cursor.buff, cursor.pos, value, 0)
	cursor.pos += len
end

local function readbuffer(cursor: Cursor): buffer
	local len = readvlq(cursor)
	local result = buffer.create(len)
	buffer.copy(result, 0, cursor.buff, cursor.pos, len)
	cursor.pos += len
	return result
end

local function writebool(
	cursor: Cursor,
	a: boolean,
	b: boolean?,
	c: boolean?,
	d: boolean?,
	e: boolean?,
	f: boolean?,
	g: boolean?,
	h: boolean?
)
	buffer.writeu8(
		cursor.buff,
		cursor.pos,
		(a and 2 ^ 0 or 0)
			+ (b and 2 ^ 1 or 0)
			+ (c and 2 ^ 2 or 0)
			+ (d and 2 ^ 3 or 0)
			+ (e and 2 ^ 4 or 0)
			+ (f and 2 ^ 5 or 0)
			+ (g and 2 ^ 6 or 0)
			+ (h and 2 ^ 7 or 0)
	)

	cursor.pos += 1
end

local function readbool(cursor: Cursor): (boolean, boolean, boolean, boolean, boolean, boolean, boolean, boolean)
	local value = buffer.readu8(cursor.buff, cursor.pos)
	cursor.pos += 1

	return bit32.band(value, 2 ^ 0) ~= 0,
		bit32.band(value, 2 ^ 1) ~= 0,
		bit32.band(value, 2 ^ 2) ~= 0,
		bit32.band(value, 2 ^ 3) ~= 0,
		bit32.band(value, 2 ^ 4) ~= 0,
		bit32.band(value, 2 ^ 5) ~= 0,
		bit32.band(value, 2 ^ 6) ~= 0,
		bit32.band(value, 2 ^ 7) ~= 0
end

local function writebool_simple(cursor: Cursor, value: boolean)
	buffer.writeu8(cursor.buff, cursor.pos, value and 1 or 0)
	cursor.pos += 1
end

local function readboool_simple(cursor: Cursor): boolean
	local value = buffer.readu8(cursor.buff, cursor.pos)
	cursor.pos += 1
	return value == 1
end

local function writestring(cursor: Cursor, value: string)
	local len = string.len(value)
	writevlq(cursor, len)
	buffer.writestring(cursor.buff, cursor.pos, value)
	cursor.pos += len
end

local function readstring(cursor: Cursor): string
	local len = readvlq(cursor)
	local value = buffer.readstring(cursor.buff, cursor.pos, len)
	cursor.pos += len
	return value
end

local function writecolor3(cursor: Cursor, value: Color3)
	local pos = cursor.pos

	buffer.writeu8(cursor.buff, pos, value.R * 255)
	pos += 1

	buffer.writeu8(cursor.buff, pos, value.G * 255)
	pos += 1

	buffer.writeu8(cursor.buff, pos, value.B * 255)
	cursor.pos = pos + 1
end

local function readcolor3(cursor: Cursor): Color3
	local buff, pos = cursor.buff, cursor.pos

	local r = buffer.readu8(buff, pos)
	pos += 1

	local g = buffer.readu8(buff, pos)
	pos += 1

	local b = buffer.readu8(buff, pos)
	cursor.pos = pos + 1

	return Color3.fromRGB(r, g, b)
end

local function writeopt<T>(cursor: Cursor, write_method: (cursor: Cursor, value: T) -> (), value: T?)
	if value == nil then
		buffer.writeu8(cursor.buff, cursor.pos, 0)
		cursor.pos += 1
	else
		buffer.writeu8(cursor.buff, cursor.pos, 1)
		cursor.pos += 1

		write_method(cursor, value)
	end
end

local function readopt<T>(cursor: Cursor, read_method: (cursor: Cursor) -> T): T?
	local is_present = buffer.readu8(cursor.buff, cursor.pos)
	cursor.pos += 1

	if is_present == 1 then
		return read_method(cursor)
	else
		return nil
	end
end

local function mark_opt<T>(inner: Serdes<T>): Serdes<T?>
	local copy = table.clone(inner)
	copy.optional = true
	return copy
end

local u8_serdes: Serdes<number> = {
	write = writeu8,
	read = readu8,
}

local u16_serdes: Serdes<number> = {
	write = writeu16,
	read = readu16,
}

local u24_serdes: Serdes<number> = {
	write = writeu24,
	read = readu24,
}

local u32_serdes: Serdes<number> = {
	write = writeu32,
	read = readu32,
}

local u40_serdes: Serdes<number> = {
	write = writeu40,
	read = readu40,
}

local u48_serdes: Serdes<number> = {
	write = writeu48,
	read = readu48,
}

local u53_serdes: Serdes<number> = {
	write = writeu53,
	read = readu53,
}

local i8_serdes: Serdes<number> = {
	write = writei8,
	read = readi8,
}

local i16_serdes: Serdes<number> = {
	write = writei16,
	read = readi16,
}

local i24_serdes: Serdes<number> = {
	write = writei24,
	read = readi24,
}

local i32_serdes: Serdes<number> = {
	write = writei32,
	read = readi32,
}

local i40_serdes: Serdes<number> = {
	write = writei40,
	read = readi40,
}

local i48_serdes: Serdes<number> = {
	write = writei48,
	read = readi48,
}

local i53_serdes: Serdes<number> = {
	write = writei53,
	read = readi53,
}

local f16_serdes: Serdes<number> = {
	write = writef16,
	read = readf16,
}

local f32_serdes: Serdes<number> = {
	write = writef32,
	read = readf32,
}

local f64_serdes: Serdes<number> = {
	write = writef64,
	read = readf64,
}

local vlq_serdes: Serdes<number> = {
	write = writevlq,
	read = readvlq,
}

local svlq_serdes: Serdes<number> = {
	write = writesvlq,
	read = readsvlq,
}

local buffer_serdes: Serdes<buffer> = {
	write = writebuffer,
	read = readbuffer,
}

local string_serdes: Serdes<string> = {
	write = writestring,
	read = readstring,
}

local bool_serdes: TupleSerdes<...boolean> = {
	write = writebool,
	read = readbool,
}

local bool_simple_serdes: Serdes<boolean> = {
	write = writebool_simple,
	read = readboool_simple,
	boolean = true,
}

local color3_serdes: Serdes<Color3> = {
	write = writecolor3,
	read = readcolor3,
}

local literal_serdes_cache = {}
local function literal_serdes_hidden<T>(literals: { T }): Serdes<T>
	if literal_serdes_cache[literals] then
		return literal_serdes_cache[literals]
	end

	if #literals > 255 then
		error(string.format("cannot have more than 255 literals, got %d", #literals))
	end

	local inverse_literals = {}
	for i, v in literals do
		inverse_literals[v] = i
	end

	local serdes: Serdes<T> = {
		write = function(cursor, value: T)
			local index = inverse_literals[value]
			buffer.writeu8(cursor.buff, cursor.pos, index - 1)
			cursor.pos += 1
		end,
		read = function(cursor)
			local index = buffer.readu8(cursor.buff, cursor.pos)
			cursor.pos += 1
			return literals[index + 1]
		end,
	}

	literal_serdes_cache[literals] = serdes

	return serdes
end

local function literal_serdes<T>(literals: { T } | { "" }): Serdes<StripEmptyLiterals<T>>
	return literal_serdes_hidden(literals) :: any
end

local vector_serdes_cache = {}
local function vector3_serdes(number_serdes: Serdes<number>): Serdes<Vector3>
	if vector_serdes_cache[number_serdes] then
		return vector_serdes_cache[number_serdes]
	end

	local write, read = number_serdes.write, number_serdes.read

	local serdes: Serdes<Vector3> = {
		write = function(cursor, value: Vector3)
			write(cursor, value.X)
			write(cursor, value.Y)
			write(cursor, value.Z)
		end,
		read = function(cursor)
			return Vector3.new(read(cursor), read(cursor), read(cursor))
		end,
	}

	vector_serdes_cache[number_serdes] = serdes

	return serdes
end

local opt_serdes_cache = {}
local function opt_serdes<T>(inner: Serdes<T>): Serdes<T?>
	if opt_serdes_cache[inner] then
		return opt_serdes_cache[inner]
	end

	local write, read = inner.write, inner.read

	local serdes: Serdes<T?> = {
		write = function(cursor, value: T?)
			if value == nil then
				buffer.writeu8(cursor.buff, cursor.pos, 0)
				cursor.pos += 1
			else
				buffer.writeu8(cursor.buff, cursor.pos, 1)
				cursor.pos += 1

				write(cursor, value)
			end
		end,
		read = function(cursor)
			local is_present = buffer.readu8(cursor.buff, cursor.pos)
			cursor.pos += 1

			if is_present == 1 then
				return read(cursor)
			else
				return nil
			end
		end,
	}

	opt_serdes_cache[inner] = serdes

	return serdes
end

local function get_unsigned_serdes_for_size(byte_count: number): Serdes<number>?
	if byte_count <= 8 then
		return u8_serdes
	elseif byte_count <= 16 then
		return u16_serdes
	elseif byte_count <= 24 then
		return u24_serdes
	elseif byte_count <= 32 then
		return u32_serdes
	end

	return nil
end

local function simple_struct<T>(fields: { StructField }): Serdes<T>
	return {
		write = function(cursor, value)
			for _, inner in fields do
				inner.write(cursor, value[inner.name])
			end
		end,
		read = function(cursor)
			local result = {}
			for _, inner in fields do
				result[inner.name] = inner.read(cursor)
			end
			return result
		end,
	}
end

local function optional_struct<T>(
	fields: { StructField },
	opt_fields: { SpecialStructField },
	opt_serdes: Serdes<number>
): Serdes<T>
	local write_opt, read_opt = opt_serdes.write, opt_serdes.read

	return {
		write = function(cursor, value)
			local byte = 0
			for _, inner in opt_fields do
				local field_value = value[inner.name]
				if field_value ~= nil then
					byte = bit32.bor(byte, inner.bitmask)
				end
			end

			write_opt(cursor, byte)

			for _, inner in opt_fields do
				local field_value = value[inner.name]
				if field_value ~= nil then
					inner.write(cursor, field_value)
				end
			end

			for _, inner in fields do
				inner.write(cursor, value[inner.name])
			end
		end,
		read = function(cursor)
			local result = {}
			local byte = read_opt(cursor)

			for _, inner in opt_fields do
				if bit32.band(byte, inner.bitmask) ~= 0 then
					result[inner.name] = inner.read(cursor)
				end
			end

			for _, inner in fields do
				result[inner.name] = inner.read(cursor)
			end

			return result
		end,
	}
end

local function bool_struct<T>(
	fields: { StructField },
	bool_fields: { SpecialStructField },
	bool_serdes: Serdes<number>
): Serdes<T>
	local write_bool, read_bool = bool_serdes.write, bool_serdes.read

	return {
		write = function(cursor, value)
			local byte = 0
			for _, inner in bool_fields do
				if value[inner.name] == true then
					byte = bit32.bor(byte, inner.bitmask)
				end
			end

			write_bool(cursor, byte)

			for _, inner in fields do
				inner.write(cursor, value[inner.name])
			end
		end,
		read = function(cursor)
			local result = {}
			local byte = read_bool(cursor)

			for _, inner in bool_fields do
				result[inner.name] = bit32.band(byte, inner.bitmask) ~= 0 and true or false
			end

			for _, inner in fields do
				result[inner.name] = inner.read(cursor)
			end

			return result
		end,
	}
end

function optional_bool_struct<T>(
	fields: { StructField },
	opt_fields: { SpecialStructField },
	bool_fields: { SpecialStructField },
	opt_bool_fields: { SpecialStructField },
	opt_serdes: Serdes<number>,
	bool_serdes: Serdes<number>
): Serdes<T>
	local write_opt, read_opt = opt_serdes.write, opt_serdes.read
	local write_bool, read_bool = bool_serdes.write, bool_serdes.read

	return {
		write = function(cursor, value)
			local opt_byte = 0
			local bool_byte = 0

			for _, inner in opt_fields do
				local field_value = value[inner.name]
				if field_value ~= nil then
					opt_byte = bit32.bor(opt_byte, inner.bitmask)
				end
			end

			for _, inner in bool_fields do
				if value[inner.name] == true then
					bool_byte = bit32.bor(bool_byte, inner.bitmask)
				end
			end

			for _, inner in opt_bool_fields do
				local state = value[inner.name]
				if state ~= nil then
					opt_byte = bit32.bor(opt_byte, inner.bitmask)

					if state == true then
						bool_byte = bit32.bor(bool_byte, inner.bitmask)
					end
				end
			end

			write_opt(cursor, opt_byte)
			write_bool(cursor, bool_byte)

			for _, inner in opt_fields do
				local field_value = value[inner.name]
				if field_value ~= nil then
					inner.write(cursor, field_value)
				end
			end

			for _, inner in fields do
				inner.write(cursor, value[inner.name])
			end
		end,
		read = function(cursor)
			local result = {}
			local opt_byte = read_opt(cursor)
			local bool_byte = read_bool(cursor)

			for _, inner in opt_fields do
				if bit32.band(opt_byte, inner.bitmask) ~= 0 then
					result[inner.name] = inner.read(cursor)
				end
			end

			for _, inner in opt_bool_fields do
				if bit32.band(opt_byte, inner.bitmask) ~= 0 then
					result[inner.name] = bit32.band(bool_byte, inner.bitmask) ~= 0
				end
			end

			for _, inner in bool_fields do
				result[inner.name] = bit32.band(bool_byte, inner.bitmask) ~= 0
			end

			for _, inner in fields do
				result[inner.name] = inner.read(cursor)
			end

			return result
		end,
	}
end

local struct_serdes_cache = {}
local function struct_serdes_hidden<T>(struct: T): Serdes<T>
	if struct_serdes_cache[struct] then
		return struct_serdes_cache[struct]
	end

	local fields: { StructField } = {}
	local opt_fields: { SpecialStructField } = {}
	local bool_fields: { SpecialStructField } = {}
	local opt_bool_fields: { SpecialStructField } = {}

	local opt_count = 0
	local bool_count = 0

	for name, inner in struct :: { [string]: Serdes<any> } do
		if inner.optional and inner.boolean then
			table.insert(
				opt_bool_fields,
				{
					name = name,
					write = inner.write,
					read = inner.read,
					bitmask = bit32.lshift(1, opt_count),
				} :: SpecialStructField
			)

			opt_count += 1
			bool_count += 1
		else
			if inner.optional then
				table.insert(
					opt_fields,
					{
						name = name,
						write = inner.write,
						read = inner.read,
						bitmask = bit32.lshift(1, opt_count),
					} :: SpecialStructField
				)

				opt_count += 1
			elseif inner.boolean then
				table.insert(
					bool_fields,
					{
						name = name,
						write = inner.write,
						read = inner.read,
						bitmask = bit32.lshift(1, bool_count),
					} :: SpecialStructField
				)

				bool_count += 1
			else
				table.insert(
					fields,
					{
						name = name,
						write = inner.write,
						read = inner.read,
					} :: StructField
				)
			end
		end
	end

	table.sort(fields, function(a: StructField, b)
		return a.name < b.name
	end)
	table.sort(opt_fields, function(a: SpecialStructField, b)
		return a.name < b.name
	end)
	table.sort(bool_fields, function(a: StructField, b)
		return a.name < b.name
	end)
	table.sort(opt_bool_fields, function(a: SpecialStructField, b)
		return a.name < b.name
	end)

	local bool_serdes = get_unsigned_serdes_for_size(bool_count)
	assert(bool_serdes, "cannot have more than 32 booleans in a struct")

	local opt_serdes = get_unsigned_serdes_for_size(opt_count)
	assert(opt_serdes, "cannot have more than 32 optional fields in a struct")

	local serdes: Serdes<T>

	local has_bools, has_opts = bool_count > 0, opt_count > 0
	if has_bools and has_opts then
		serdes = optional_bool_struct(fields, opt_fields, bool_fields, opt_bool_fields, opt_serdes, bool_serdes)
	else
		if has_opts then
			serdes = optional_struct(fields, opt_fields, opt_serdes)
		elseif has_bools then
			serdes = bool_struct(fields, bool_fields, bool_serdes)
		else
			serdes = simple_struct(fields)
		end
	end

	struct_serdes_cache[struct] = serdes

	return serdes
end

local function struct_serdes<T>(struct: T): Serdes<StructTransformer<T>>
	return struct_serdes_hidden(struct)
end

local array_serdes_cache = {}
local function array_serdes<T>(element_serdes: Serdes<T>): Serdes<{ T }>
	if array_serdes_cache[element_serdes] then
		return array_serdes_cache[element_serdes]
	end

	local write, read = element_serdes.write, element_serdes.read

	local serdes: Serdes<{ T }> = {
		write = function(cursor, value: { T })
			writevlq(cursor, #value)
			for _, entry in value do
				write(cursor, entry)
			end
		end,
		read = function(cursor)
			local len = readvlq(cursor)
			local result = table.create(len)
			for i = 1, len do
				table.insert(result, read(cursor))
			end
			return result
		end,
	}

	array_serdes_cache[element_serdes] = serdes

	return serdes
end

local map_serdes_cache = {}
local function map_serdes<K, IK, V, IV>(key_serdes: Serdes<K, IK>, value_serdes: Serdes<V, IV>): Serdes<{ [IK]: IV }>
	if map_serdes_cache[key_serdes] and map_serdes_cache[key_serdes][value_serdes] then
		return map_serdes_cache[key_serdes][value_serdes]
	end

	local key_write, key_read = key_serdes.write, key_serdes.read
	local value_write, value_read = value_serdes.write, value_serdes.read

	local serdes: Serdes<{ [K]: V }> = {
		write = function(cursor, value: { [K]: V })
			local len = 0
			for key, entry in value do
				len += 1
			end

			writevlq(cursor, len)

			for key, entry in value do
				key_write(cursor, key)
				value_write(cursor, entry)
			end
		end,
		read = function(cursor)
			local len = readvlq(cursor)
			local map = {}

			for i = 1, len do
				map[key_read(cursor)] = value_read(cursor)
			end

			return map
		end,
	}

	map_serdes_cache[key_serdes] = { [value_serdes] = serdes }

	return serdes
end

local id_to_rotation = {
	CFrame.Angles(0, 0, 0),
	CFrame.Angles(math.rad(90), 0, 0),
	CFrame.Angles(0, math.rad(180), math.rad(180)),
	CFrame.Angles(math.rad(-90), 0, 0),
	CFrame.Angles(0, math.rad(180), math.rad(90)),
	CFrame.Angles(0, math.rad(90), math.rad(90)),
	CFrame.Angles(0, 0, math.rad(90)),
	CFrame.Angles(0, math.rad(-90), math.rad(90)),
	CFrame.Angles(math.rad(-90), math.rad(-90), 0),
	CFrame.Angles(0, math.rad(-90), 0),
	CFrame.Angles(math.rad(90), math.rad(-90), 0),
	CFrame.Angles(0, math.rad(90), math.rad(180)),
	CFrame.Angles(0, math.rad(-90), math.rad(180)),
	CFrame.Angles(0, math.rad(180), 0),
	CFrame.Angles(math.rad(-90), math.rad(-180), 0),
	CFrame.Angles(0, 0, math.rad(180)),
	CFrame.Angles(math.rad(90), math.rad(180), 0),
	CFrame.Angles(0, 0, math.rad(-90)),
	CFrame.Angles(0, math.rad(-90), math.rad(-90)),
	CFrame.Angles(0, math.rad(-180), math.rad(-90)),
	CFrame.Angles(0, math.rad(90), math.rad(-90)),
	CFrame.Angles(math.rad(90), math.rad(90), 0),
	CFrame.Angles(0, math.rad(90), 0),
	CFrame.Angles(math.rad(-90), math.rad(90), 0),
}

local rotation_to_id: { [number]: { [number]: { [number]: number } } } = {}
do
	for id, cframe in id_to_rotation do
		local x, y, z = cframe:ToOrientation()

		rotation_to_id[x] = rotation_to_id[x] or {}
		rotation_to_id[x][y] = rotation_to_id[x][y] or {}
		rotation_to_id[x][y][z] = id
	end
end

local cframe_serdes_cache = {}
local function cframe_serdes(position_serdes: Serdes<number>, position_scale: number?): Serdes<CFrame>
	if cframe_serdes_cache[position_serdes] then
		warn("cached cframe codecs may not have the same position_scale if a different position_scale was defined")
		return cframe_serdes_cache[position_serdes]
	end

	local position_write, position_read = position_serdes.write, position_serdes.read

	local scale = position_scale or 1

	local serdes: Serdes<CFrame> = {
		write = function(cursor, value: CFrame)
			local rot_x, rot_y, rot_z = value:ToOrientation()
			local id = rotation_to_id[rot_x] and rotation_to_id[rot_x][rot_y] and rotation_to_id[rot_x][rot_y][rot_z]

			if id then
				buffer.writeu8(cursor.buff, cursor.pos, id)
				cursor.pos += 1
			else
				local pos = cursor.pos

				buffer.writeu8(cursor.buff, pos, 0)
				pos += 1

				local qx, qy, qz
				local axis, angle = value:ToAxisAngle()
				axis = axis.Magnitude > 1e-5 and axis.Unit or Vector3.xAxis

				local ha = angle / 2
				local sha = math.sin(ha)

				local x = sha * axis.X
				local y = sha * axis.Y
				local z = sha * axis.Z
				local w = math.cos(ha)

				local length = math.sqrt(x * x + y * y + z * z + w * w)
				if length < 1e-5 then
					qx, qy, qz = 0, 0, 0
				else
					qx, qy, qz = x / length, y / length, z / length
				end

				buffer.writei16(cursor.buff, pos, math.floor(qx * (2 ^ 15 - 1) + 0.5))
				pos += 2

				buffer.writei16(cursor.buff, pos, math.floor(qy * (2 ^ 15 - 1) + 0.5))
				pos += 2

				buffer.writei16(cursor.buff, pos, math.floor(qz * (2 ^ 15 - 1) + 0.5))
				cursor.pos = pos + 2
			end

			position_write(cursor, value.X * scale)
			position_write(cursor, value.Y * scale)
			position_write(cursor, value.Z * scale)
		end,
		read = function(cursor)
			local id = buffer.readu8(cursor.buff, cursor.pos)
			cursor.pos += 1

			local angles = id_to_rotation[id]
			if angles then
				return CFrame.new(
					position_read(cursor) / scale,
					position_read(cursor) / scale,
					position_read(cursor) / scale
				) * angles
			else
				local buff, pos = cursor.buff, cursor.pos

				local qx = buffer.readi16(buff, pos) / (2 ^ 15 - 1)
				pos += 2

				local qy = buffer.readi16(buff, pos) / (2 ^ 15 - 1)
				pos += 2

				local qz = buffer.readi16(buff, pos) / (2 ^ 15 - 1)
				cursor.pos = pos + 2

				local w = math.sqrt(math.max(0, 1 - qx * qx - qy * qy - qz * qz))

				local x, y, z =
					position_read(cursor) / scale, position_read(cursor) / scale, position_read(cursor) / scale

				return CFrame.new(x, y, z, qx, qy, qz, w)
			end
		end,
	}

	cframe_serdes_cache[position_serdes] = serdes

	return serdes
end

local variant_serdes_cache = {}
local function variant_serdes_hidden<T>(variants: T): Serdes<T>
	if variant_serdes_cache[variants] then
		return variant_serdes_cache[variants]
	end

	local literals: { string } = {}
	for kind in variants :: { [string]: Serdes<any> } do
		table.insert(literals, kind)
	end

	local kind_serdes = literal_serdes_hidden(literals)
	local kind_write, kind_read = kind_serdes.write, kind_serdes.read

	local serdes: Serdes<{ kind: string, value: any }> = {
		write = function(cursor, value)
			local kind = value.kind
			local payload = value.value

			local inner = (variants :: { [string]: Serdes<any> })[kind]
			kind_write(cursor, kind)
			inner.write(cursor, payload)
		end,

		read = function(cursor)
			local kind = kind_read(cursor)
			local inner = (variants :: { [string]: Serdes<any> })[kind]
			local payload = inner.read(cursor)

			return {
				kind = kind,
				value = payload,
			}
		end,
	}

	variant_serdes_cache[variants] = serdes

	return serdes
end

local function variant_serdes<T>(variants: T): Serdes<VariantTransformer<T>>
	return variant_serdes_hidden(variants)
end

local bitarray_serdes_cache = {}
local function bitarray_serdes(byte_count: number): Serdes<{ boolean }>
	if bitarray_serdes_cache[byte_count] then
		return bitarray_serdes_cache[byte_count]
	end

	local serdes: Serdes<{ boolean }> = {
		write = function(cursor, value: { boolean })
			for i = 0, byte_count - 1 do
				local j = i * 8
				writebool(
					cursor,
					value[j + 1],
					value[j + 2],
					value[j + 3],
					value[j + 4],
					value[j + 5],
					value[j + 6],
					value[j + 7],
					value[j + 8]
				)
			end
		end,
		read = function(cursor)
			local result = table.create(byte_count * 8, false) :: { boolean }
			for i = 0, byte_count - 1 do
				local j = i * 8
				result[j + 1], result[j + 2], result[j + 3], result[j + 4], result[j + 5], result[j + 6], result[j + 7], result[j + 8] =
					readbool(cursor)
			end
			return result
		end,
	}

	bitarray_serdes_cache[byte_count] = serdes

	return serdes
end

local set_serdes_cache = {}
local function set_serdes_hidden(set: { string }): Serdes<{ [string]: boolean }>
	if set_serdes_cache[set] then
		return set_serdes_cache[set]
	end

	local name_to_index = {}
	for i, name in set :: { string } do
		name_to_index[name] = i
	end

	local len = #set
	local bitarray = bitarray_serdes(math.ceil(len / 8))
	local bitarray_write, bitarray_read = bitarray.write, bitarray.read

	local serdes: Serdes<{ [string]: boolean }> = {
		write = function(cursor, value: { [string]: boolean })
			local bools = table.create(len, false)

			for name, bool in value do
				if bool then
					bools[name_to_index[name]] = true
				end
			end

			bitarray_write(cursor, bools :: { boolean })
		end,
		read = function(cursor)
			local bools = bitarray_read(cursor)
			local result = {}

			for i, name in set :: { string } do
				if bools[i] == true then
					result[name] = true
				end
			end

			return result
		end,
	}

	set_serdes_cache[set] = serdes

	return serdes
end

local function set_serdes<T>(set: { T } | { "" }): Serdes<SetTransformer<T>>
	return set_serdes_hidden(set :: any) :: any
end

-- ADDONS:

local key_serdes_cache = {}
local function keys_serdes(tbl: { [string]: any }): Serdes<string>
	if key_serdes_cache[tbl] then
		return key_serdes_cache[tbl]
	end

	local id_to_key = {}
	local key_to_id = {}

	for key in tbl do
		table.insert(id_to_key, key)
	end
	table.sort(id_to_key)

	for i, key in id_to_key do
		key_to_id[key] = i
	end

	local id_write = u8_serdes.write
	local id_read = u8_serdes.read

	local serdes: Serdes<string> = {
		write = function(cursor, value: string): ()
			id_write(cursor, key_to_id[value])
		end,

		read = function(cursor): string
			return id_to_key[id_read(cursor)]
		end,
	}

	key_serdes_cache[tbl] = serdes

	return serdes
end

local function bitfield_serdes<T>(bitfield: { [T]: any }): Serdes<{ [T]: boolean }>
	local fields = {}
	for field_name in bitfield do
		table.insert(fields, field_name)
	end

	return set_serdes_hidden(fields)
end

return {
	write_cursor = write_cursor,
	read_cursor = read_cursor,
	finalize = finalize,

	writeu8 = writeu8,
	writeu16 = writeu16,
	writeu24 = writeu24,
	writeu32 = writeu32,
	writeu40 = writeu40,
	writeu48 = writeu48,
	writeu53 = writeu53,
	readu8 = readu8,
	readu16 = readu16,
	readu24 = readu24,
	readu32 = readu32,
	readu40 = readu40,
	readu48 = readu48,
	readu53 = readu53,

	writei8 = writei8,
	writei16 = writei16,
	writei24 = writei24,
	writei32 = writei32,
	writei40 = writei40,
	writei48 = writei48,
	writei53 = writei53,
	readi8 = readi8,
	readi16 = readi16,
	readi24 = readi24,
	readi32 = readi32,
	readi40 = readi40,
	readi48 = readi48,
	readi53 = readi53,

	writef16 = writef16,
	writef32 = writef32,
	writef64 = writef64,
	readf16 = readf16,
	readf32 = readf32,
	readf64 = readf64,

	writevlq = writevlq,
	readvlq = readvlq,

	writebuffer = writebuffer,
	readbuffer = readbuffer,

	writebool = writebool,
	readbool = readbool,

	writestring = writestring,
	readstring = readstring,

	writecolor3 = writecolor3,
	readcolor3 = readcolor3,

	writeopt = writeopt,
	readopt = readopt,
	mark_opt = mark_opt,

	u8 = u8_serdes,
	u16 = u16_serdes,
	u24 = u24_serdes,
	u32 = u32_serdes,
	u40 = u40_serdes,
	u48 = u48_serdes,
	u53 = u53_serdes,

	i8 = i8_serdes,
	i16 = i16_serdes,
	i24 = i24_serdes,
	i32 = i32_serdes,
	i40 = i40_serdes,
	i48 = i48_serdes,
	i53 = i53_serdes,

	f16 = f16_serdes,
	f32 = f32_serdes,
	f64 = f64_serdes,

	vlq = vlq_serdes,
	svlq = svlq_serdes,

	buffer = buffer_serdes,

	bool = bool_serdes,
	bool_simple = bool_simple_serdes,

	string = string_serdes,

	color3 = color3_serdes,

	literal = literal_serdes,
	vector3 = vector3_serdes,
	opt = opt_serdes,
	struct = struct_serdes,
	array = array_serdes,
	map = map_serdes,
	cframe = cframe_serdes,
	variant = variant_serdes,
	bitarray = bitarray_serdes,
	set = set_serdes,
	keys = keys_serdes,
	bitfield = bitfield_serdes,
}
