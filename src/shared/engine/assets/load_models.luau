local types = require("./types")

type AssetRoot<T> = types.AssetRoot<T>
type AssetFlatMap<T> = types.AssetFlatMap<T>
type AssetTree<T> = types.AssetTree<T>

export type ModelAsset = {
	instance: Model,
	extents_size: Vector3,
}

local function load_models(path_to_models: Folder): AssetRoot<ModelAsset>
	local flat_map = {} :: AssetFlatMap<ModelAsset>
	local function populate_flat_map(folder: Folder, current_path: { string })
		for i, instance in folder:GetChildren() do
			if instance.ClassName ~= "Model" and instance.ClassName ~= "Folder" then
				return
			end

			local new_path = table.clone(current_path)
			table.insert(new_path, instance.Name)

			if instance:IsA("Folder") then
				populate_flat_map(instance, table.clone(new_path))
			elseif instance:IsA("Model") then
				flat_map[table.concat(new_path, "/")] =
					{ instance = instance, extents_size = instance:GetExtentsSize() }
			end
		end
	end
	populate_flat_map(path_to_models, {})

	local tree = {}
	local function populate_tree(folder: Folder, current_tree: AssetTree<ModelAsset>)
		for i, instance in folder:GetChildren() do
			if instance.ClassName ~= "Model" and instance.ClassName ~= "Folder" then
				return
			end

			if instance:IsA("Folder") then
				current_tree[instance.Name] = {}
				populate_tree(instance, current_tree[instance.Name] :: AssetTree<ModelAsset>)
			elseif instance:IsA("Model") then
				current_tree[instance.Name] = {
					instance = instance,
					extents_size = instance:GetExtentsSize(),
				}
			end
		end
	end
	populate_tree(path_to_models, tree)

	return {
		flat_map = flat_map,
		tree = tree,
	}
end

return load_models
