local types = require("./types")

type RbxAssetId = types.RbxAssetId
type AssetRoot<T> = types.AssetRoot<T>
type AssetFlatMap<T> = types.AssetFlatMap<T>
type AssetTree<T> = types.AssetTree<T>

export type RawIdAsset = { id: number }
export type IdAsset = { id: RbxAssetId }

local function load_id_module(module: ModuleScript): AssetRoot<IdAsset>
	local assets = require(module) :: AssetTree<RawIdAsset>

	local tree = {}
	local function populate_tree(current: AssetTree<RawIdAsset>, current_tree: AssetTree<IdAsset>)
		for key, value in current do
			if type(value) ~= "table" then
				return
			end

			if type(value.id) == "number" then
				local entry = table.clone(value) :: any
				entry.id = "rbxassetid://" .. value.id
				current_tree[key] = entry
			else
				current_tree[key] = {}
				populate_tree(value, current_tree[key] :: AssetTree<IdAsset>)
			end
		end
	end
	populate_tree(assets, tree)

	local flat_map = {} :: AssetFlatMap<IdAsset>
	local function populate_flat_map(current: AssetTree<IdAsset>, current_path: { string })
		for key, value in current do
			if type(value) ~= "table" then
				return
			end

			local new_path = table.clone(current_path)
			table.insert(new_path, key)

			if type(value.id) ~= "string" then
				populate_flat_map(value :: AssetTree<IdAsset>, table.clone(new_path))
			else
				flat_map[table.concat(new_path, "/")] = value :: any
			end
		end
	end
	populate_flat_map(tree, {})

	return {
		flat_map = flat_map,
		tree = tree,
	}
end

return load_id_module
