export type Schema<T> = {
	definitions: { [string]: T },
	get_impl: (impl_name: string) -> any,
}

local function load_schema<T>(parent_script: ModuleScript): Schema<T>
	local PATH_TO_DEFINITIONS = parent_script:FindFirstChild("definitions") :: Folder
	local PATH_TO_IMPLS = parent_script:FindFirstChild("impl") :: Folder

	local definitions = {} :: { [string]: T }

	for i, definition_file in PATH_TO_DEFINITIONS:GetDescendants() do
		local definition_list = require(definition_file) :: { [string]: T }

		for entry_name, definition in definition_list do
			definitions[entry_name] = definition
		end
	end

	local function get_impl(impl_name: string): any
		return require(PATH_TO_IMPLS:FindFirstChild(impl_name, true)) :: any
	end

	return {
		definitions = definitions,
		get_impl = get_impl,
	}
end

return load_schema
