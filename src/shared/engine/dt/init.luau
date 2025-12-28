--[[
    Wrapping a set of fields with a data table enables delta compression
]]
local types = require("@self/types")
local serdes = require("@self/serdes")
local world = require("./world")

export type Serdes<T = any, Input = T> = types.Serdes<T, Input>
export type Field<T = any, Input = T> = Serdes<T, Input>
export type Cursor = types.Cursor
export type ReplicationContext = types.ReplicationContext
export type FieldTransformer<Input = any, Output = any> = types.FieldTransformer<Input, Output>
export type FieldFilter<T = any> = types.FieldFilter<T>
export type DataTable<T = any> = types.DataTable<T>
export type FieldOptions<T = any> = types.FieldOptions<T>
export type FieldsDeclaration = types.FieldsDeclaration

local FIELD_ORDER_KEY = "__field_order_override__"

local dt = {
	u8 = serdes.u8,
	u16 = serdes.u16,
	u32 = serdes.u32,
	i8 = serdes.i8,
	i16 = serdes.i16,
	i32 = serdes.i32,
	f16 = serdes.f16,
	f32 = serdes.f32,
	f64 = serdes.f64,
	bool = serdes.bool_simple,
	string = serdes.string,
	vec3 = serdes.vector3(serdes.f32),
	cframe = serdes.cframe(serdes.f32),
	array = serdes.array,
	map = serdes.map,
	struct = serdes.struct,
	bitfield = serdes.bitfield,
	set = serdes.set,
	keys = serdes.keys,
	variant = serdes.variant,

	player_id = serdes.u8,

	FAIL = nil,
	PASS = newproxy(),

	FIELD_ORDER = FIELD_ORDER_KEY,
}

local function get_comparator(order_override: { [string]: number }?): (string, string) -> boolean
	return function(a: string, b: string): boolean
		if order_override then
			return (order_override[a] or -math.huge) < (order_override[b] or -math.huge)
		else
			return a < b
		end
	end
end

@native
function dt.new<T>(fields: FieldsDeclaration): DataTable<T>
	local comparator = get_comparator(fields[FIELD_ORDER_KEY] :: any)

	-- For building the base struct and bitfield serdes
	-- We have to exclude the orders
	local stripped_fields = {} :: { [string]: DataTable | Field }

	local field_order = {} :: { string }

	for field_name, field in fields do
		if field_name == FIELD_ORDER_KEY then
			continue
		end

		stripped_fields[field_name] = field
		table.insert(field_order, field_name)
	end
	table.sort(field_order, comparator)

	-- For full serdes
	local struct = dt.struct(stripped_fields)

	-- For delta bits
	local bitfield = dt.bitfield(stripped_fields)
	local write_bitfield, read_bitfield = bitfield.write, bitfield.read

	-- Calls transformers for all children fields
	@native
	local function transform(data: any, target: any, dt_field_name: string?)
		for i, field_name in field_order do
			local value = data[field_name]
			local field = fields[field_name]
			local transformer = field.transformer

			if transformer then
				-- The field is nil, so don't transform
				if value == nil and not transformer.transforms_nil then
					continue
				end

				if dt.is_data_table(field) then
					transformer.transform(value)
				else
					data[field_name] = transformer.transform(value)
				end
			end
		end

		return data
	end

	@native
	local function reconcile(data: any, target: any, dt_field_name: string?)
		for i, field_name in field_order do
			local value = data[field_name]
			if value == nil then
				continue
			end

			local field = fields[field_name]
			local transformer = field.transformer

			if transformer then
				if dt.is_data_table(field) then -- Recurse
					transformer.reconcile(value, target[field_name])
				else
					transformer.reconcile(value, target, field_name)
				end
			else
				target[field_name] = value
			end
		end
	end

	@native
	local function filter(context: ReplicationContext, field_name: string?): T?
		local root_fields = context.fields
		for field_name, field_value in root_fields do
			local field = fields[field_name]
			if field == nil then
				continue
			end

			local condition = field.filter
			if condition then
				local result

				if dt.is_data_table(field) then
					context.fields = field_value -- Recurse with inner fields (this is really hacky)
					result = condition(context, field_name)
					context.fields = root_fields
				else
					result = condition(context, field_name)
				end

				-- Remove the field from staging
				if result == dt.FAIL or result == nil then
					context.fields[field_name] = nil
				end

				-- The field is fine as is
				if result == dt.PASS then
					continue
				end

				context.fields[field_name] = result
			end
		end

		-- No fields to send, so send nothing at all
		if not next(context.fields) then
			return dt.FAIL
		end

		return dt.PASS
	end

	@native
	local function write_deltas(cursor: Cursor, deltas: any)
		write_bitfield(cursor, deltas)

		for i, field_name in field_order do
			if deltas[field_name] == nil then -- Field is not present: skip
				continue
			end

			local field = fields[field_name]
			if dt.is_data_table(field) then
				field.write_deltas(cursor, deltas[field_name])
			else
				field.write(cursor, deltas[field_name])
			end
		end
	end

	@native
	local function read_deltas(cursor: Cursor): any
		local changed_keys = read_bitfield(cursor)
		local deltas = {}

		for i, field_name in field_order do
			if not changed_keys[field_name] then
				continue
			end

			local field = fields[field_name]
			if dt.is_data_table(field) then
				deltas[field_name] = field.read_deltas(cursor)
			else
				deltas[field_name] = field.read(cursor)
			end
		end

		return deltas
	end

	-- If any of the child fields has a filter attached, the parent is not cacheable
	local is_cacheable = true
	for field_name, field in fields do
		if (dt.is_data_table(field) and not field.is_cacheable) or (not dt.is_data_table(field) and field.filter) then
			is_cacheable = false
			break
		end
	end

	return {
		write = struct.write,
		read = struct.read,

		write_deltas = write_deltas,
		read_deltas = read_deltas,

		fields = fields,
		field_order = field_order,

		transformer = {
			transform = transform,
			reconcile = reconcile,
		},

		filter = filter,

		is_cacheable = is_cacheable,
	}
