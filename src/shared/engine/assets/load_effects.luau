local types = require("./types")

type AssetRoot<T> = types.AssetRoot<T>
type AssetFlatMap<T> = types.AssetFlatMap<T>
type AssetTree<T> = types.AssetTree<T>

export type EffectAsset = { [string]: Instance }

local function load_effects(path_to_effects: Folder)
	local flat_map = {} :: AssetFlatMap<EffectAsset>
	local function populate_flat_map(folder: Folder, current_path: { string })
		local new_path = table.clone(current_path)
		local path_name = table.concat(new_path, "/")

		local effect_components = {}

		for i, instance in folder:GetChildren() do
			if instance:IsA("Folder") then
				local next_path = table.clone(new_path)
				table.insert(next_path, instance.Name)
				populate_flat_map(instance, next_path)
			else
				effect_components[instance.Name] = instance
			end
		end

		if next(effect_components) then
			flat_map[path_name] = effect_components
		end
	end
	populate_flat_map(path_to_effects, {})

	local tree = {}
	local function populate_tree(folder: Folder, current_tree: AssetTree<EffectAsset>)
		for i, instance in folder:GetChildren() do
			if instance:IsA("Folder") then
				current_tree[instance.Name] = {}
				populate_tree(instance, current_tree[instance.Name] :: AssetTree<EffectAsset>)
			else
				current_tree[instance.Name] = instance
			end
		end
	end
	populate_tree(path_to_effects, tree, tree)

	return {
		flat_map = flat_map,
		tree = tree,
	}
end

return load_effects
