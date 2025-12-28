local serdes = require("./serdes")

export type Serdes<T = any, Input = any> = serdes.Serdes<T, Input>
export type Field<T = any, Input = any> = Serdes<T, Input>

export type Cursor = serdes.Cursor

export type ReplicationContext = serdes.ReplicationContext
export type FieldTransformer<Input = any, Output = any> = serdes.FieldTransformer<Input, Output>
export type FieldFilter<T = any> = serdes.FieldFilter<T>

export type DataTable<T = any> = Field<T> & {
	write_deltas: (cursor: Cursor, deltas: T) -> (),
	read_deltas: (cursor: Cursor) -> T,

	fields: { [string]: Field & DataTable },
	field_order: { string },

	is_cacheable: boolean,
}

export type FieldOptions<T = any> = {
	transform: index<FieldTransformer, "transform">?,
	reconcile: index<FieldTransformer, "reconcile">?,
	filter: FieldFilter<T>?,
}

export type FieldsDeclaration = {
	[string]: DataTable & Field,
}

return nil
