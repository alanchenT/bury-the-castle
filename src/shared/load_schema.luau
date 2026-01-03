local assets = require("@engine/assets")
local table_utils = require("@utils/table_utils")

type ModelDefinition = {
	name: string,
}

type ModelsDefinition = {
	models: {
		[string]: ModelDefinition,
	}?,
}

export type Schema<T> = {
	definitions: { [string]: T },
	models: { [string]: { default: Model, [string]: Model } },

	get_impl: (impl_name: string?) -> any,
}

export type SchemaOptions<T = any> = {
	process_model: (definition: T, model_alias: string, model: Model) -> ()?,
	default_impl: string,
}

local function build_adjacency_graph(map: { [string]: any }): { [string]: { string } }
	local graph = {} :: { [string]: { string } }

	for node_name, entry in map do
		if entry.inherits_from then
			graph[node_name] = { entry.inherits_from }
		else
			graph[node_name] = {}
		end
	end

	return graph
end

local function topological_sort<T>(graph: { [T]: { T } }): { T }
	local indegrees = {} :: { [T]: number }

	local vertex_count = 0
	for node_name in graph do
		vertex_count += 1
		indegrees[node_name] = 0
	end

	local queue = table.create(vertex_count) :: { T }
	local result = table.create(vertex_count) :: { T }

	-- Compute indegrees
	for _, dependents in graph do
		for _, dependent_name in dependents do
			indegrees[dependent_name] += 1
		end
	end

	for dependent_name, indegree in indegrees do
		if indegree == 0 then
			table.insert(queue, dependent_name)
		end
	end

	while #queue > 0 do
		-- Yeah, this shifts, but I don't think this should be too bad for performance
		local top = table.remove(queue, 1)
		table.insert(result, top)

		for _, dependent_name in graph[top] do
			indegrees[dependent_name] -= 1
			if indegrees[dependent_name] == 0 then
				table.insert(queue, dependent_name)
			end
		end
	end

	return result
end

local function load_schema<T>(parent_script: ModuleScript, options: SchemaOptions<T>): Schema<T>
	local PATH_TO_DEFINITIONS = parent_script:FindFirstChild("definitions") :: Folder
	local PATH_TO_IMPLS = parent_script:FindFirstChild("impl") :: Folder

	local definitions = {} :: { [string]: T & ModelsDefinition }

	for i, definition_file in PATH_TO_DEFINITIONS:GetDescendants() do
		local definition_list = require(definition_file) :: { [string]: T }

		for name, definition in definition_list do
			definitions[name] = definition
		end
	end

	do
		local graph = build_adjacency_graph(definitions)
		local order = topological_sort(graph)

		local function inherit_from_parent_definition(name: string, current_definition: { [string]: any }): T
			local parent_name = current_definition.inherits_from
			if not parent_name then
				return current_definition
			end

			local parent_definition = definitions[parent_name]

			if not parent_definition then
				warn(`Definition "{name}" inherits from "{parent_name}", but "{parent_name}" does not exist!`)
				return current_definition
			end

			current_definition = table_utils.deep_merge(parent_definition, current_definition)

			return current_definition
		end

		-- When we say definition u inherits from definition v, we build the graph so that u -> v and
		-- the topological sort puts u before v
		-- But we want v to be resolved before u for merging, so we have to iterate in reverse
		for i = #order, 1, -1 do
			local entry_name = order[i]
			definitions[entry_name] = inherit_from_parent_definition(entry_name, definitions[entry_name])
		end
	end

	-- Finally, process models
	local models = {}

	for name, definition in definitions do
		local model_definitions = definition.models
		if not model_definitions then
			models[name] = {}
			continue
		end

		local staged_models = {} :: { [string]: Model }
		local aliases_to_resolve = {}

		for alias, model_definition in model_definitions do
			-- If we use a string, we're aliasing another definition
			if type(model_definition) == "string" then
				aliases_to_resolve[alias] = model_definition
				continue
			end

			local model_asset = assets.model(model_definition.name)
			assert(model_asset, `Couldn't find model: "{model_definition.name}"`)

			local model = model_asset.instance:Clone()

			if options.process_model then
				options.process_model(definition, alias, model)
			end

			staged_models[alias] = model
		end

		for alias, referenced_alias in aliases_to_resolve do
			staged_models[alias] = staged_models[referenced_alias]
		end

		models[name] = staged_models
	end

	local function get_impl(impl_name: string?): any
		if not impl_name then
			return require(script:FindFirstChild(options.default_impl, true)) :: any
		end

		return require(PATH_TO_IMPLS:FindFirstChild(impl_name, true)) :: any
	end

	return {
		definitions = definitions,
		models = models,

		get_impl = get_impl,
	}
end

return load_schema