end

function dt.is_data_table(object: any): boolean
	return object.fields ~= nil
end

function dt.orders(t: { [string]: number }): any
	return t
end

local function compose_filters(field: Field, filter: FieldFilter)
	if dt.is_data_table(field) then
		local base_filter = field.filter :: FieldFilter

		field.filter = function(context: ReplicationContext, field_name: string?)
			-- Call the new filter first
			if filter(context, field_name) == dt.FAIL then
				return dt.FAIL
			end

			return base_filter(context, field_name)
		end
	else -- For non DT fields, override the filter
		field.filter = filter
	end
end

local function compose_transformers(field: Field, transformer: FieldTransformer)
	if dt.is_data_table(field) then -- Data tables already have a transformer
		local base_transformer = field.transformer :: FieldTransformer
		local base_transform = base_transformer.transform
		local base_reconcile = base_transformer.reconcile

		-- First call the base transform, then the outer one we provided
		base_transformer.transform = function(value: any)
			base_transform(value)
			transformer.transform(value)
		end

		base_transformer.reconcile = function(value: any, target: any, field_name: string?)
			base_reconcile(value, target, field_name)
			transformer.reconcile(target[field_name], target, field_name)
		end
	else
		field.transformer = transformer
	end
end

function dt.filter<T>(field: Field<T>, filter: FieldFilter<T>): Field<T>
	local new_field = table.clone(field)
	compose_filters(new_field, filter)

	return new_field
end

function dt.transform<Input, Output>(field: Field<Output>, transformer: FieldTransformer<Input, Output>): Field<Output>
	local new_field = table.clone(field)
	compose_transformers(new_field, transformer)

	return new_field
end

function dt.field<T>(base_field: Field<T>, options: FieldOptions<T>?): Field<T>
	if options == nil then
		return base_field
	end

	local field = base_field

	if options.transform and options.reconcile then
		field = dt.transform(base_field, {
			transform = options.transform,
			reconcile = options.reconcile,
		})
	end

	if options.filter then
		field = dt.filter(field, options.filter)
	end

	return field
end

-- A reference to another networked entity
local entity_transformer = {
	transform = function(entity: world.Entity?)
		if not entity then
			return 0
		end

		return entity.id
	end,

	reconcile = function(id: number, target: any, field_name: string)
		target[field_name] = if id == 0 then nil else world.networked_entities[id]
	end,

	transforms_nil = true,
} :: FieldTransformer<world.Entity?, number>
dt.entity_ref = dt.transform(dt.u16, entity_transformer) :: Field<number, world.Entity?>
dt.entity_id = dt.u16

-- TODO: Better types
local atom_transformer = {
	transform = function<T>(atom: () -> T)
		return atom()
	end,

	reconcile = function<T>(value: T, target: any, field_name: string)
		target[field_name](value)
	end,
} :: FieldTransformer

function dt.atom<T>(base_field: Field<T>): Field<T>
	return dt.transform(base_field, atom_transformer)
end

function dt.filter_player<T>(field: Field<T>, player_id_key: string?)
	local check_key = player_id_key or "owned_by"

	return dt.filter(field, function(context: ReplicationContext, field_name: string?): T?
		return if context.entity[check_key] == context.player_id then dt.PASS else dt.FAIL
	end)
end

function dt.extend<T, U>(parent_dt: DataTable<T>, child_dt: DataTable<U>): DataTable<T & U>
	local combined_fields = {} :: FieldsDeclaration

	for field_name, field in parent_dt.fields do
		combined_fields[field_name] = field
	end

	for field_name, field in child_dt.fields do
		if field_name == FIELD_ORDER_KEY then
			if combined_fields[FIELD_ORDER_KEY] then
				for k, v in field do
					combined_fields[FIELD_ORDER_KEY][k] = v
				end
			else
				combined_fields[FIELD_ORDER_KEY] = field
			end
		elseif dt.is_data_table(field) then
			local parent_field = parent_dt[field_name]
			combined_fields[field_name] = dt.extend(parent_field, field)
		else
			combined_fields[field_name] = field
		end
	end

	local options = {} :: FieldOptions
	-- Override filter
	if child_dt.filter then
		options.filter = child_dt.filter
	end

	local new_dt = dt.new(combined_fields)
	return dt.field(new_dt, options) :: DataTable
end

return dt
